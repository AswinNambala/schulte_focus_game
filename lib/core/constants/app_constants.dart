class AppConstants {
  static const String appName = 'Schulte Focus';
  static const String appVersion = '1.0.0';

  // Hive Box Names
  static const String settingsBox = 'settings_box';
  static const String sessionsBox = 'sessions_box';
  static const String userBox = 'user_box';
  static const String levelsProgressBox = 'levels_progress_box';
  static const String sessionsCacheBox = 'sessions_cache_box';
  static const String pendingSyncBox = 'pending_sync_box';

  // Firestore Collections
  static const String usersCollection = 'users';
  static const String sessionsSubCollection = 'sessions';

  // Game Defaults
  static const int minLevel = 1;
  static const int maxLevel = 50;
}
