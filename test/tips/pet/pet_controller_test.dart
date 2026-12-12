import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:alacena/screens/tips/pet/pet_controller.dart';
import 'package:alacena/screens/tips/pet/pet_models.dart';
import 'package:alacena/screens/tips/pet/pet_store.dart';

class _FailingStore implements PetStore {
  @override
  Future<PetState?> load() async => throw StateError('load failed');

  @override
  Future<void> save(PetState state) async => throw StateError('save failed');
}

class _PendingLoadStore implements PetStore {
  final Completer<PetState?> completer = Completer<PetState?>();
  PetState? saved;

  @override
  Future<PetState?> load() => completer.future;

  @override
  Future<void> save(PetState state) async {
    saved = state;
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('PetController', () {
    late DateTime now;
    setUp(() => now = DateTime(2026, 12, 10));

    test('crea y persiste una mascota nueva; sin cuidado pierde vitalidad', () async {
      final store = MemoryPetStore();
      final controller = PetController(store: store, clock: () => now);
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.state.lastCareDate, '2026-12-10');
      expect(controller.vitality, 50);
      now = DateTime(2026, 12, 13);
      controller.refresh();
      expect(controller.vitality, 34);
    });

    test('persiste, recarga y permite tomar desbloqueos una sola vez', () async {
      final store = const SharedPrefsPetStore();
      final controller = PetController(store: store, clock: () => now);
      addTearDown(controller.dispose);
      await controller.load();
      for (var i = 0; i < 10; i++) {
        await controller.record(TipDoneCare('tip-$i'));
        if (i == 0) expect(controller.streak, 1);
      }
      expect(controller.isUnlocked('round_glasses'), isTrue);
      expect(controller.takePendingUnlocks().map((a) => a.id), ['round_glasses']);
      expect(controller.takePendingUnlocks(), isEmpty);

      final restored = PetController(
        store: const SharedPrefsPetStore(),
        clock: () => now,
      );
      addTearDown(restored.dispose);
      await restored.load();
      expect(restored.state.totalTipsDone, 10);
      expect(restored.isUnlocked('round_glasses'), isTrue);
    });

    test('refresh notifica solo cuando cambia vitalidad, ánimo o racha', () async {
      final controller = PetController(store: MemoryPetStore(), clock: () => now);
      addTearDown(controller.dispose);
      await controller.load();
      var notifications = 0;
      controller.addListener(() => notifications++);
      now = DateTime(2026, 12, 11); // día de gracia, la vitalidad no cambia.
      controller.refresh();
      expect(notifications, 0);
      now = DateTime(2026, 12, 12);
      controller.refresh();
      expect(notifications, 1);
      controller.refresh();
      expect(notifications, 1);
    });

    test('equip ignora bloqueados y reemplaza ranura al desbloquear', () async {
      final controller = PetController(
        store: MemoryPetStore(PetState(lastCareDate: '2026-12-10')),
        clock: () => now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await controller.equip('chef_hat');
      expect(controller.equippedIn(AccessorySlot.head), isNull);
      await controller.record(const ChallengeCompletedCare('sin-desperdicio-3'));
      await controller.equip('chef_hat');
      expect(controller.equippedIn(AccessorySlot.head), 'chef_hat');
      await controller.record(const ChallengeCompletedCare('semana-cero'));
      await controller.equip('leaf_crown');
      expect(controller.equippedIn(AccessorySlot.head), 'leaf_crown');
      await controller.unequip(AccessorySlot.head);
      expect(controller.equippedIn(AccessorySlot.head), isNull);
    });

    test('rename recorta espacios y rechaza vacío o más de 16 caracteres', () async {
      final controller = PetController(store: MemoryPetStore(), clock: () => now);
      addTearDown(controller.dispose);
      await controller.rename('  Brotecito  ');
      expect(controller.state.name, 'Brotecito');
      await controller.rename('');
      await controller.rename('12345678901234567');
      expect(controller.state.name, 'Brotecito');
    });

    test('SharedPrefsPetStore ignora JSON corrupto', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kPetStorageKey, '{esto no es JSON');
      expect(await const SharedPrefsPetStore().load(), isNull);
    });

    test('store que falla conserva estado en memoria sin lanzar', () async {
      final controller = PetController(store: _FailingStore(), clock: () => now);
      addTearDown(controller.dispose);
      await controller.load();
      await controller.record(const TipDoneCare('tip-a'));
      expect(controller.vitality, 54);
    });

    test('las mutaciones esperan a load cuando se llaman durante la carga', () async {
      final store = _PendingLoadStore();
      final controller = PetController(store: store, clock: () => now);
      addTearDown(controller.dispose);
      final mutation = controller.record(const TipDoneCare('tip-a'));
      expect(controller.state.totalTipsDone, 0);
      store.completer.complete(PetState(lastCareDate: '2026-12-10'));
      await mutation;
      expect(controller.state.totalTipsDone, 1);
      expect(controller.vitality, 54);
    });

    test('dispose durante carga no produce excepciones ni notifica después', () async {
      final store = _PendingLoadStore();
      final controller = PetController(store: store, clock: () => now);
      final loading = controller.load();
      controller.dispose();
      store.completer.complete(null);
      await expectLater(loading, completes);
      await expectLater(controller.record(const TipDoneCare('late')), completes);
    });
  });
}
