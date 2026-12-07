import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../core/database/database.dart';
import '../core/database/settings_owner_context.dart';
import '../core/domain/use_case.dart';
import '../core/error/result.dart';
import '../core/localization/locale.dart';
import '../core/localization/localization.dart';
import '../core/logging/app_logger.dart';
import '../core/sync/sync_reason.dart';
import '../core/sync/sync_scheduler.dart';
import '../core/theme/appearance.dart';
import '../core/utils/clock.dart';
import '../features/accounts/domain/repositories/account_repository.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/auth/domain/repositories/device_owner_repository.dart';
import '../features/auth/domain/usecases/restore_session_use_case.dart';
import '../features/categories/data/seed/category_seeder.dart';
import '../features/settings/presentation/debug/sample_data.dart';
import '../features/transactions/data/seed/benchmark_dataset_seeder.dart';
import '../features/transactions/domain/repositories/transaction_repository.dart';
import '../features/transactions/domain/usecases/seed_sample_data_use_case.dart';
import 'backend_config_error_app.dart';
import 'config/backend_config.dart';
import 'database_error_app.dart';
import 'di/injector.dart';

/// No `runZonedGuarded` on purpose: `PlatformDispatcher.onError` catches uncaught async errors without forcing every error through one zone.
Future<void> bootstrap(Widget Function() builder) async {
  WidgetsFlutterBinding.ensureInitialized();

  configureCoreDependencies();
  configureAccountsDependencies();
  configureCategoriesDependencies();
  configureTransactionsDependencies();
  final logger = getIt.get<GPAppLogger>();

  // Before the database opens: a wrong env file must not touch this flavor's data (ADR-0038).
  final backendConfig = GPBackendConfig.fromEnvironment(appFlavor);
  if (backendConfig case GPInvalidBackendConfig(:final problem)) {
    logger.error('backend config invalid', fields: {'flavor': appFlavor, 'problem': problem.name});
    runApp(GPBackendConfigErrorApp(locale: GPLocale.fromPlatform(PlatformDispatcher.instance.locale), problem: problem));
    return;
  }
  configureAuthDependencies(backendConfig);

  final previousOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    logger.error('uncaught flutter error', fields: {'library': details.library}, error: details.exception, stackTrace: details.stack);
    previousOnError?.call(details);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    logger.error('uncaught async error', error: error, stackTrace: stack);
    // `true` = handled; `false` would re-report it to the platform and duplicate every line once Sentry is wired.
    return true;
  };

  // The first statement runs the migration. A database this build cannot open gets a screen of its own, not a blank launch (ADR-0030); `Object`,
  // since a missing step throws an `ArgumentError`.
  try {
    await getIt.get<GPAppDatabase>().open();
  } on Object catch (error, stackTrace) {
    logger.error('database open failed', fields: {'error': error.runtimeType.toString()}, error: error, stackTrace: stackTrace);
    runApp(GPDatabaseErrorApp(error: error, locale: GPLocale.fromPlatform(PlatformDispatcher.instance.locale)));
    return;
  }

  // Before any read or seed: every query filters on the owner (ADR-0040).
  await getIt.get<GPSettingsOwnerContext>().load();

  // No network call; also claims for a restored user whose last claim did not land (ADR-0039, ADR-0040).
  await RestoreSessionUseCase(getIt.get<AuthRepository>(), getIt.get<DeviceOwnerRepository>()).execute(const GPNoInput());

  // After the restore's claim, which fills the outbox itself; this covers a device claimed before the outbox existed (ADR-0044).
  await getIt.get<DeviceOwnerRepository>().backfillOutbox();

  // `DateFormat` throws for `vi` until these are loaded.
  await initializeDateFormatting();

  // Resolved before the first frame so the app never paints English and then flips to Vietnamese.
  await getIt.get<GPLocalization>().init(PlatformDispatcher.instance.locale);

  // Before the first frame too, so a dark choice never flashes light (ADR-0043).
  await getIt.get<GPAppearance>().init();

  // Every launch, and idempotent, so one missed run cannot leave the categories empty for good. Not in `onUpgrade`: a migration has no owner or
  // clock, and would resurrect categories the user deleted.
  final seeded = await getIt.get<CategorySeeder>().seedDefaults();
  if (seeded > 0) logger.info('seeded default categories', fields: {'count': seeded});

  // `--dart-define=SAMPLE_DATA=true`: a debug run starts with the sample dataset. Only into an empty database, so a restart does not double it.
  if (kDebugMode && const bool.fromEnvironment('SAMPLE_DATA')) {
    final seedSampleData = SeedSampleDataUseCase(getIt.get<AccountRepository>(), getIt.get<GPClock>(), getIt.get<TransactionRepository>());
    switch (await seedSampleData.execute(const SeedSampleDataInput(accounts: sampleAccounts, transactions: sampleTransactions, onlyIfEmpty: true))) {
      case GPOk(:final value):
        logger.info('seeded sample data', fields: {'count': value});
      case GPErr(:final failure):
        logger.error('sample data seed failed', fields: {'failure': failure.runtimeType.toString()});
    }
  }

  // Seeds the benchmark database once; later launches find it full (ADR-0025). Not `kDebugMode`: benchmarks run in profile.
  final datasetSize = benchmarkDatasetSize;
  if (datasetSize != null) {
    final stopwatch = Stopwatch()..start();
    try {
      final count = await getIt.get<BenchmarkDatasetSeeder>().seed(datasetSize);
      logger.info('seeded benchmark dataset', fields: {'size': datasetSize.key, 'count': count, 'elapsed_ms': stopwatch.elapsedMilliseconds});
    } on Exception catch (error, stackTrace) {
      logger.error('benchmark dataset seed failed', fields: {'size': datasetSize.key}, error: error, stackTrace: stackTrace);
    }
  }

  // After the restore, the claim and the backfill, which fill the outbox. Local-only registers no scheduler: nothing syncs (ADR-0049).
  if (getIt.isRegistered<GPEngineSyncScheduler>()) {
    final scheduler = getIt.get<GPEngineSyncScheduler>()
      ..start()
      ..trigger(GPSyncReason.appStarted);
    // Registers itself with the binding, which keeps it for the app's life.
    AppLifecycleListener(onResume: () => scheduler.trigger(GPSyncReason.appResumed));
  }

  logger.info('app bootstrapped', fields: {'flavor': appFlavor, 'backend': backendConfig is GPRemoteBackendConfig ? 'remote' : 'local_only'});
  runApp(builder.call());
}
