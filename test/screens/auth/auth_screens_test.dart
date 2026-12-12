import 'dart:convert';

import 'package:alacena/screens/auth/auth.dart';
import 'package:alacena/services/services.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(AuthService auth, Widget child) {
  return ChangeNotifierProvider<AuthService>.value(
    value: auth,
    child: MaterialApp(theme: AppTheme.light, home: child),
  );
}

void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 2700);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('sin correo ni contraseña: solo Google arriba e invitado abajo',
      (tester) async {
    _phoneSize(tester);
    final auth = AuthService();
    await tester.pumpWidget(
      _wrap(auth, LoginScreen(onGoogleSignIn: (_) async => false)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-logo')), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Entrar'), findsNothing);
    expect(find.textContaining('Crear cuenta'), findsNothing);
    expect(find.byKey(const Key('login-google')), findsOneWidget);
    expect(find.byKey(const Key('login-guest')), findsOneWidget);

    final googleTop = tester.getTopLeft(find.byKey(const Key('login-google'))).dy;
    final guestTop = tester.getTopLeft(find.byKey(const Key('login-guest'))).dy;
    expect(googleTop, lessThan(guestTop));
  });

  testWidgets('sin Google configurado queda solo el invitado', (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(_wrap(AuthService(), const LoginScreen()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-google')), findsNothing);
    expect(find.byKey(const Key('login-google-sdk')), findsNothing);
    expect(find.byKey(const Key('login-guest')), findsOneWidget);
    expect(find.text('o'), findsNothing);
  });

  testWidgets('invitado entra en 1 clic', (tester) async {
    _phoneSize(tester);
    final auth = AuthService();
    var loggedIn = false;
    await tester.pumpWidget(
      _wrap(auth, LoginScreen(onLoggedIn: () => loggedIn = true)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login-guest')));
    await tester.pumpAndSettle();

    expect(auth.isAuthenticated, isTrue);
    expect(auth.isGuest, isTrue);
    expect(loggedIn, isTrue);
  });

  testWidgets('onGoogleSignIn inyectado completa sesión y notifica',
      (tester) async {
    _phoneSize(tester);
    final auth = AuthService();
    var loggedIn = false;
    await tester.pumpWidget(
      _wrap(
        auth,
        LoginScreen(
          onLoggedIn: () => loggedIn = true,
          onGoogleSignIn: (service) async {
            await service.register(
              name: 'Marta',
              email: 'marta@gmail.com',
              password: 'oauth-token-password',
            );
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pumpAndSettle();

    expect(auth.isAuthenticated, isTrue);
    expect(auth.isGuest, isFalse);
    expect(auth.currentUser?.email, 'marta@gmail.com');
    expect(loggedIn, isTrue);
  });

  testWidgets('cancelar Google Sign-In no muestra error ni inicia sesión',
      (tester) async {
    _phoneSize(tester);
    final auth = AuthService();
    var loggedIn = false;
    await tester.pumpWidget(
      _wrap(
        auth,
        LoginScreen(
          onLoggedIn: () => loggedIn = true,
          onGoogleSignIn: (_) async => false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pumpAndSettle();

    expect(auth.isAuthenticated, isFalse);
    expect(loggedIn, isFalse);
    expect(find.byIcon(Icons.error_outline), findsNothing);
  });

  testWidgets('error de AuthException en Google Sign-In se muestra en línea',
      (tester) async {
    _phoneSize(tester);
    final auth = AuthService();
    await tester.pumpWidget(
      _wrap(
        auth,
        LoginScreen(
          onGoogleSignIn: (_) async {
            throw const AuthException('No se pudo validar tu cuenta de Google.');
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pumpAndSettle();

    expect(
      find.text('No se pudo validar tu cuenta de Google.'),
      findsOneWidget,
    );
    expect(auth.isAuthenticated, isFalse);
  });

  testWidgets('AuthGate muestra login sin sesión y reenvía onGoogleSignIn',
      (tester) async {
    _phoneSize(tester);
    final auth = AuthService();
    await tester.pumpWidget(
      _wrap(
        auth,
        AuthGate(
          onGoogleSignIn: (service) async {
            await service.register(
              name: 'Google User',
              email: 'g@gmail.com',
              password: 'oauth-token-password',
            );
            return true;
          },
          signedInBuilder: (_) => const Text('APP'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('APP'), findsNothing);

    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pumpAndSettle();

    expect(find.text('APP'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('googleButtonBuilder (web) reemplaza el botón propio, arriba del invitado',
      (tester) async {
    _phoneSize(tester);
    final auth = AuthService();
    await tester.pumpWidget(
      _wrap(
        auth,
        LoginScreen(
          onGoogleSignIn: (_) async => false,
          googleButtonBuilder: (_) => const SizedBox(
            width: 240,
            height: 44,
            child: Text('GIS'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GIS'), findsOneWidget);
    expect(find.byKey(const Key('login-google')), findsNothing);
    final googleTop =
        tester.getTopLeft(find.byKey(const Key('login-google-sdk'))).dy;
    final guestTop = tester.getTopLeft(find.byKey(const Key('login-guest'))).dy;
    expect(googleTop, lessThan(guestTop));
  });

  testWidgets('fuera de web googleWebButtonBuilder es null y queda el botón propio',
      (tester) async {
    expect(googleWebButtonBuilder, isNull);

    _phoneSize(tester);
    await tester.pumpWidget(
      _wrap(
        AuthService(),
        LoginScreen(
          onGoogleSignIn: (_) async => false,
          googleButtonBuilder: googleWebButtonBuilder,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-google')), findsOneWidget);
    expect(find.byKey(const Key('login-google-sdk')), findsNothing);
  });

  testWidgets('AuthGate (web) muestra la app cuando la sesión llega por evento',
      (tester) async {
    _phoneSize(tester);
    final auth = AuthService();
    await tester.pumpWidget(
      _wrap(
        auth,
        AuthGate(
          googleButtonBuilder: (_) => const Text('GIS'),
          signedInBuilder: (_) => const Text('APP'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('GIS'), findsOneWidget);

    // Simula el evento de Google: AuthService guarda la sesión por su cuenta,
    // sin que el login haya llamado a nada.
    await auth.register(
      name: 'Google User',
      email: 'g@gmail.com',
      password: 'oauth-token-password',
    );
    await tester.pumpAndSettle();

    expect(find.text('APP'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('AuthGate salta el login si hay sesión guardada', (tester) async {
    _phoneSize(tester);
    SharedPreferences.setMockInitialValues({
      'alacena_auth_session_v1': jsonEncode(
        const UserSession(id: 'u1', name: 'Anne', email: 'anne@gmail.com')
            .toJson(),
      ),
    });
    await tester.pumpWidget(
      _wrap(AuthService(), AuthGate(signedInBuilder: (_) => const Text('APP'))),
    );
    await tester.pumpAndSettle();

    expect(find.text('APP'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('LoginScreen se renderiza limpio en modo oscuro', (tester) async {
    _phoneSize(tester);
    AppColors.dark = true;
    addTearDown(() => AppColors.dark = false);

    final auth = AuthService();
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthService>.value(
        value: auth,
        child: MaterialApp(
          theme: AppTheme.build(),
          home: LoginScreen(onGoogleSignIn: (_) async => false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-logo')), findsOneWidget);
    expect(find.byKey(const Key('login-google')), findsOneWidget);
    expect(find.byKey(const Key('login-guest')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
