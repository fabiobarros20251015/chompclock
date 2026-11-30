import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_state.dart';

/// Fronteira de persistência. A futura implementação remota deverá usar
/// endpoints de negócio e aplicar a autorização no servidor, nunca no MySQL
/// diretamente a partir do telemóvel.
abstract interface class AppRepository {
  Future<AppState?> load();
  Future<void> save(AppState state);
}

/// Apenas dados de demonstração. Sem palavras-passe, tokens ou dados críticos.
class LocalAppRepository implements AppRepository {
  final SharedPreferencesAsync _preferences;
  static const key = 'chompclock_demo_v1';
  LocalAppRepository({SharedPreferencesAsync? preferences})
      : _preferences = preferences ?? SharedPreferencesAsync();
  @override
  Future<AppState?> load() async {
    final raw = await _preferences.getString(key);
    if (raw == null) return null;
    return AppState.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
  }
  @override
  Future<void> save(AppState state) async {
    await _preferences.setString(key, jsonEncode(state.toJson()));
  }
}

/// Repositório sem plugins para os testes.
class MemoryAppRepository implements AppRepository {
  AppState? _state;
  bool failWrites = false;
  MemoryAppRepository([AppState? initial]) : _state = initial?.clone();
  @override
  Future<AppState?> load() async => _state?.clone();
  @override
  Future<void> save(AppState state) async {
    if (failWrites) throw StateError('Falha de escrita simulada.');
    _state = state.clone();
  }
}
