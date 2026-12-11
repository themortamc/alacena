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

  testWidgets('muestra Google como acceso principal e invitado como secundario',
      (tester) async {
    _phoneSize(tester);
    final auth = AuthService();
    await tester.pumpWidget(_wrap(auth, const LoginScreen()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-logo')), findsOneWidget);
    expect(find.byKey(const Key('login-google')), findsOneWidget);
    expect(find.byKey(const Key('login-guest')), findsOneWidget);
    expect(find.byKey(const Key('login-email')), findsNothing);
    expect(find.byKey(const Key('login-password')), findsNothing);

    final googleTop = tester.getTopLeft(find.byKey(const Key('login-google'))).dy;
    final guestTop = tester.getTopLeft(find.byKey(const Key('login-guest'))).dy;
    expect(googleTop, lessThan(guestTop));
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

  testWidgets(
      'selector local de Google inicia sesión y permite volver a entrar tras logout',
      (tester) async {
    _phoneSize(tester);
    final auth = AuthService();
    var loginCount = 0;
    await tester.pumpWidget(
      _wrap(auth, LoginScreen(onLoggedIn: () => loginCount++)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pumpAndSettle();

    expect(find.text('Elegir una cuenta'), findsOneWidget);
    await tester.tap(
      find.byKey(const Key('google-account-anne.alacena@gmail.com')),
    );
    await tester.pumpAndSettle();

    expect(auth.isAuthenticated, isTrue);
    expect(auth.isGuest, isFalse);
    expect(auth.currentUser?.name, 'Anne Cruz');
    expect(auth.currentUser?.email, 'anne.alacena@gmail.com');
    expect(loginCount, 1);

    // Cerrar sesión y volver a elegir la misma cuenta no debe fallar por duplicado.
    await auth.logout();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('google-account-anne.alacena@gmail.com')),
    );
    await tester.pumpAndSettle();

    expect(auth.isAuthenticated, isTrue);
    expect(auth.currentUser?.email, 'anne.alacena@gmail.com');
    expect(loginCount, 2);
  });

  testWidgets('selector local de Google permite usar otra cuenta',
      (tester) async {
    _phoneSize(tester);
    final auth = AuthService();
    await tester.pumpWidget(_wrap(auth, const LoginScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('google-use-other')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('google-custom-name')),
      'Sofía',
    );
    await tester.enterText(
      find.byKey(const Key('google-custom-email')),
      'sofia.cocina@gmail.com',
    );
    await tester.tap(find.byKey(const Key('google-custom-submit')));
    await tester.pumpAndSettle();

    expect(auth.isAuthenticated, isTrue);
    expect(auth.currentUser?.name, 'Sofía');
    expect(auth.currentUser?.email, 'sofia.cocina@gmail.com');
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

  testWidgets('acceso discreto con correo permite registrarse y entrar',
      (tester) async {
    _phoneSize(tester);
    final auth = AuthService();
    var loggedIn = false;
    await tester.pumpWidget(
      _wrap(auth, LoginScreen(onLoggedIn: () => loggedIn = true)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login-email-toggle')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-email')), findsOneWidget);
    await tester.tap(find.byKey(const Key('login-open-register')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('register-name')), 'Anne');
    await tester.enterText(
      find.byKey(const Key('register-email')),
      'anne@gmail.com',
    );
    await tester.enterText(
      find.byKey(const Key('register-password')),
      'secreta123',
    );
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    expect(auth.isAuthenticated, isTrue);
    expect(auth.currentUser?.email, 'anne@gmail.com');
    expect(loggedIn, isTrue);
  });

  testWidgets('LoginScreen se renderiza limpio en modo oscuro', (tester) async {
    _phoneSize(tester);
    AppColors.dark = true;
    addTearDown(() => AppColors.dark = false);

    final auth = AuthService();
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthService>.value(
        value: auth,
        child: MaterialApp(theme: AppTheme.build(), home: const LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-logo')), findsOneWidget);
    expect(find.byKey(const Key('login-google')), findsOneWidget);
    expect(find.byKey(const Key('login-guest')), findsOneWidget);
    expect(find.byKey(const Key('login-email-toggle')), findsOneWidget);
  });
}
