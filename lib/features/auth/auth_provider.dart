import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/services/supabase_service.dart';

final authProvider = StateNotifierProvider<AuthNotifier, AsyncValue<Session?>>((
  ref,
) {
  return AuthNotifier();
});

class AuthNotifier extends StateNotifier<AsyncValue<Session?>> {
  AuthNotifier() : super(const AsyncValue.loading()) {
    _init();
  }

  Future<void> _init() async {
    try {
      final session = SupabaseService().client.auth.currentSession;
      state = AsyncValue.data(session);

      SupabaseService().client.auth.onAuthStateChange.listen((data) {
        state = AsyncValue.data(data.session);
      });
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> signIn(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      await SupabaseService().client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      // State updates via listener
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      // Re-emit previous state or null if needed, but error state is good for UI feedback
      throw e;
    }
  }

  Future<void> signUp(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      await SupabaseService().client.auth.signUp(
        email: email,
        password: password,
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      throw e;
    }
  }

  Future<void> signOut() async {
    try {
      await SupabaseService().client.auth.signOut();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}
