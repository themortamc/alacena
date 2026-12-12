import 'dart:async';

import 'package:alacena/services/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Google falso: sin celular ni navegador.
class _FakeGoogle implements GoogleAuthClient {
  _FakeGoogle({this.next, this.failInit = false, this.error});

  GoogleAccountInfo? next; // null = la persona canceló
  final bool failInit;
  final Object? error;
  int initCalls = 0;
  int signOutCalls = 0;
  final events = StreamController<GoogleAccountInfo>.broadcast();

  @override
  Future<void> initialize() async {
    initCalls++;
    if (failInit) throw Exception('sin red');
  }

  @override
  Stream<GoogleAccountInfo> get signIns => events.stream;

  @override
  Future<GoogleAccountInfo?> authenticate() async {
    if (error != null) throw error!;
    return next;
  }

  @override
  Future<void> signOut() async => signOutCalls++;
}

const _ana = GoogleAccountInfo(
  id: '1234567890',
  email: 'Ana.Lopez@Gmail.com',
  displayName: 'Ana López',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('signInWithGoogle guarda la sesión y sobrevive a reabrir la app',
      () async {
    final auth = AuthService(google: _FakeGoogle(next: _ana));

    expect(await auth.signInWithGoogle(), isTrue);
    expect(auth.isAuthenticated, isTrue);
    expect(auth.isGuest, isFalse);
    expect(auth.isGoogleUser, isTrue);
    expect(auth.currentUser?.id, 'g_1234567890');
    expect(auth.currentUser?.name, 'Ana López');
    expect(auth.currentUser?.email, 'ana.lopez@gmail.com');
    expect(auth.isLoading, isFalse);

    final reopened = AuthService(google: _FakeGoogle());
    await reopened.restoreSession();
    expect(reopened.currentUser?.email, 'ana.lopez@gmail.com');
    expect(reopened.isGoogleUser, isTrue);
  });

  test('cancelar el selector devuelve false y no inicia sesión', () async {
    final auth = AuthService(google: _FakeGoogle());

    expect(await auth.signInWithGoogle(), isFalse);
    expect(auth.isAuthenticated, isFalse);
    expect(auth.isLoading, isFalse);
  });

  test('sin nombre en Google usa la parte del correo', () async {
    final auth = AuthService(
      google: _FakeGoogle(
        next: const GoogleAccountInfo(id: '9', email: 'chef@gmail.com'),
      ),
    );

    await auth.signInWithGoogle();
    expect(auth.currentUser?.name, 'chef');
  });

  test('errores de Google llegan como AuthException', () async {
    final auth = AuthService(
      google: _FakeGoogle(error: const AuthException('Falta configurar')),
    );

    await expectLater(
      auth.signInWithGoogle(),
      throwsA(isA<AuthException>()),
    );
    expect(auth.isAuthenticated, isFalse);
    expect(auth.isLoading, isFalse);
  });

  test('web: el evento del botón oficial inicia sesión y avisa a la app',
      () async {
    final google = _FakeGoogle();
    final auth = AuthService(google: google);
    var notified = 0;
    auth.addListener(() => notified++);

    expect(await auth.initGoogle(), isTrue);
    google.events.add(_ana);
    await pumpEventQueue();

    expect(auth.isAuthenticated, isTrue);
    expect(auth.currentUser?.id, 'g_1234567890');
    expect(notified, greaterThan(0));
  });

  test('Google se inicializa una sola vez', () async {
    final google = _FakeGoogle(next: _ana);
    final auth = AuthService(google: google);

    await auth.restoreSession();
    await auth.initGoogle();
    await auth.signInWithGoogle();

    expect(google.initCalls, 1);
  });

  test('si Google no carga, el arranque y el correo siguen funcionando',
      () async {
    final auth = AuthService(google: _FakeGoogle(failInit: true));

    await auth.restoreSession();
    expect(await auth.initGoogle(), isFalse);
    await expectLater(
      auth.signInWithGoogle(),
      throwsA(isA<AuthException>()),
    );

    await auth.register(
      name: 'Ana',
      email: 'ana@correo.com',
      password: 'secreta1',
    );
    expect(auth.isAuthenticated, isTrue);
    expect(auth.isGoogleUser, isFalse);
  });

  test('cerrar sesión de Google también sale de Google; invitado no',
      () async {
    final google = _FakeGoogle(next: _ana);
    final auth = AuthService(google: google);

    await auth.signInWithGoogle();
    await auth.logout();
    expect(auth.isAuthenticated, isFalse);
    expect(google.signOutCalls, 1);

    await auth.continueAsGuest();
    await auth.logout();
    expect(google.signOutCalls, 1);
  });
}
