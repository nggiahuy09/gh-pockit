import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ghpockit/core/domain/use_case.dart';
import 'package:ghpockit/core/error/failure.dart';
import 'package:ghpockit/core/error/result.dart';
import 'package:ghpockit/core/sync/sync_engine.dart';
import 'package:ghpockit/core/sync/sync_reason.dart';
import 'package:ghpockit/features/auth/domain/entities/auth_status.dart';
import 'package:ghpockit/features/auth/domain/entities/user_entity.dart';
import 'package:ghpockit/features/auth/domain/usecases/restore_session_use_case.dart';
import 'package:ghpockit/features/auth/domain/usecases/sign_in_use_case.dart';
import 'package:ghpockit/features/auth/domain/usecases/sign_out_use_case.dart';
import 'package:ghpockit/features/auth/domain/usecases/sign_up_use_case.dart';
import 'package:ghpockit/features/auth/domain/usecases/sync_now_use_case.dart';
import 'package:ghpockit/features/auth/domain/usecases/watch_auth_status_use_case.dart';

import '../../../../helpers/fake_auth_repository.dart';
import '../../../../helpers/fake_device_owner_repository.dart';
import '../../../../helpers/fake_sync_scheduler.dart';

void main() {
  late FakeAuthRepository repository;
  late FakeDeviceOwnerRepository owners;
  late FakeSyncScheduler sync;

  setUp(() {
    repository = FakeAuthRepository();
    owners = FakeDeviceOwnerRepository();
    sync = FakeSyncScheduler();
  });

  group('SignInUseCase', () {
    test('sends the trimmed email and the password as typed', () async {
      final result = await SignInUseCase(repository, owners).execute(const SignInInput(email: ' huy@example.com ', password: ' pass '));

      expect(result, const GPOk(UserEntity(id: 'u-1', email: 'huy@example.com')));
      expect(repository.calls.single, (method: 'signIn', email: 'huy@example.com', password: ' pass '));
    });

    test('a refused field never reaches the repository', () async {
      final result = await SignInUseCase(repository, owners).execute(const SignInInput(email: 'huy@example', password: 'secret'));

      expect(result, const GPErr<UserEntity>(GPValidationFailure(GPValidationCode.authEmailInvalid)));
      expect(repository.calls, isEmpty);
    });

    test("passes the repository's failure through", () async {
      repository.result = const GPErr(GPValidationFailure(GPValidationCode.authInvalidCredentials));

      final result = await SignInUseCase(repository, owners).execute(const SignInInput(email: 'huy@example.com', password: 'wrong'));

      expect(result, const GPErr<UserEntity>(GPValidationFailure(GPValidationCode.authInvalidCredentials)));
    });

    test('logs nothing of its input', () {
      expect(const SignInInput(email: 'huy@example.com', password: 'secret').toLog(), isEmpty);
    });
  });

  group('SignUpUseCase', () {
    test('signs up with valid credentials', () async {
      final result = await SignUpUseCase(repository, owners).execute(const SignUpInput(email: 'huy@example.com', password: 'secret-1'));

      expect(result, isA<GPOk<UserEntity>>());
      expect(repository.calls.single.method, 'signUp');
    });

    test('a short password never reaches the repository', () async {
      final result = await SignUpUseCase(repository, owners).execute(const SignUpInput(email: 'huy@example.com', password: '12345'));

      expect(result, const GPErr<UserEntity>(GPValidationFailure(GPValidationCode.authPasswordTooShort)));
      expect(repository.calls, isEmpty);
    });

    test('logs nothing of its input', () {
      expect(const SignUpInput(email: 'huy@example.com', password: 'secret').toLog(), isEmpty);
    });
  });

  group('SignOutUseCase (ADR-0042)', () {
    test('nothing unsynced: wipes the device, then signs out', () async {
      owners.ownerId = 'u-1';

      expect(await SignOutUseCase(repository, owners, sync).execute(const GPNoInput()), const GPOk<void>(null));
      expect(owners.releases, 1);
      expect(repository.signOutCalls, 1);
    });

    test('unsynced changes refuse it: nothing wiped, still signed in', () async {
      owners.unsyncedResult = const GPOk(3);

      expect(await SignOutUseCase(repository, owners, sync).execute(const GPNoInput()), const GPErr<void>(GPValidationFailure(GPValidationCode.signOutUnsyncedChanges)));
      expect(owners.releases, 0);
      expect(repository.signOutCalls, 0);
    });

    test('a wipe that fails keeps the session', () async {
      owners.releaseResult = const GPErr(GPDatabaseFailure());

      expect(await SignOutUseCase(repository, owners, sync).execute(const GPNoInput()), const GPErr<void>(GPDatabaseFailure()));
      expect(repository.signOutCalls, 0);
    });

    test('waits out a sync in flight before it counts: that batch is still queued until answered (ADR-0049)', () async {
      sync.running = Completer<void>();
      owners.unsyncedResult = const GPOk(0);

      final signingOut = SignOutUseCase(repository, owners, sync).execute(const GPNoInput());
      await pumpEventQueue();
      expect(sync.idleWaits, 1);
      expect(owners.releases, 0, reason: 'nothing wiped while the cycle runs');

      sync.running!.complete();
      expect(await signingOut, const GPOk<void>(null));
      expect(owners.releases, 1);
    });

    test('a count that fails refuses it', () async {
      owners.unsyncedResult = const GPErr(GPDatabaseFailure());

      expect(await SignOutUseCase(repository, owners, sync).execute(const GPNoInput()), const GPErr<void>(GPDatabaseFailure()));
      expect(owners.releases, 0);
    });
  });

  test('RestoreSessionUseCase restores', () async {
    final restored = RestoreSessionUseCase(repository, owners).execute(const GPNoInput());
    await pumpEventQueue();
    repository.statuses.add(const AuthSignedOut());

    expect(await restored, const GPOk<void>(null));
    expect(repository.restoreCalls, 1);
  });

  test('WatchAuthStatusUseCase passes the statuses through', () async {
    final first = WatchAuthStatusUseCase(repository).execute(const GPNoInput()).first;
    await pumpEventQueue();
    repository.statuses.add(const AuthSignedOut());

    expect(await first, const AuthSignedOut());
  });

  group('SyncNowUseCase (ADR-0049)', () {
    test('asks for a manual cycle and answers how many changes need a look', () async {
      sync.report = const GPSyncReport(applied: 4, conflicts: 1, rejected: 2);

      expect(await SyncNowUseCase(sync).execute(const GPNoInput()), const GPOk(3));
      expect(sync.requests, [GPSyncReason.manualRefresh]);
    });

    test('a cycle that stopped early answers its failure', () async {
      sync.report = const GPSyncReport(applied: 1, retried: 2, failure: GPNetworkFailure());

      expect(await SyncNowUseCase(sync).execute(const GPNoInput()), const GPErr<int>(GPNetworkFailure()));
    });

    test('a local database error is a database failure, not a crash', () async {
      sync.error = const FileSystemException('disk I/O error');

      expect(await SyncNowUseCase(sync).execute(const GPNoInput()), const GPErr<int>(GPDatabaseFailure()));
    });
  });

  group('claim after sign-in (ADR-0040)', () {
    const input = SignInInput(email: 'huy@example.com', password: 'secret-1');

    test('an unclaimed device becomes the user’s', () async {
      expect(await SignInUseCase(repository, owners).execute(input), isA<GPOk<UserEntity>>());

      expect(owners.claims, ['u-1']);
      expect(owners.ownerId, 'u-1');
    });

    test('sign-up claims too', () async {
      await SignUpUseCase(repository, owners).execute(const SignUpInput(email: 'huy@example.com', password: 'secret-1'));

      expect(owners.claims, ['u-1']);
    });

    test('the device already being the user’s claims nothing', () async {
      owners.ownerId = 'u-1';

      expect(await SignInUseCase(repository, owners).execute(input), isA<GPOk<UserEntity>>());
      expect(owners.claims, isEmpty);
    });

    test("another account's data is refused, and the new session is signed out again", () async {
      owners.ownerId = 'u-other';

      final result = await SignInUseCase(repository, owners).execute(input);

      expect(result, const GPErr<UserEntity>(GPValidationFailure(GPValidationCode.authDeviceOwnedByAnotherAccount)));
      expect(repository.signOutCalls, 1);
      expect(owners.claims, isEmpty);
    });

    test('a claim that fails in the database keeps the sign-in: the next launch claims again', () async {
      owners.claimResult = const GPErr(GPDatabaseFailure());

      expect(await SignInUseCase(repository, owners).execute(input), isA<GPOk<UserEntity>>());
      expect(owners.ownerId, 'local');
    });

    test('a refused sign-in claims nothing', () async {
      repository.result = const GPErr(GPValidationFailure(GPValidationCode.authInvalidCredentials));

      await SignInUseCase(repository, owners).execute(input);

      expect(owners.claims, isEmpty);
    });
  });

  group('RestoreSessionUseCase', () {
    test('claims for a restored user whose claim had not landed', () async {
      final restored = RestoreSessionUseCase(repository, owners).execute(const GPNoInput());
      await pumpEventQueue();
      repository.statuses.add(const AuthSignedIn(UserEntity(id: 'u-1', email: 'huy@example.com')));

      expect(await restored, const GPOk<void>(null));
      expect(owners.claims, ['u-1']);
    });

    test('claims nothing when nobody is signed in', () async {
      final restored = RestoreSessionUseCase(repository, owners).execute(const GPNoInput());
      await pumpEventQueue();
      repository.statuses.add(const AuthSignedOut());

      expect(await restored, const GPOk<void>(null));
      expect(owners.claims, isEmpty);
    });
  });
}
