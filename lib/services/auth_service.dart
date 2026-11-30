
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<AuthResponse> registar({
    required String nome,
    required String email,
    required String password,
  }) async {
    return await _supabase.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'nome': nome.trim()},
    );
  }

  Future<AuthResponse> entrar({
    required String email,
    required String password,
  }) async {
    return await _supabase.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> sair() async {
    await _supabase.auth.signOut();
  }

  User? get utilizadorAtual => _supabase.auth.currentUser;
}
