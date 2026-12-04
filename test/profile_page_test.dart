import 'package:clothify/auth/auth_service.dart';
import 'package:clothify/catalogue/catalogue_home.dart';
import 'package:clothify/main.dart';
import 'package:clothify/profile/profile_page.dart';
import 'package:clothify/profile/user_profile.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('profile fields validate and save without touching Auth', (
    tester,
  ) async {
    final submissions = <ProfileDetails>[];
    await tester.pumpWidget(
      profileApp(
        save: (_, details) async => submissions.add(details),
        updatePassword: (_, {currentPassword}) async =>
            fail('The empty password must not call Auth'),
      ),
    );
    await signInAndOpenProfile(tester);
    expect(tester.widget<TextField>(field('Login')).readOnly, isTrue);
    final password = tester.widget<TextField>(field('Nouveau mot de passe'));
    expect(password.obscureText, isTrue);
    expect(password.controller!.text, isEmpty);
    expect(
      tester.widget<TextField>(field('Code postal')).keyboardType,
      TextInputType.number,
    );
    expect(find.text('01/02/2000'), findsOneWidget);

    await tester.enterText(field('Anniversaire'), '31/02/2024');
    await submit(tester, 'Valider');
    expect(
      find.text('Saisissez une date au format JJ/MM/AAAA.'),
      findsOneWidget,
    );
    expect(submissions, isEmpty);

    await tester.enterText(field('Anniversaire'), '01/01/9999');
    await submit(tester, 'Valider');
    expect(find.text('Saisissez une date non future.'), findsOneWidget);
    expect(submissions, isEmpty);

    await tester.enterText(field('Anniversaire'), '01/02/2000');
    await tester.enterText(field('Adresse'), 'Adresse mise à jour');
    await tester.enterText(field('Code postal'), '00x12a0');
    await submit(tester, 'Valider');
    expect(submissions.single.address, 'Adresse mise à jour');
    expect(submissions.single.postalCode, '00120');
    expect(find.text('Profil enregistré.'), findsOneWidget);
  });

  testWidgets(
    'recent login prompt reports the saved profile and retries Auth',
    (tester) async {
      var profileWrites = 0;
      final credentials = <String?>[];
      await tester.pumpWidget(
        profileApp(
          save: (_, _) async => profileWrites++,
          updatePassword: (password, {currentPassword}) async {
            expect(password, 'new-test-password');
            credentials.add(currentPassword);
            if (currentPassword == null) {
              throw FirebaseAuthException(code: 'requires-recent-login');
            }
          },
        ),
      );
      await signInAndOpenProfile(tester);
      await tester.enterText(field('Adresse'), 'Adresse modifiée');
      await tester.enterText(
        field('Nouveau mot de passe'),
        'new-test-password',
      );
      await submit(tester, 'Valider');
      expect(profileWrites, 1);
      expect(credentials, [null]);
      expect(find.textContaining('Profil enregistré.'), findsOneWidget);
      expect(
        find.textContaining('Confirmez votre mot de passe actuel'),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(field('Mot de passe actuel')).obscureText,
        isTrue,
      );

      await tester.ensureVisible(field('Mot de passe actuel'));
      await tester.enterText(field('Mot de passe actuel'), 'old-test-password');
      await submit(tester, 'Valider');
      expect(profileWrites, 1);
      expect(credentials, [null, 'old-test-password']);
      expect(find.text('Mot de passe mis à jour.'), findsOneWidget);
      expect(field('Mot de passe actuel'), findsNothing);
      expect(
        tester
            .widget<TextField>(field('Nouveau mot de passe'))
            .controller!
            .text,
        isEmpty,
      );
    },
  );

  testWidgets('sign-out returns to Login and disposes private form state', (
    tester,
  ) async {
    var signOuts = 0;
    await tester.pumpWidget(profileApp(signOut: () async => signOuts++));
    await signInAndOpenProfile(tester);
    await tester.enterText(field('Adresse'), 'Brouillon privé');
    await submit(tester, 'Se déconnecter');
    expect(signOuts, 1);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);

    await signInAndOpenProfile(tester);
    expect(find.text('Adresse de démo'), findsOneWidget);
    expect(find.text('Brouillon privé'), findsNothing);
  });
}

Widget profileApp({
  Future<void> Function(ProfileDetails before, ProfileDetails after)? save,
  UpdatePassword? updatePassword,
  Future<void> Function()? signOut,
}) => MainApp(
  signIn: (_, _) async {},
  signOut: signOut ?? () async {},
  signedInHome: CatalogueHome(
    watchClothes: () => Stream.value(const []),
    addToCart: (_) async {},
    watchCart: () => Stream.value(const []),
    removeFromCart: (_) async {},
    profilePage: ProfilePage(
      loadProfile: () async => UserProfile(
        login: 'demo@example.test',
        details: (
          birthday: DateTime.utc(2000, 2, 1),
          address: 'Adresse de démo',
          postalCode: '00200',
          city: 'Casablanca',
        ),
      ),
      saveProfile: save ?? (_, _) async {},
      updatePassword: updatePassword ?? (_, {currentPassword}) async {},
    ),
  ),
);

Finder field(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

Future<void> signInAndOpenProfile(WidgetTester tester) async {
  await tester.enterText(field('Login'), 'demo@example.test');
  await tester.enterText(field('Password'), 'only-a-test-secret');
  await submit(tester, 'Se connecter');
  await tester.tap(find.text('Profil'));
  await tester.pumpAndSettle();
}

Future<void> submit(WidgetTester tester, String label) async {
  final button = find.text(label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}
