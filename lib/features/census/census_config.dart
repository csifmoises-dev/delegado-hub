// lib/features/census/census_config.dart
class CensusConfig {
  static const clientId =
      '157283236050-0ijj6m306dvvdn0hgimlggram3o4kjsu.apps.googleusercontent.com';
  static const clientSecret = String.fromEnvironment('GOOGLE_CLIENT_SECRET');
  static const sheetId = '1xf5LeHWboLJqBfkHiQzvDcMQjndJoU9l8UmJVgcVGO0';
  static const scopes = ['https://www.googleapis.com/auth/spreadsheets'];
}
