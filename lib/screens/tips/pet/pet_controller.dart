import 'package:alacena/screens/tips/pet/pet_models.dart';
import 'package:alacena/screens/tips/pet/pet_rules.dart' as rules;
import 'package:alacena/screens/tips/pet/pet_store.dart';
import 'package:flutter/foundation.dart';

class PetController extends ChangeNotifier {
  PetController({PetStore? store, DateTime Function()? clock})
    : _store = store ?? const SharedPrefsPetStore(),
      _clock = clock ?? DateTime.now {
    _syncCache();
  }

  final PetStore _store;
  final DateTime Function() _clock;

  bool _isLoading = false;
  bool _disposed = false;
  Future<void>? _loadFuture;

  PetState _state = const PetState();
  final List<String> _pendingUnlockIds = <String>[];

  int _cachedVitality = 0;
  PetMood _cachedMood = PetMood.normal;
  int _cachedStreak = 0;

  bool get isLoading => _isLoading;

  PetState get state => _state;

  int get vitality => rules.vitalityOn(_state, _clock());

  PetMood get mood => rules.moodFor(vitality);

  int get streak => rules.careStreakOn(_state, _clock());

  String get message => rules.moodMessage(mood);

  List<Accessory> get catalog => rules.kAccessoryCatalog;

  bool isUnlocked(String id) => _state.unlocked.contains(id);

  String? equippedIn(AccessorySlot slot) => _state.equipped[slot];

  Future<void> load() {
    if (_disposed) return Future<void>.value();
    return _loadFuture ??= _performLoad();
  }

  Future<void> _performLoad() async {
    _isLoading = true;
    _safeNotify();
    try {
      final loaded = await _store.load();
      if (loaded != null) {
        _state = loaded;
      } else {
        _state = PetState(lastCareDate: rules.dateKey(_clock()));
        try {
          await _store.save(_state);
        } catch (_) {
          // Sin persistencia: se sigue solo en memoria.
        }
      }
    } catch (_) {
      // Si falla el store, el estado en memoria se conserva.
    }
    _isLoading = false;
    _syncCache();
    _safeNotify();
  }

  void refresh() {
    if (_disposed || _isLoading) return;
    final today = _clock();
    final vitality = rules.vitalityOn(_state, today);
    final mood = rules.moodFor(vitality);
    final streak = rules.careStreakOn(_state, today);
    if (vitality == _cachedVitality &&
        mood == _cachedMood &&
        streak == _cachedStreak) {
      return;
    }
    _cachedVitality = vitality;
    _cachedMood = mood;
    _cachedStreak = streak;
    _safeNotify();
  }

  Future<void> record(CareEvent e) async {
    if (_disposed) return;
    await load();
    if (_disposed) return;
    final result = rules.applyCare(_state, e, _clock());
    if (!_hasEffect(result)) return;
    _state = result.state;
    _pendingUnlockIds.addAll(result.newlyUnlocked);
    _syncCache();
    _safeNotify();
    await _persist();
  }

  Future<void> equip(String id) async {
    if (_disposed) return;
    await load();
    if (_disposed) return;
    final next = rules.equip(_state, id);
    if (identical(next, _state) || _stateEquals(_state, next)) return;
    _state = next;
    _syncCache();
    _safeNotify();
    await _persist();
  }

  Future<void> unequip(AccessorySlot slot) async {
    if (_disposed) return;
    await load();
    if (_disposed) return;
    final next = rules.unequip(_state, slot);
    if (identical(next, _state) || _stateEquals(_state, next)) return;
    _state = next;
    _syncCache();
    _safeNotify();
    await _persist();
  }

  Future<void> rename(String name) async {
    if (_disposed) return;
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 16) return;
    await load();
    if (_disposed) return;
    if (_state.name == trimmed) return;
    _state = _state.copyWith(name: trimmed);
    _syncCache();
    _safeNotify();
    await _persist();
  }

  List<Accessory> takePendingUnlocks() {
    if (_pendingUnlockIds.isEmpty) return const <Accessory>[];
    final byId = <String, Accessory>{
      for (final accessory in rules.kAccessoryCatalog) accessory.id: accessory,
    };
    final pending = <Accessory>[
      for (final id in _pendingUnlockIds)
        if (byId[id] != null) byId[id]!,
    ];
    _pendingUnlockIds.clear();
    return List<Accessory>.unmodifiable(pending);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> _persist() async {
    try {
      await _store.save(_state);
    } catch (_) {
      // Si falla el store, el estado en memoria se conserva.
    }
  }

  void _syncCache() {
    final today = _clock();
    _cachedVitality = rules.vitalityOn(_state, today);
    _cachedMood = rules.moodFor(_cachedVitality);
    _cachedStreak = rules.careStreakOn(_state, today);
  }

  bool _hasEffect(CareResult result) {
    if (result.gained != 0) return true;
    if (result.newlyUnlocked.isNotEmpty) return true;
    return !_stateEquals(_state, result.state);
  }

  void _safeNotify() {
    if (_disposed) return;
    notifyListeners();
  }

  bool _stateEquals(PetState a, PetState b) =>
      _deepEquals(a.toJson(), b.toJson());

  bool _deepEquals(Object? a, Object? b) {
    if (identical(a, b)) return true;
    if (a is Map && b is Map) {
      if (a.length != b.length) return false;
      for (final key in a.keys) {
        if (!b.containsKey(key)) return false;
        if (!_deepEquals(a[key], b[key])) return false;
      }
      return true;
    }
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (!_deepEquals(a[i], b[i])) return false;
      }
      return true;
    }
    if (a is Set && b is Set) {
      if (a.length != b.length) return false;
      for (final item in a) {
        if (!b.contains(item)) return false;
      }
      return true;
    }
    return a == b;
  }
}
