import 'package:firebase_auth/firebase_auth.dart'
    show FirebaseAuth, Persistence;
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'firebase_options.dart';

export 'app.dart' show MainApp, createClothifyApp;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final auth = FirebaseAuth.instance;
  // A previous build may have left a session in persistent browser storage.
  await auth.setPersistence(Persistence.NONE);
  if (auth.currentUser != null) {
    await auth.signOut();
  }

  runApp(createClothifyApp());
}
