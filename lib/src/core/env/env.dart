class Constants {
  static String baseAPI = const String.fromEnvironment('BASE_API');

  static bool mStore = const bool.fromEnvironment('MSTORE');
  static String discordAPPID = const String.fromEnvironment('DISCORD');
  static String unsplashAccessKey = const String.fromEnvironment(
    'UNSPLASH_ACCESS_KEY',
  );
}
