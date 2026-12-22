import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ice_rolls/backend/firebase_backend.dart';

void main() {
  final user = MockUser(uid: 'ala', email: 'ala@example.com', displayName: 'Ala', isEmailVerified: true);

  test('logowanie zakłada profil', () async {
    final db = FakeFirebaseFirestore();
    final backend = FirebaseBackend(
      db: db,
      auth: MockFirebaseAuth(mockUser: user),
    );
    await backend.signInWithEmail('ala@example.com', 'haslo123');
    final profile = await db.doc('users/ala').get();
    expect(profile.exists, isTrue);
    expect(profile.data()!['displayName'], 'Ala');
    expect(profile.data()!['marketingConsent'], false);
  });

  test('start z aktywną sesją dokłada brakujący profil', () async {
    final db = FakeFirebaseFirestore();
    final backend = FirebaseBackend(
      db: db,
      auth: MockFirebaseAuth(mockUser: user, signedIn: true),
    );
    final session = await backend.session().firstWhere((s) => s != null);
    expect(session!.uid, 'ala');
    await pumpEventQueue();
    expect((await db.doc('users/ala').get()).exists, isTrue);
  });

  test('istniejącego profilu nie nadpisuje', () async {
    final db = FakeFirebaseFirestore();
    await db.doc('users/ala').set({'displayName': 'Alicja', 'marketingConsent': true, 'stamps': 4});
    final backend = FirebaseBackend(
      db: db,
      auth: MockFirebaseAuth(mockUser: user),
    );
    await backend.signInWithGoogle();
    final data = (await db.doc('users/ala').get()).data()!;
    expect(data['displayName'], 'Alicja');
    expect(data['stamps'], 4);
  });

  test('błąd zapisu profilu nie jest połykany', () async {
    final auth = MockFirebaseAuth(mockUser: user);
    final db = FakeFirebaseFirestore(
      securityRules: '''
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} { allow read, write: if false; }
  }
}''',
    );
    final backend = FirebaseBackend(db: db, auth: auth);
    await expectLater(backend.signInWithEmail('ala@example.com', 'haslo123'), throwsA(anything));
  });
}
