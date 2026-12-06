import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghpockit/core/database/database.dart';
import 'package:ghpockit/core/error/failure.dart';
import 'package:ghpockit/core/money/money.dart';
import 'package:ghpockit/core/sync/drift_sync_queue_repository.dart';
import 'package:ghpockit/core/sync/sync_engine.dart';
import 'package:ghpockit/core/sync/sync_entity_type.dart';
import 'package:ghpockit/core/sync/sync_push_result.dart';
import 'package:ghpockit/core/sync/sync_push_wire.dart';
import 'package:ghpockit/core/sync/sync_reason.dart';
import 'package:ghpockit/features/accounts/data/daos/account_dao.dart';
import 'package:ghpockit/features/accounts/data/mapper/account_mapper.dart';
import 'package:ghpockit/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:ghpockit/features/accounts/domain/entities/account_entity.dart';
import 'package:ghpockit/features/accounts/domain/entities/account_type.dart';
import 'package:ghpockit/features/transactions/data/daos/transaction_dao.dart';
import 'package:ghpockit/features/transactions/data/repositories/transaction_repository_impl.dart';
import 'package:ghpockit/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ghpockit/features/transactions/domain/entities/transaction_type.dart';
import 'package:supabase/supabase.dart';

import '../../helpers/fake_clock.dart';
import '../../helpers/fake_sync_remote.dart';
import '../../helpers/fake_uuid_generator.dart';
import '../../helpers/fixed_owner_context.dart';
import '../../helpers/recording_logger.dart';
import '../../helpers/results.dart';
import '../../helpers/sync_queue.dart';

const _user = 'uid-1';
final _start = DateTime.utc(2026, 12, 7, 3);

void main() {
  late GPAppDatabase db;
  late FakeClock clock;
  late RecordingLogger logger;
  late GPDriftSyncQueueRepository queue;
  late AccountRepositoryImpl accounts;
  late TransactionRepositoryImpl transactions;
  late FakeSyncRemote remote;
  late GPSyncEngine engine;

  setUp(() {
    db = GPAppDatabase.forTesting(NativeDatabase.memory());
    clock = FakeClock(_start);
    logger = RecordingLogger(clock);
    final owner = FixedOwnerContext(_user);
    queue = syncQueueOn(db, clock);
    accounts = AccountRepositoryImpl(clock: clock, dao: AccountDao(db), logger: logger, uuidGenerator: FakeUuidGenerator('acc'), ownerContext: owner, syncQueue: queue);
    transactions = TransactionRepositoryImpl(clock: clock, dao: TransactionDao(db), logger: logger, uuidGenerator: FakeUuidGenerator('tx'), ownerContext: owner, syncQueue: queue);
    remote = FakeSyncRemote(clock);
    engine = GPSyncEngine(queue: queue, remote: remote, clock: clock, logger: logger);
  });

  tearDown(() => db.close());

  Future<List<SyncMutationRow>> queued() => db.select(db.syncMutationsTable).get();
  Future<AccountRow> accountRow(String id) => (db.select(db.accountsTable)..where((t) => t.id.equals(id))).getSingle();
  Future<TransactionRow> transactionRow(String id) => (db.select(db.transactionsTable)..where((t) => t.id.equals(id))).getSingle();

  Future<AccountEntity> createAccount([String name = 'Ví']) async => okValue(await accounts.createAccount(initialBalance: Money(0, 'VND'), type: AccountType.cash, name: name));

  Future<TransactionEntity> createExpense(String accountId) async => okValue(
    await transactions.createTransaction(amount: Money(125000, 'VND'), type: TransactionType.expense, occurredAt: _start, accountId: accountId),
  );

  Future<AccountEntity> rename(String id, String name) async {
    final current = ((await accountRow(id)).toDomain() as MappedAccount).account;
    return okValue(await accounts.updateAccount(okValue(current.update(name: name))));
  }

  group('applied', () {
    test('a parent and its child created offline go up in one batch, parent first, and leave nothing queued', () async {
      final account = await createAccount();
      final expense = await createExpense(account.id);

      final report = await engine.synchronize(GPSyncReason.manualRefresh);

      expect(report, const GPSyncReport(applied: 2));
      expect(remote.batches.single.map((m) => m.entityType), [GPSyncEntityType.account, GPSyncEntityType.transaction]);
      expect(await queued(), isEmpty);
      expect((await transactionRow(expense.id)).syncStatus, TransactionDao.syncedSyncStatus);
    });

    test('the row takes the server’s version and stamp in place of its own', () async {
      final account = await createAccount();
      await engine.synchronize(GPSyncReason.manualRefresh);
      await rename(account.id, 'Ví chính');
      clock.advance(const Duration(minutes: 1));

      await engine.synchronize(GPSyncReason.manualRefresh);

      final row = await accountRow(account.id);
      expect(row.version, 2);
      expect(row.updatedAt, clock.nowEpochMillis(), reason: 'the fake server stamps with the clock it shares');
      expect(remote.batches.last.single.payload['version'], 1, reason: 'sent with the base the server held');
    });

    test('a write made while its entity is in flight is rebased and sent next, in the same cycle', () async {
      final account = await createAccount();
      await engine.synchronize(GPSyncReason.appStarted);
      await rename(account.id, 'Ví chính');
      remote.whileInFlight = () async {
        remote.whileInFlight = null;
        await rename(account.id, 'Ví tiêu');
      };

      final report = await engine.synchronize(GPSyncReason.manualRefresh);

      expect(report, const GPSyncReport(applied: 2));
      expect(remote.batches.skip(1).map((batch) => batch.single.payload['version']), [1, 2], reason: 'queued on base 1, sent on the 2 the first answer gave');
      expect(remote.batches.last.single.payload['name'], 'Ví tiêu');
      expect(remote.versions[(GPSyncEntityType.account, account.id)], 3);
      expect((await accountRow(account.id)).version, 3);
      expect(await queued(), isEmpty);
    });
  });

  group('acknowledge', () {
    test('rebases the later write onto the server’s version and leaves the row pending until that one is answered', () async {
      final account = await createAccount();
      final expense = await createExpense(account.id);
      await engine.synchronize(GPSyncReason.manualRefresh);
      final edited = okValue(await transactions.updateTransaction(expense.copyWithForTest(note: 'Phở')));
      final first = await queue.markSending((await queue.getReadyMutations()).single.id);
      final writtenAt = (await transactionRow(expense.id)).updatedAt;
      okValue(await transactions.updateTransaction(edited.copyWithForTest(note: 'Phở bò')));

      await queue.acknowledge(first!.id, serverVersion: 7, serverUpdatedAt: clock.nowUtc().add(const Duration(days: 1)));

      final later = (await queued()).single;
      final payload = jsonDecode(later.payloadJson) as Map<String, Object?>;
      expect(payload['version'], 7);
      expect(payload['note'], 'Phở bò');
      final row = await transactionRow(expense.id);
      expect(row.version, 7);
      expect(row.syncStatus, TransactionDao.pendingSyncStatus);
      expect(row.updatedAt, isNot(clock.nowUtc().add(const Duration(days: 1)).millisecondsSinceEpoch));
      expect(row.updatedAt, greaterThanOrEqualTo(writtenAt));
    });

    test('settles only a mutation in flight', () async {
      final account = await createAccount();
      final pending = (await queued()).single;

      await queue.acknowledge(pending.id, serverVersion: 3, serverUpdatedAt: clock.nowUtc());

      expect((await queued()).single.id, pending.id);
      expect((await accountRow(account.id)).version, 1);
    });

    test('marks synced with the very value the transaction DAO reads', () {
      expect(GPDriftSyncQueueRepository.syncedSyncStatus, TransactionDao.syncedSyncStatus);
    });
  });

  group('no answer', () {
    test('a retryable fault: every mutation of the batch goes round again after the delay, its attempt counted, and the cycle stops', () async {
      final account = await createAccount();
      await createExpense(account.id);
      remote.failNext = const SocketException('offline');

      final report = await engine.synchronize(GPSyncReason.connectivityChanged);

      expect(report, const GPSyncReport(retried: 2, failure: GPNetworkFailure()));
      expect(remote.batches, hasLength(1));
      for (final row in await queued()) {
        expect([row.status, row.attemptCount, row.lastErrorCode], ['pending', 1, 'network']);
        expect(row.nextAttemptAt, clock.nowUtc().add(const Duration(seconds: 30)).millisecondsSinceEpoch);
      }

      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(), reason: 'not due yet');
      clock.advance(const Duration(seconds: 30));
      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(applied: 2));
      expect(remote.batches.last.first.idempotencyKey, remote.batches.first.first.idempotencyKey, reason: 'a retry keeps its key');
    });

    test('no session: the batch is due again at once, so the next cycle after a sign-in sends it', () async {
      await createAccount();
      remote.failNext = const PostgrestException(message: 'JWT expired', code: 'PGRST303');

      final report = await engine.synchronize(GPSyncReason.appResumed);

      expect(report, const GPSyncReport(retried: 1, failure: GPAuthenticationFailure()));
      final row = (await queued()).single;
      expect([row.status, row.lastErrorCode, row.nextAttemptAt], ['pending', 'unauthenticated', clock.nowEpochMillis()]);
      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(applied: 1));
    });

    test('a refusal holds the batch for the long delay, never fails it: the data is not at fault, and it may have landed', () async {
      await createAccount();
      remote.failNext = const GPMalformedPushResponse(GPPushResponseProblem.missingResult);

      final report = await engine.synchronize(GPSyncReason.manualRefresh);

      expect(report, const GPSyncReport(retried: 1, failure: GPUnknownFailure()));
      final row = (await queued()).single;
      expect([row.status, row.lastErrorCode], ['pending', 'malformed_response']);
      expect(row.nextAttemptAt, clock.nowUtc().add(const Duration(minutes: 30)).millisecondsSinceEpoch);
      clock.advance(const Duration(minutes: 29));
      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(), reason: 'not due yet');
      clock.advance(const Duration(minutes: 1));
      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(applied: 1));
    });

    test('logs the server’s code, never its message', () async {
      await createAccount('Ví bí mật');
      remote.failNext = const PostgrestException(message: 'failing row contains (Ví bí mật)', code: '503');

      await engine.synchronize(GPSyncReason.manualRefresh);

      final warning = logger.records.singleWhere((r) => r.message == 'sync push got no answer');
      expect(warning.fields, containsPair('code', 'server_error'));
      expect(warning.fields, containsPair('error', '503'));
      expect(logger.records.map((r) => '${r.message} ${r.fields} ${r.error}').join(), isNot(contains('bí mật')));
    });

    test('a bug is not a network fault: it propagates, its batch left in flight for the next launch', () async {
      await createAccount();
      remote.whileInFlight = () async => throw StateError('bug');

      await expectLater(engine.synchronize(GPSyncReason.manualRefresh), throwsStateError);
      expect((await queued()).single.status, 'processing');
    });
  });

  group('a child whose parent waits', () {
    test('is held back while the parent’s create waits out its delay, then follows it', () async {
      final account = await createAccount();
      remote.failNext = Exception('offline');
      await engine.synchronize(GPSyncReason.appStarted);
      final expense = await createExpense(account.id);

      final held = await engine.synchronize(GPSyncReason.mutationCreated);

      expect(held, const GPSyncReport(), reason: 'the queue does not return a child whose parent cannot go');
      expect(remote.batches, hasLength(1), reason: 'nothing was sent: the server would refuse the child for good');
      expect((await queued()).every((row) => row.status == 'pending'), isTrue);

      clock.advance(const Duration(seconds: 30));
      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(applied: 2));
      expect(remote.batches.last.map((m) => m.entityId), [account.id, expense.id]);
    });

    test('a parent refused for good holds only its own children, however many: everything else still goes', () async {
      final account = await createAccount('A');
      final created = (await queued()).single;
      remote.answerFor[created.id] = GPSyncPushRejected(mutationId: created.id, code: 'accounts_name_not_blank');
      await engine.synchronize(GPSyncReason.manualRefresh);
      for (var i = 0; i < maxPushBatchSize + 1; i++) {
        await createExpense(account.id);
      }
      final other = await createAccount('B');

      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(applied: 1));
      expect(remote.batches.last.single.entityId, other.id);
    });

    test('a due parent behind more children than one window is found by reading deeper, then sent before them', () async {
      final account = await createAccount();
      remote.failNext = const SocketException('offline');
      await engine.synchronize(GPSyncReason.appStarted);
      // Due now, ahead of the parent, which is due only after the retry delay.
      for (var i = 0; i < 2 * maxPushBatchSize; i++) {
        await createExpense(account.id);
      }
      clock.advance(const Duration(seconds: 30));

      final report = await engine.synchronize(GPSyncReason.manualRefresh);

      expect(report, const GPSyncReport(applied: 2 * maxPushBatchSize + 1));
      expect(remote.batches[1].first.entityId, account.id, reason: 'the parent leads the first batch after the retry');
      expect(await queued(), isEmpty);
    });

    test('is sent once the parent was created on an earlier cycle, even with the parent’s later update still waiting', () async {
      final account = await createAccount();
      await engine.synchronize(GPSyncReason.manualRefresh);
      await rename(account.id, 'Ví chính');
      remote.failNext = Exception('offline');
      await engine.synchronize(GPSyncReason.manualRefresh);
      await createExpense(account.id);

      expect(await engine.synchronize(GPSyncReason.mutationCreated), const GPSyncReport(applied: 1));
    });
  });

  group('refused', () {
    test('a conflict marks the mutation and holds its entity', () async {
      final account = await createAccount();
      await engine.synchronize(GPSyncReason.manualRefresh);
      remote.versions[(GPSyncEntityType.account, account.id)] = 5;
      await rename(account.id, 'Ví chính');

      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(conflicts: 1));
      final row = (await queued()).single;
      expect([row.status, row.lastErrorCode], ['conflict', GPSyncEngine.versionConflictCode]);
      expect(
        (await accountRow(account.id)).version,
        1,
        reason: 'the conflict is not resolved by taking the server’s version',
      );
      expect(logger.records.map((r) => '${r.fields}').join(), isNot(contains('Ví chính')));
    });

    test('a rejection fails the mutation for good, with the server’s code', () async {
      final account = await createAccount();
      final mutation = (await queued()).single;
      remote.answerFor[mutation.id] = GPSyncPushRejected(mutationId: mutation.id, code: 'accounts_type_check');

      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(rejected: 1));
      final row = (await queued()).single;
      expect([row.status, row.lastErrorCode], ['failed', 'accounts_type_check']);
      expect((await accountRow(account.id)).version, 1);
    });
  });

  group('a create whose row the server already holds (another device pushed the same seed id)', () {
    Future<(GPSyncEntityType, String)> serverHolds(String name) async {
      final account = await createAccount();
      final key = (GPSyncEntityType.account, account.id);
      final mutation = (await queue.getReadyMutations()).single;
      remote.versions[key] = 1;
      remote.rows[key] = {
        ...{...mutation.payload}..removeWhere((column, _) => const {'version', 'updated_at', 'created_at'}.contains(column)),
        'name': name,
      };
      remote.stampedAt[key] = _start;
      return key;
    }

    test('is applied without a write when the row is the same', () async {
      final key = await serverHolds('Ví');

      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(applied: 1));
      expect(remote.versions[key], 1);
      expect((await accountRow(key.$2)).updatedAt, _start.millisecondsSinceEpoch, reason: 'the server’s stamp, unchanged');
    });

    test('conflicts, never overwrites, when the other device changed it at the same base', () async {
      final key = await serverHolds('Ví đã đổi tên');

      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(conflicts: 1));
      expect(remote.rows[key]!['name'], 'Ví đã đổi tên');
      expect((await queued()).single.status, 'conflict');
    });
  });

  group('the cycle', () {
    test('resets mutations a kill left in flight before its first push, once per process', () async {
      await createAccount();
      await queue.markSending((await queued()).single.id);

      expect(await engine.synchronize(GPSyncReason.appStarted), const GPSyncReport(applied: 1));

      await createAccount('Tiết kiệm');
      await queue.markSending((await queued()).single.id);
      expect(await engine.synchronize(GPSyncReason.appResumed), const GPSyncReport(), reason: 'only a launch finds orphans');
    });

    test('a second trigger while one runs gets the running one’s result, and nothing is sent twice', () async {
      await createAccount();
      final answer = Completer<void>();
      remote.whileInFlight = () => answer.future;

      final first = engine.synchronize(GPSyncReason.manualRefresh);
      final second = engine.synchronize(GPSyncReason.connectivityChanged);
      answer.complete();

      expect(identical(first, second), isTrue);
      expect(await second, const GPSyncReport(applied: 1));
      expect(remote.batches, hasLength(1));
    });

    test('sends a queue longer than one batch in batches of at most 64', () async {
      final account = await createAccount();
      for (var i = 0; i < 99; i++) {
        await createExpense(account.id);
      }

      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(applied: 100));
      expect(remote.batches.map((batch) => batch.length), [64, 36]);
    });
  });
}

extension on TransactionEntity {
  TransactionEntity copyWithForTest({required String note}) => okValue(update(note: note));
}
