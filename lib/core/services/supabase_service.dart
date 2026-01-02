import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();

  factory SupabaseService() {
    return _instance;
  }

  SupabaseService._internal();

  SupabaseClient get client => Supabase.instance.client;

  Future<void> initialize() async {
    debugPrint("SupabaseService: initializing...");
    await dotenv.load(fileName: ".env");

    // Attempt to get keys from dotenv, fallback to empty string if missing (should handle error ideally)
    final url = dotenv.env['SUPABASE_URL'] ?? '';
    final anonKey = dotenv.env['SUPABASE_ANON_KEY'] ?? '';

    debugPrint("SupabaseService: URL found: ${url.isNotEmpty}");
    debugPrint("SupabaseService: Key found: ${anonKey.isNotEmpty}");

    if (url.isEmpty || anonKey.isEmpty) {
      throw Exception('Supabase URL or Anon Key is missing in .env');
    }

    await Supabase.initialize(url: url, anonKey: anonKey);
    debugPrint("SupabaseService: Initialized successfully.");
  }
}
