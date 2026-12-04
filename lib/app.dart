import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'auth/auth_provider.dart';
import 'auth/auth_service.dart';
import 'auth/login_page.dart';
import 'cart/cart_store.dart';
import 'catalogue/catalogue_home.dart';
import 'catalogue/catalogue_store.dart';
import 'clothing_creation/add_clothing_page.dart';
import 'clothing_creation/cloudinary_service.dart';
import 'clothing_creation/image_browser.dart';
import 'profile/profile_page.dart';
import 'profile/profile_store.dart';

Widget createClothifyApp() {
  final auth = FirebaseAuth.instance;
  final firestore = FirebaseFirestore.instance;
  final service = AuthService(auth, firestore);
  final catalogue = CatalogueStore(firestore);
  final cart = CartStore(firestore, auth);
  final profile = ProfileStore(firestore, auth);
  const cloudinary = CloudinaryService(
    String.fromEnvironment('CLOUDINARY_CLOUD_NAME'),
    String.fromEnvironment('CLOUDINARY_UPLOAD_PRESET'),
  );

  return MainApp(
    signIn: service.signIn,
    signOut: service.signOut,
    signedInHome: CatalogueHome(
      watchClothes: catalogue.watchClothes,
      addToCart: cart.add,
      watchCart: cart.watchEntries,
      removeFromCart: cart.remove,
      profilePage: Builder(
        builder: (context) => ProfilePage(
          loadProfile: profile.load,
          saveProfile: profile.save,
          updatePassword: service.updatePassword,
          onAddClothing: () async {
            final created = await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) => AddClothingPage(
                  draftId: catalogue.newClothingId(),
                  pickImage: pickImage,
                  uploadImage: cloudinary.upload,
                  uploadConfigured: cloudinary.isConfigured,
                  classifyImage: classifyImage,
                  discardImage: cloudinary.discard,
                  createClothing: catalogue.createClothing,
                ),
              ),
            );
            if (created == true && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Vêtement ajouté au catalogue.')),
              );
            }
          },
        ),
      ),
    ),
  );
}

class MainApp extends StatelessWidget {
  const MainApp({
    super.key,
    required this.signIn,
    required this.signOut,
    required this.signedInHome,
  });

  final SignIn signIn;
  final Future<void> Function() signOut;
  final Widget signedInHome;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthProvider(signIn, signOut),
      child: MaterialApp(
        title: 'Clothify',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          fontFamily: 'Inter',
          textTheme: _textTheme,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF29231E),
            primary: const Color(0xFF29231E),
            surface: const Color(0xFFFAF7F1),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: _buttonStyleWithFocusRing(
              FilledButton.styleFrom(
                minimumSize: const Size(48, 48),
                tapTargetSize: MaterialTapTargetSize.padded,
                visualDensity: VisualDensity.standard,
              ),
              const Color(0xFFFAF7F1),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: _buttonStyleWithFocusRing(
              OutlinedButton.styleFrom(
                minimumSize: const Size(48, 48),
                tapTargetSize: MaterialTapTargetSize.padded,
                visualDensity: VisualDensity.standard,
              ),
              const Color(0xFF29231E),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: _buttonStyleWithFocusRing(
              TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                tapTargetSize: MaterialTapTargetSize.padded,
                visualDensity: VisualDensity.standard,
              ),
              const Color(0xFF29231E),
            ),
          ),
          iconButtonTheme: IconButtonThemeData(
            style: _buttonStyleWithFocusRing(
              IconButton.styleFrom(
                minimumSize: const Size(48, 48),
                tapTargetSize: MaterialTapTargetSize.padded,
                visualDensity: VisualDensity.standard,
              ),
              const Color(0xFF29231E),
            ),
          ),
          inputDecorationTheme: const InputDecorationTheme(
            border: OutlineInputBorder(),
          ),
        ),
        home: Consumer<AuthProvider>(
          builder: (context, auth, child) {
            if (auth.isSignedIn) {
              return signedInHome;
            }
            return const LoginPage();
          },
        ),
      ),
    );
  }
}

TextStyle? _editorialStyle(TextStyle? style) => style?.copyWith(
  fontFamily: 'Playfair Display',
  fontWeight: FontWeight.w600,
);

ButtonStyle _buttonStyleWithFocusRing(ButtonStyle style, Color color) =>
    style.copyWith(
      side: WidgetStateProperty.resolveWith<BorderSide?>(
        (states) => states.contains(WidgetState.focused)
            ? BorderSide(color: color, width: 2)
            : null,
      ),
    );

final _textTheme = () {
  final base = ThemeData.light().textTheme.apply(fontFamily: 'Inter');
  return base.copyWith(
    displayLarge: _editorialStyle(base.displayLarge),
    displayMedium: _editorialStyle(base.displayMedium),
    displaySmall: _editorialStyle(base.displaySmall),
    headlineLarge: _editorialStyle(base.headlineLarge),
    headlineMedium: _editorialStyle(base.headlineMedium),
    headlineSmall: _editorialStyle(base.headlineSmall),
    titleLarge: _editorialStyle(base.titleLarge),
  );
}();
