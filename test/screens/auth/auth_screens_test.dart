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

  testWidgets('invitado entra en 1 clic', (tester) async {
    _phoneSize(tester);
    final auth = AuthService();
    var loggedIn = false;
    await tester.pumpWidget(
      _wrap(auth, LoginScreen(onLoggedIn: () => loggedIn = true)),
    );

    expect(find.byKey(const Key('login-logo')), findsOneWidget);

    await tester.tap(find.text('Entrar como invitado'));
    await tester.pumpAndSettle();

    expect(auth.isAuthenticated, isTrue);
    expect(auth.isGuest, isTrue);
    expect(loggedIn, isTrue);
  });

  testWidgets('muestra el error de login del servicio', (tester) async {
    _phoneSize(tester);
    final auth = AuthService();
    await tester.pumpWidget(_wrap(auth, const LoginScreen()));

    await tester.enterText(find.byKey(const Key('login-email')), 'nadie@x.com');
    await tester.enterText(find.byKey(const Key('login-password')), 'secreta');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('No encontramos una cuenta con ese correo.'), findsOneWidget);
    expect(auth.isAuthenticated, isFalse);
  });

  testWidgets('registro crea la cuenta y vuelve', (tester) async {
    _phoneSize(tester);
    final auth = AuthService();
    var loggedIn = false;
    await tester.pumpWidget(
      _wrap(auth, LoginScreen(onLoggedIn: () => loggedIn = true)),
    );

    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('register-name')), 'Anne');
    await tester.enterText(find.byKey(const Key('register-email')), 'anne@x.com');
    await tester.enterText(find.byKey(const Key('register-password')), 'secreta123');
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    expect(auth.currentUser?.name, 'Anne');
    expect(loggedIn, isTrue);
    expect(find.byKey(const Key('register-submit')), findsNothing);
  });

  testWidgets('AuthGate muestra login sin sesión', (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(
      _wrap(AuthService(), AuthGate(signedInBuilder: (_) => const Text('APP'))),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('APP'), findsNothing);
  });

  testWidgets('AuthGate salta el login si hay sesión guardada', (tester) async {
    _phoneSize(tester);
    SharedPreferences.setMockInitialValues({
      'alacena_auth_session_v1': jsonEncode(
        const UserSession(id: 'u1', name: 'Anne', email: 'anne@x.com').toJson(),
      ),
    });
    await tester.pumpWidget(
      _wrap(AuthService(), AuthGate(signedInBuilder: (_) => const Text('APP'))),
    );
    await tester.pumpAndSettle();

    expect(find.text('APP'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });
}
