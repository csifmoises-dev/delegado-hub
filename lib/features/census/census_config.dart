// lib/features/census/census_config.dart
class CensusConfig {
  static const clientId =
      '157283236050-rsim11rc07o1977aeo3alphusrch3opc.apps.googleusercontent.com';
  static const clientSecret = String.fromEnvironment('GOOGLE_CLIENT_SECRET');
  static const sheetId = '1xf5LeHWboLJqBfkHiQzvDcMQjndJoU9l8UmJVgcVGO0';
  static const scopes = ['https://www.googleapis.com/auth/spreadsheets'];
}
