import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghpockit/core/database/database.dart';
import 'package:ghpockit/core/money/money.dart';
import 'package:ghpockit/core/sync/drift_sync_queue_repository.dart';
import 'package:ghpockit/core/sync/sync_engine.dart';
import 'package:ghpockit/core/sync/sync_reason.dart';
import 'package:ghpockit/core/sync/sync_scheduler.dart';
import 'package:ghpockit/features/accounts/data/daos/account_dao.dart';
import 'package:ghpockit/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:ghpockit/features/accounts/domain/entities/account_type.dart';

import '../../helpers/fake_clock.dart';
import '../../helpers/fake_sync_remote.dart';
import '../../helpers/fake_uuid_generator.dart';
import '../../helpers/fixed_owner_context.dart';
import '../../helpers/recording_logger.dart';
import '../../helpers/results.dart';
import '../../helpers/sync_queue.dart';

void main() {
  late GPAppDatabase db;
  late FakeClock clock;
  late RecordingLogger logger;
  late GPDriftSyncQueueRepository queue;
  late AccountRepositoryImpl accounts;
  late FakeSyncRemote remote;
  late GPEngineSyncScheduler scheduler;

  setUp(() {
    db = GPAppDatabase.forTesting(NativeDatabase.memory());
    clock = FakeClock(DateTime.utc(2026, 12, 7, 3));
    logger = RecordingLogger(clock);
    queue = syncQueueOn(db, clock);
    accounts = AccountRepositoryImpl(
      clock: clock,
      dao: AccountDao(db),
      logger: logger,
      uuidGenerator: FakeUuidGenerator('acc'),
      ownerContext: FixedOwnerContext('uid-1'),
      syncQueue: queue,
    );
    remote = FakeSyncRemote(clock);
    scheduler = GPEngineSyncScheduler(
      engine: GPSyncEngine(queue: queue, remote: remote, clock: clock, logger: logger),
      queue: queue,
      logger: logger,
    );
  });

  tearDown(() async {
    await scheduler.dispose();
    await db.close();
  });

  Future<String> createAccount(String name) async => okValue(await accounts.createAccount(initialBalance: Money(0, 'VND'), type: AccountType.cash, name: name)).id;

  Future<List<SyncMutationRow>> queued() => db.select(db.syncMutationsTable).get();

  test('a request while a cycle runs gets one more cycle right after it, shared by every request made meanwhile', () async {
    await createAccount('A');
    final gate = Completer<void>();
    remote.whileInFlight = () async {
      remote.whileInFlight = null;
      await gate.future;
    };

    final first = scheduler.request(GPSyncReason.manualRefresh);
    await pumpEventQueue();
    // The running cycle may already have made its last read: a write that asked now must not wait for the next trigger.
    final second = scheduler.request(GPSyncReason.mutationCreated);
    final third = scheduler.request(GPSyncReason.appResumed);
    expect(identical(second, third), isTrue);

    gate.complete();
    expect(await first, const GPSyncReport(applied: 1));
    expect(await second, const GPSyncReport());
    expect(logger.records.where((r) => r.message == 'sync finished').map((r) => r.fields['reason']), ['manualRefresh', 'mutationCreated']);
  });

  test('started, it syncs after a write queues a mutation, and its own writes start nothing', () async {
    scheduler.start();

    await createAccount('A');
    await pumpEventQueue();
    await scheduler.whenIdle();

    expect(remote.batches, hasLength(1));
    expect(await queued(), isEmpty);
    await pumpEventQueue();
    await scheduler.whenIdle();
    expect(remote.batches, hasLength(1), reason: 'the acknowledge deleted the mutation: an update, not a new one');
  });

  test('a burst of writes costs at most one cycle running and one waiting', () async {
    scheduler.start();
    remote.whileInFlight = () async {
      remote.whileInFlight = null;
      for (final name in ['B', 'C', 'D']) {
        await createAccount(name);
      }
    };

    await createAccount('A');
    await pumpEventQueue();
    await scheduler.whenIdle();

    expect(remote.batches.map((batch) => batch.length), [1, 3], reason: 'the running cycle reads again after each batch');
    expect(logger.records.where((r) => r.message == 'sync finished'), hasLength(2), reason: 'four writes, two cycles');
  });

  test('whenIdle waits out the running cycle and the one waiting behind it', () async {
    await createAccount('A');
    final gate = Completer<void>();
    remote.whileInFlight = () async {
      remote.whileInFlight = null;
      await gate.future;
    };
    unawaited(scheduler.request(GPSyncReason.appStarted));
    await pumpEventQueue();
    unawaited(scheduler.request(GPSyncReason.mutationCreated));

    var idle = false;
    unawaited(scheduler.whenIdle().then((_) => idle = true));
    await pumpEventQueue();
    expect(idle, isFalse);

    gate.complete();
    await pumpEventQueue();
    await scheduler.whenIdle();
    expect(idle, isTrue);
    expect(remote.batches, hasLength(1), reason: 'the waiting cycle found nothing left to send');
  });

  test('trigger logs a failed cycle instead of throwing, and the next request runs', () async {
    await createAccount('A');
    remote.whileInFlight = () async => throw StateError('bug');

    scheduler.trigger(GPSyncReason.appStarted);
    await pumpEventQueue();
    await scheduler.whenIdle();

    expect(logger.records.where((r) => r.message == 'sync cycle failed'), hasLength(1));
    remote.whileInFlight = null;
    expect(await scheduler.request(GPSyncReason.manualRefresh), const GPSyncReport(), reason: 'its batch waits for the next launch');
  });

  test('a push that gets no answer still ends the cycle, and the scheduler goes idle', () async {
    await createAccount('A');
    remote.failNext = const SocketException('offline');

    final report = await scheduler.request(GPSyncReason.appStarted);
    await scheduler.whenIdle();

    expect(report.retried, 1);
  });
}
