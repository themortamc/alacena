import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../models/models.dart';

abstract class ProfileRepository {
  Future<ProfileSettings> load();
  Future<void> save(ProfileSettings settings);
}

class LocalProfileRepository implements ProfileRepository {
  static const _key = 'alacena_profile_v1';

  @override
  Future<ProfileSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return const ProfileSettings();
    try {
      return ProfileSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const ProfileSettings();
    }
  }

  @override
  Future<void> save(ProfileSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(settings.toJson()));
  }
}

class InMemoryProfileRepository implements ProfileRepository {
  InMemoryProfileRepository([this._settings = const ProfileSettings()]);

  ProfileSettings _settings;

  @override
  Future<ProfileSettings> load() async => _settings;

  @override
  Future<void> save(ProfileSettings settings) async => _settings = settings;
}
