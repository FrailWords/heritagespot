import 'package:flutter_dotenv/flutter_dotenv.dart';

class EnvConfig {
  static String get supabaseUrl => dotenv.env['SUPABASE_URL'] ?? '';
  static String get supabaseAnonKey => dotenv.env['SUPABASE_ANON_KEY'] ?? '';
  static int get versionCheckIntervalHours =>
      int.tryParse(dotenv.env['VERSION_CHECK_INTERVAL_HOURS'] ?? '24') ?? 24;
}