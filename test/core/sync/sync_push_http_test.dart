import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghpockit/core/database/database.dart';
import 'package:ghpockit/core/error/failure.dart';
import 'package:ghpockit/core/money/money.dart';
import 'package:ghpockit/core/sync/supabase_sync_remote_data_source.dart';
import 'package:ghpockit/core/sync/sync_engine.dart';
import 'package:ghpockit/core/sync/sync_push_wire.dart';
import 'package:ghpockit/core/sync/sync_reason.dart';
import 'package:ghpockit/features/accounts/data/daos/account_dao.dart';
import 'package:ghpockit/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:ghpockit/features/accounts/domain/entities/account_entity.dart';
import 'package:ghpockit/features/accounts/domain/entities/account_type.dart';
import 'package:ghpockit/features/transactions/data/daos/transaction_dao.dart';
import 'package:ghpockit/features/transactions/data/repositories/transaction_repository_impl.dart';
import 'package:ghpockit/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ghpockit/features/transactions/domain/entities/transaction_type.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase/supabase.dart';

import '../../helpers/fake_clock.dart';
import '../../helpers/fake_uuid_generator.dart';
import '../../helpers/fixed_owner_context.dart';
import '../../helpers/recording_logger.dart';
import '../../helpers/results.dart';
import '../../helpers/sync_queue.dart';

const _user = 'uid-1';
const _restUrl = 'http://127.0.0.1:54321/rest/v1';
final _start = DateTime.utc(2026, 12, 7, 3);

/// The whole push path below the engine is real — data source, postgrest, wire codec — and only the HTTP server is faked, answering as
/// Supabase does: JSON error bodies from PostgREST, an HTML page from the gateway, a socket that never connects.
void main() {
  late GPAppDatabase db;
  late FakeClock clock;
  late AccountRepositoryImpl accounts;
  late TransactionRepositoryImpl transactions;
  late GPSyncEngine engine;

  /// Every request body the server received, decoded.
  late List<List<Map<String, Object?>>> received;

  /// The server's next answer; null answers every mutation `applied`.
  late Future<http.Response> Function(http.Request request)? respond;

  http.Response json(http.Request request, Object? body, {int status = 200}) =>
      http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'}, request: request);

  http.Response applyAll(http.Request request, List<Map<String, Object?>> batch) => json(request, [
    for (final mutation in batch)
      {
        'mutation_id': mutation['mutation_id'],
        'status': 'applied',
        'server_version': ((mutation['payload']! as Map<String, Object?>)['version']! as int) + (mutation['operation'] == 'create' ? 0 : 1),
        'server_updated_at': clock.nowEpochMillis(),
      },
  ]);

  setUp(() {
    db = GPAppDatabase.forTesting(NativeDatabase.memory());
    clock = FakeClock(_start);
    final logger = RecordingLogger(clock);
    final owner = FixedOwnerContext(_user);
    final queue = syncQueueOn(db, clock);
    accounts = AccountRepositoryImpl(clock: clock, dao: AccountDao(db), logger: logger, uuidGenerator: FakeUuidGenerator('acc'), ownerContext: owner, syncQueue: queue);
    transactions = TransactionRepositoryImpl(clock: clock, dao: TransactionDao(db), logger: logger, uuidGenerator: FakeUuidGenerator('tx'), ownerContext: owner, syncQueue: queue);
    received = [];
    respond = null;

    final server = MockClient((request) async {
      final batch = [for (final m in (jsonDecode(request.body) as Map<String, Object?>)[pushMutationsParam]! as List<Object?>) m! as Map<String, Object?>];
      received.add(batch);
      final answer = respond;
      respond = null;
      return answer == null ? applyAll(request, batch) : answer(request);
    });
    final remote = GPSupabaseSyncRemoteDataSource(rest: PostgrestClient(_restUrl, httpClient: server));
    engine = GPSyncEngine(queue: queue, remote: remote, clock: clock, logger: logger);
  });

  tearDown(() => db.close());

  Future<List<SyncMutationRow>> queued() => db.select(db.syncMutationsTable).get();

  Future<AccountEntity> createAccount() async => okValue(await accounts.createAccount(initialBalance: Money(0, 'VND'), type: AccountType.cash, name: 'Ví'));

  Future<TransactionEntity> createExpense(String accountId) async => okValue(
    await transactions.createTransaction(amount: Money(125000, 'VND'), type: TransactionType.expense, occurredAt: _start, accountId: accountId),
  );

  List<String?> keysOf(List<Map<String, Object?>> batch) => [for (final m in batch) m['idempotency_key'] as String?];

  test('success: three writes made offline go up in one request, and the outbox empties', () async {
    final account = await createAccount();
    final first = await createExpense(account.id);
    final second = await createExpense(account.id);

    final report = await engine.synchronize(GPSyncReason.manualRefresh);

    expect(report, const GPSyncReport(applied: 3));
    expect(received.single.map((m) => m['entity_id']), [account.id, first.id, second.id]);
    expect(await queued(), isEmpty);
    final rows = await db.select(db.transactionsTable).get();
    expect(rows.map((r) => r.syncStatus), everyElement(TransactionDao.syncedSyncStatus));
  });

  group('network error', () {
    test('a socket that never connects: retried after the delay with the same keys, then applied', () async {
      final account = await createAccount();
      await createExpense(account.id);
      respond = (_) => throw const SocketException('Connection refused');

      expect(await engine.synchronize(GPSyncReason.appStarted), const GPSyncReport(retried: 2, failure: GPNetworkFailure()));
      expect((await queued()).map((r) => r.lastErrorCode), everyElement('network'));

      clock.advance(const Duration(seconds: 30));
      expect(await engine.synchronize(GPSyncReason.connectivityChanged), const GPSyncReport(applied: 2));
      expect(keysOf(received.last), keysOf(received.first), reason: 'the server may have the first: the retry must carry the same keys');
      expect(await queued(), isEmpty);
    });

    test('an HTML 502 from the gateway is a server fault, retried', () async {
      await createAccount();
      respond = (request) async => http.Response('<html><body>502 Bad Gateway</body></html>', 502, headers: {'content-type': 'text/html'}, request: request);

      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(retried: 1, failure: GPServerFailure()));
      expect((await queued()).single.lastErrorCode, 'server_error');
    });

    test('PostgREST without its database (503 PGRST001) is retried', () async {
      await createAccount();
      respond = (request) async => json(request, {'code': 'PGRST001', 'message': 'Database client error. Retrying the connection.'}, status: 503);

      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(retried: 1, failure: GPServerFailure()));
    });
  });

  group('4xx', () {
    test('an expired session (401 PGRST303) is due again at once, and goes up once the session is back', () async {
      await createAccount();
      respond = (request) async => json(request, {'code': 'PGRST303', 'message': 'JWT expired'}, status: 401);

      expect(await engine.synchronize(GPSyncReason.appResumed), const GPSyncReport(retried: 1, failure: GPAuthenticationFailure()));
      final row = (await queued()).single;
      expect([row.status, row.lastErrorCode, row.nextAttemptAt], ['pending', 'unauthenticated', clock.nowEpochMillis()]);

      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(applied: 1));
    });

    test('a missing function (404 PGRST202) holds the batch for the long delay and fails nothing', () async {
      final account = await createAccount();
      await createExpense(account.id);
      respond = (request) async => json(request, {'code': 'PGRST202', 'message': 'Could not find the function public.push_mutations'}, status: 404);

      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(retried: 2, failure: GPUnknownFailure()));
      for (final row in await queued()) {
        expect([row.status, row.lastErrorCode], ['pending', 'refused']);
        expect(row.nextAttemptAt, clock.nowUtc().add(const Duration(minutes: 30)).millisecondsSinceEpoch);
      }
    });

    test('a 403 is refused under the authorization failure', () async {
      await createAccount();
      respond = (request) async => json(request, {'code': '403', 'message': 'forbidden'}, status: 403);

      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(retried: 1, failure: GPAuthorizationFailure()));
      expect((await queued()).single.lastErrorCode, 'forbidden');
    });

    test('one row the server refuses fails alone, by its constraint, and the rest of the batch is applied', () async {
      final account = await createAccount();
      final expense = await createExpense(account.id);
      respond = (request) async {
        final batch = received.last;
        return json(request, [
          for (final m in batch)
            if (m['entity_id'] == expense.id)
              {'mutation_id': m['mutation_id'], 'status': 'rejected', 'code': 'transactions_amount_minor_positive'}
            else
              {'mutation_id': m['mutation_id'], 'status': 'applied', 'server_version': 1, 'server_updated_at': clock.nowEpochMillis()},
        ]);
      };

      expect(await engine.synchronize(GPSyncReason.manualRefresh), const GPSyncReport(applied: 1, rejected: 1));
      final row = (await queued()).single;
      expect([row.entityId, row.status, row.lastErrorCode], [expense.id, 'failed', 'transactions_amount_minor_positive']);
    });
  });
}
