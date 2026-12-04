import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'
    show FirebaseAuth, Persistence;
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

const _projectId = 'demo-clothify';
const _emulatorHost = String.fromEnvironment('CLOTHIFY_E2E_EMULATOR_HOST');

Future<void> main() async {
  if (!const bool.fromEnvironment('CLOTHIFY_E2E') ||
      _emulatorHost != '127.0.0.1') {
    throw StateError(
      'The emulator-only entrypoint requires explicit loopback configuration.',
    );
  }

  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'emulator-only',
      appId: '1:123:web:clothify-e2e',
      messagingSenderId: '123',
      projectId: _projectId,
      authDomain: 'demo-clothify.firebaseapp.com',
    ),
  );

  final auth = FirebaseAuth.instance;
  auth.useAuthEmulator(_emulatorHost, 9099);
  FirebaseFirestore.instance.useFirestoreEmulator(_emulatorHost, 8080);
  await auth.setPersistence(Persistence.NONE);
  if (auth.currentUser != null) await auth.signOut();

  runApp(createClothifyApp());
}
