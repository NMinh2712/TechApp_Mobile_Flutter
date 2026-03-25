class AppEnv {
  static const String resetMailApiUrl = String.fromEnvironment(
    'RESET_MAIL_API_URL',
    defaultValue: '',
  );

  static bool get hasResetMailApi => resetMailApiUrl.trim().isNotEmpty;
}
