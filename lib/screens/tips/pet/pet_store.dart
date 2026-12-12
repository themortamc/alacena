import 'dart:convert';

import 'package:alacena/screens/tips/pet/pet_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kPetStorageKey = 'alacena_pet_v1';

abstract interface class PetStore {
  Future<PetState?> load();

  Future<void> save(PetState s);
}

class SharedPrefsPetStore implements PetStore {
  const SharedPrefsPetStore();

  @override
  Future<PetState?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(kPetStorageKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return PetState.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(PetState s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kPetStorageKey, jsonEncode(s.toJson()));
  }
}

class MemoryPetStore implements PetStore {
  MemoryPetStore([PetState? initial]) : _state = initial;

  PetState? _state;

  @override
  Future<PetState?> load() async => _state;

  @override
  Future<void> save(PetState s) async {
    _state = s;
  }
}
