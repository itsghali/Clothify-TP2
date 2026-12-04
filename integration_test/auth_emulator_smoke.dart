import 'dart:convert';

import 'package:clothify/auth/auth_service.dart';
import 'package:clothify/cart/cart_store.dart';
import 'package:clothify/catalogue/catalogue_store.dart';
import 'package:clothify/profile/profile_store.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await checkAuthentication();
    debugPrint(
      'CLOTHIFY_SMOKE_PASS: auth, catalogue, cart, profile validation and isolation, password reauthentication and logout',
    );
  } catch (error) {
    debugPrint('CLOTHIFY_SMOKE_FAIL: $error');
    rethrow;
  }
}

Future<void> checkAuthentication() async {
  const project = 'demo-clothify';
  const password = 'only-for-the-local-emulator';
  final app = await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'demo-key-for-local-emulator',
      appId: '1:123456789:web:0000000000000000',
      messagingSenderId: '123456789',
      projectId: project,
    ),
  );
  final auth = FirebaseAuth.instanceFor(app: app);
  await auth.useAuthEmulator('127.0.0.1', 9099);
  await auth.setPersistence(Persistence.NONE);
  final firestore = FirebaseFirestore.instanceFor(app: app);
  firestore.useFirestoreEmulator('127.0.0.1', 8080);
  final service = AuthService(auth, firestore);

  final suffix = DateTime.now().microsecondsSinceEpoch;
  final emailWithProfile = 'profile-$suffix@example.test';
  final emailWithoutProfile = 'no-profile-$suffix@example.test';
  final credential = await auth.createUserWithEmailAndPassword(
    email: emailWithProfile,
    password: password,
  );
  final profileUid = credential.user!.uid;
  final response = await http.patch(
    Uri.parse(
      'http://127.0.0.1:8080/v1/projects/$project/databases/(default)/documents/users/$profileUid',
    ),
    headers: {
      'Authorization': 'Bearer owner',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'fields': {
        'login': {'stringValue': emailWithProfile},
        'birthday': {'timestampValue': '2000-02-01T00:00:00Z'},
        'address': {'stringValue': 'Adresse de démo'},
        'postalCode': {'stringValue': '00200'},
        'city': {'stringValue': 'Casablanca'},
      },
    }),
  );
  require(response.statusCode == 200, 'Emulator profile fixture failed');
  await auth.signOut();
  await auth.createUserWithEmailAndPassword(
    email: emailWithoutProfile,
    password: password,
  );
  await auth.signOut();

  await service.signIn(emailWithProfile, password);
  require(auth.currentUser?.uid == profileUid, 'Own profile sign-in failed');
  await auth.signOut();

  try {
    await service.signIn(emailWithoutProfile, password);
    throw StateError('Missing profile was accepted');
  } on LoginFailure catch (error) {
    require(error.code == 'profile-not-found', 'Wrong profile failure code');
    require(auth.currentUser == null, 'Missing profile left a session open');
  }

  try {
    await service.signIn(emailWithProfile, 'incorrect-password');
    throw StateError('Wrong password was accepted');
  } on FirebaseAuthException {
    require(auth.currentUser == null, 'Wrong password left a session open');
  }

  await requireDenied(firestore, profileUid);
  await auth.signInWithEmailAndPassword(
    email: emailWithoutProfile,
    password: password,
  );
  await requireDenied(firestore, profileUid);
  await auth.signOut();
  await checkCatalogue(
    project,
    auth,
    firestore,
    emailWithProfile,
    emailWithoutProfile,
    password,
    profileUid,
  );
  await checkProfile(
    auth,
    firestore,
    service,
    emailWithProfile,
    emailWithoutProfile,
    password,
    profileUid,
  );
}

Future<void> requireDenied(FirebaseFirestore firestore, String uid) async {
  try {
    await firestore
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server));
    throw StateError('Profile access was allowed');
  } on FirebaseException catch (error) {
    require(error.code == 'permission-denied', 'Unexpected Firestore error');
  }
}

void require(bool condition, String description) {
  if (!condition) throw StateError(description);
}

Future<void> checkCatalogue(
  String project,
  FirebaseAuth auth,
  FirebaseFirestore firestore,
  String emailWithProfile,
  String emailWithoutProfile,
  String password,
  String profileUid,
) async {
  final base =
      'http://127.0.0.1:8080/v1/projects/$project/databases/(default)/documents';
  final clothes = firestore.collection('clothes');
  final store = CatalogueStore(firestore);
  final cartStore = CartStore(firestore, auth);
  final id = 'veste-denim-${DateTime.now().microsecondsSinceEpoch}';
  final headers = {
    'Authorization': 'Bearer owner',
    'Content-Type': 'application/json',
  };

  Future<void> seedPrice(int price) async {
    final result = await http.patch(
      Uri.parse('$base/clothes/$id'),
      headers: headers,
      body: jsonEncode({
        'fields': {
          'imageUrl': {'stringValue': 'https://example.test/veste.jpg'},
          'title': {'stringValue': 'Veste denim'},
          'category': {'stringValue': 'Veste'},
          'size': {'stringValue': 'M'},
          'brand': {'stringValue': 'Clothify'},
          'price': {'integerValue': '$price'},
        },
      }),
    );
    require(result.statusCode == 200, 'Catalogue fixture was not stored');
  }

  await requirePermissionDenied(
    () => clothes.get(const GetOptions(source: Source.server)),
  );
  await auth.signInWithEmailAndPassword(
    email: emailWithoutProfile,
    password: password,
  );
  final otherUid = auth.currentUser!.uid;
  await requirePermissionDenied(
    () => clothes.get(const GetOptions(source: Source.server)),
  );
  await auth.signOut();

  await seedPrice(249);
  await auth.signInWithEmailAndPassword(
    email: emailWithProfile,
    password: password,
  );
  final first = await store
      .watchClothes()
      .firstWhere(
        (items) => items.any((item) => item.id == id && item.price == 249),
      )
      .timeout(const Duration(seconds: 12));
  require(
    first.where((item) => item.id == id).length == 1,
    'Unexpected catalogue rows',
  );

  final changed = store
      .watchClothes()
      .firstWhere(
        (items) => items.any((item) => item.id == id && item.price == 269),
      )
      .timeout(const Duration(seconds: 12));
  await seedPrice(269);
  await changed;

  await cartStore.add(id);
  await cartStore.add(id);
  final userCart = firestore
      .collection('users')
      .doc(profileUid)
      .collection('cartItems');
  final otherCart = firestore
      .collection('users')
      .doc(otherUid)
      .collection('cartItems');

  await requirePermissionDenied(() => userCart.add({'clothingId': 'missing'}));
  await requirePermissionDenied(
    () => userCart.add({'clothingId': id, 'price': 0}),
  );
  await requirePermissionDenied(() => otherCart.add({'clothingId': id}));

  final cart = await http.get(
    Uri.parse('$base/users/$profileUid/cartItems'),
    headers: headers,
  );
  require(cart.statusCode == 200, 'Could not inspect own cart fixture');
  final rows =
      (jsonDecode(cart.body) as Map<String, dynamic>)['documents'] as List;
  require(rows.length == 2, 'Two taps did not create two cart entries');
  for (final row in rows) {
    require(
      row['fields']['clothingId']['stringValue'] == id,
      'Cart entry points to the wrong garment',
    );
  }
  final entries = await cartStore
      .watchEntries()
      .firstWhere((entries) => entries.length == 2)
      .timeout(const Duration(seconds: 12));
  final removed = entries.first.id;
  final kept = entries.last.id;
  require(
    removed != kept && entries.every((entry) => entry.clothingId == id),
    'Duplicate garments did not get independent cart IDs',
  );
  await requirePermissionDenied(
    () => userCart.doc(removed).update({'clothingId': id}),
  );
  final afterRemoval = cartStore
      .watchEntries()
      .firstWhere((entries) => entries.length == 1)
      .timeout(const Duration(seconds: 12));
  await cartStore.remove(removed);
  require((await afterRemoval).single.id == kept, 'Wrong cart entry removed');
  final deleted = await userCart
      .doc(removed)
      .get(const GetOptions(source: Source.server));
  require(!deleted.exists, 'Cart entry still exists on the server');
  final original = await clothes
      .doc(id)
      .get(const GetOptions(source: Source.server));
  require(
    original.exists && original.data()?['price'] == 269,
    'The cart write changed the catalogue',
  );
  await auth.signOut();
  await requirePermissionDenied(
    () => userCart.get(const GetOptions(source: Source.server)),
  );
  await requirePermissionDenied(() => userCart.doc(kept).delete());

  await auth.signInWithEmailAndPassword(
    email: emailWithoutProfile,
    password: password,
  );
  await requirePermissionDenied(
    () => otherCart.get(const GetOptions(source: Source.server)),
  );
  final otherProfile = await http.patch(
    Uri.parse('$base/users/$otherUid'),
    headers: headers,
    body: jsonEncode({
      'fields': {
        'displayName': {'stringValue': 'Second emulator profile'},
      },
    }),
  );
  require(otherProfile.statusCode == 200, 'Second profile fixture failed');
  await cartStore.add(id);
  final otherEntries = await otherCart.get(
    const GetOptions(source: Source.server),
  );
  require(otherEntries.size == 1, 'Second user cart is inconsistent');
  await requirePermissionDenied(
    () => userCart.get(const GetOptions(source: Source.server)),
  );
  await requirePermissionDenied(
    () => userCart.doc(kept).get(const GetOptions(source: Source.server)),
  );
  await requirePermissionDenied(() => userCart.doc(kept).delete());

  await auth.signOut();
  await auth.signInWithEmailAndPassword(
    email: emailWithProfile,
    password: password,
  );
  final ownerEntries = await userCart.get(
    const GetOptions(source: Source.server),
  );
  require(
    ownerEntries.docs.single.id == kept,
    'Cross-account access changed the cart',
  );
  await requirePermissionDenied(
    () => otherCart.doc(otherEntries.docs.single.id).delete(),
  );
  await cartStore.remove(kept);
  require(
    (await userCart.get(const GetOptions(source: Source.server))).docs.isEmpty,
    'Cart should be empty after removing its final entry',
  );
  await auth.signOut();
}

Future<void> requirePermissionDenied(Future<dynamic> Function() attempt) async {
  try {
    await attempt();
    throw StateError('Firestore unexpectedly allowed the operation');
  } on FirebaseException catch (error) {
    require(error.code == 'permission-denied', 'Unexpected Firestore error');
  }
}

Future<void> checkProfile(
  FirebaseAuth auth,
  FirebaseFirestore firestore,
  AuthService service,
  String email,
  String otherEmail,
  String password,
  String uid,
) async {
  final owner = firestore.collection('users').doc(uid);
  await requirePermissionDenied(() => owner.update({'address': 'Anonymous'}));
  await auth.signInWithEmailAndPassword(email: otherEmail, password: password);
  await requirePermissionDenied(
    () => owner.update({'address': 'Cross account'}),
  );
  await service.signOut();

  await service.signIn(email, password);
  final store = ProfileStore(firestore, auth);
  final original = await store.load();
  require(original.login == email, 'Profile did not load its own login');
  await store.save(original.details, (
    address: 'Adresse vérifiée',
    birthday: original.details.birthday,
    postalCode: '00120',
    city: original.details.city,
  ));
  final saved = await store.load();
  require(
    saved.login == email &&
        saved.details.address == 'Adresse vérifiée' &&
        saved.details.postalCode == '00120' &&
        saved.details.birthday == original.details.birthday &&
        saved.details.city == original.details.city,
    'Profile patch was not preserved',
  );
  await requirePermissionDenied(() => owner.update({'login': otherEmail}));
  await requirePermissionDenied(() => owner.update({'postalCode': '1a'}));
  await requirePermissionDenied(() => owner.update({'address': '   '}));
  await requirePermissionDenied(
    () => owner.update({'city': FieldValue.delete()}),
  );
  await requirePermissionDenied(
    () => owner.update({'birthday': Timestamp.fromDate(DateTime.utc(2099))}),
  );
  await requirePermissionDenied(() => owner.update({'password': 'fixture'}));
  await requirePermissionDenied(() => owner.delete());
  await requirePermissionDenied(
    () => firestore.collection('users').add({'login': email}),
  );

  await service.signOut();
  require(auth.currentUser == null, 'Sign-out left an active Firebase session');
  await requireDenied(firestore, uid);
  await service.signIn(email, password);
  require(
    (await store.load()).details.address == 'Adresse vérifiée',
    'Profile changes did not persist',
  );
  const replacement = 'only-for-the-local-emulator-replacement';
  try {
    await service.updatePassword(
      replacement,
      currentPassword: 'incorrect-password',
    );
    throw StateError('Wrong reauthentication credential was accepted');
  } on FirebaseAuthException {
    require(
      auth.currentUser?.uid == uid,
      'Failed reauthentication changed the session',
    );
  }
  await service.updatePassword(replacement, currentPassword: password);
  await service.signOut();
  try {
    await service.signIn(email, password);
    throw StateError('Old password still works after replacement');
  } on FirebaseAuthException {
    require(auth.currentUser == null, 'Old password left a session open');
  }
  await service.signIn(email, replacement);
  require(
    (await store.load()).login == email,
    'New password did not preserve the same profile',
  );
  await service.signOut();
}
