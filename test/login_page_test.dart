import 'package:clothify/auth/auth_service.dart';
import 'package:clothify/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('opens with all approved login controls and a masked password', (
    tester,
  ) async {
    await tester.pumpWidget(
      MainApp(
        signedInHome: const TestHome(),
        signIn: (_, _) async {},
        signOut: () async {},
      ),
    );

    expect(find.text('Clothify'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).last).obscureText,
      isTrue,
    );
  });

  testWidgets('empty submission stays on Login without contacting Firebase', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      MainApp(
        signedInHome: const TestHome(),
        signOut: () async {},
        signIn: (_, _) async {
          calls++;
        },
      ),
    );
    await tester.tap(find.text('Se connecter'));
    await tester.pump();

    expect(calls, 0);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Saisissez une adresse email valide.'), findsOneWidget);
    expect(find.text('Saisissez votre mot de passe.'), findsOneWidget);
  });

  testWidgets('successful profile verification opens Acheter', (tester) async {
    await tester.pumpWidget(
      MainApp(
        signedInHome: const TestHome(),
        signOut: () async {},
        signIn: (email, password) async {
          expect(email, 'student@example.test');
          expect(password, 'sample-password');
        },
      ),
    );
    await fillAndSubmit(tester);
    expect(find.text('Acheter'), findsOneWidget);
    expect(find.text('Login'), findsNothing);
  });

  testWidgets('missing profile stays on Login and logs a safe code', (
    tester,
  ) async {
    final logs = <String>[];
    final previousDebugPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) logs.add(message);
    };
    addTearDown(() => debugPrint = previousDebugPrint);

    await tester.pumpWidget(
      MainApp(
        signedInHome: const TestHome(),
        signOut: () async {},
        signIn: (_, _) async => throw const LoginFailure('profile-not-found'),
      ),
    );
    await fillAndSubmit(tester);

    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Acheter'), findsNothing);
    expect(find.textContaining('Connexion impossible'), findsOneWidget);
    expect(logs, contains('Clothify sign-in failed (profile-not-found)'));
    expect(logs.join(), isNot(contains('student@example.test')));
    expect(logs.join(), isNot(contains('sample-password')));
  });
}

Future<void> fillAndSubmit(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).first, 'student@example.test');
  await tester.enterText(find.byType(TextField).last, 'sample-password');
  await tester.tap(find.text('Se connecter'));
  await tester.pumpAndSettle();
}

class TestHome extends StatelessWidget {
  const TestHome({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('Acheter')));
  }
}
