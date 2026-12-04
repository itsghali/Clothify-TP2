import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'user_profile.dart';

class ProfileStore {
  const ProfileStore(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  static const _timeout = Duration(seconds: 15);

  DocumentReference<Map<String, dynamic>> get _profile {
    final user = _auth.currentUser;
    if (user == null) throw StateError('No authenticated profile owner');
    return _firestore.collection('users').doc(user.uid);
  }

  Future<UserProfile> load() async {
    final snapshot = await _profile
        .get(const GetOptions(source: Source.server))
        .timeout(_timeout);
    final data = snapshot.data();
    if (data == null) throw StateError('Profile is missing');

    final birthday = (data['birthday'] as Timestamp).toDate().toUtc();
    return UserProfile(
      login: data['login'] as String,
      details: (
        birthday: DateTime.utc(birthday.year, birthday.month, birthday.day),
        address: data['address'] as String,
        postalCode: data['postalCode'] as String,
        city: data['city'] as String,
      ),
    );
  }

  Future<void> save(ProfileDetails before, ProfileDetails after) async {
    final changes = <String, Object>{
      if (after.birthday != before.birthday)
        'birthday': Timestamp.fromDate(after.birthday),
      if (after.address != before.address) 'address': after.address,
      if (after.postalCode != before.postalCode) 'postalCode': after.postalCode,
      if (after.city != before.city) 'city': after.city,
    };
    if (changes.isEmpty) return;
    await _profile.update(changes).timeout(_timeout);
  }
}
