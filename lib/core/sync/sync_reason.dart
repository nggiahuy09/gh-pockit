/// What asked for a sync (CLAUDE.md §7). Logged, never branched on: every reason runs the same cycle.
enum GPSyncReason { appStarted, appResumed, manualRefresh, connectivityChanged, backgroundTask, mutationCreated }
