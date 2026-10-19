import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/economy.dart';
import '../game/profile.dart';

/// Guarda o perfil no aparelho (SharedPreferences) e avisa as telas quando muda.
class ProfileStore extends ChangeNotifier {
  ProfileStore._(this._prefs, this._profile);

  static const _key = 'nebula-rush/profile';

  final SharedPreferences? _prefs;
  Profile _profile;
  Timer? _saveTimer;

  Profile get profile => _profile;

  static Future<ProfileStore> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      Profile profile = const Profile();
      if (raw != null) {
        try {
          profile = Profile.fromJson(jsonDecode(raw));
        } catch (_) {
          // Arquivo corrompido: começa de novo em vez de travar.
        }
      }
      return ProfileStore._(prefs, profile);
    } catch (_) {
      return ProfileStore._(null, const Profile());
    }
  }

  /// Só para testes: guarda em memória.
  @visibleForTesting
  factory ProfileStore.memory([Profile profile = const Profile()]) => ProfileStore._(null, profile);

  void set(Profile next) {
    if (identical(next, _profile)) return;
    _profile = next;
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 250), flush);
  }

  void update(Profile Function(Profile p) change) => set(change(_profile));

  /// Grava agora (ao sair do app ou ao terminar uma partida).
  Future<void> flush() async {
    _saveTimer?.cancel();
    final prefs = _prefs;
    if (prefs == null) return;
    await prefs.setString(_key, jsonEncode(_profile.toJson()));
  }

  String get today => dayKey(DateTime.now());

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }
}
