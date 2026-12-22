import 'package:cloud_firestore/cloud_firestore.dart';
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

  test('pieczątki i wpis w dzienniku w jednej transakcji', () async {
    final db = FakeFirebaseFirestore();
    await db.doc('users/ola').set({'displayName': 'Ola', 'marketingConsent': false, 'stamps': 3, 'rewardsRedeemed': 0});
    final backend = FirebaseBackend(
      db: db,
      auth: MockFirebaseAuth(mockUser: user, signedIn: true),
    );
    await backend.addStamps('ola', 2);
    final card = (await db.doc('users/ola').get()).data()!;
    expect(card['stamps'], 5);
    final audit = (await db.doc('auditLog/${card['lastAuditId']}').get()).data()!;
    expect(audit['uid'], 'ala');
    expect(audit['path'], 'users/ola');
    expect(audit['stampsBefore'], 3);
    expect(audit['stampsAfter'], 5);
    expect(audit['rewardsAfter'], 0);
  });

  test('zgoda marketingowa z datą, wycofanie czyści datę', () async {
    final db = FakeFirebaseFirestore();
    final backend = FirebaseBackend(
      db: db,
      auth: MockFirebaseAuth(mockUser: user),
    );
    await backend.signInWithEmail('ala@example.com', 'haslo123');
    await backend.setMarketingConsent(true);
    var data = (await db.doc('users/ala').get()).data()!;
    expect(data['marketingConsent'], true);
    expect(data['marketingConsentAt'], isA<Timestamp>());
    await backend.setMarketingConsent(false);
    data = (await db.doc('users/ala').get()).data()!;
    expect(data['marketingConsent'], false);
    expect(data['marketingConsentAt'], isNull);
  });

  test('usunięcie konta kasuje profil i konto logowania', () async {
    final db = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(mockUser: user);
    final backend = FirebaseBackend(db: db, auth: auth);
    await backend.signInWithEmail('ala@example.com', 'haslo123');
    expect((await db.doc('users/ala').get()).exists, isTrue);
    await backend.deleteAccount(password: 'haslo123');
    expect((await db.doc('users/ala').get()).exists, isFalse);
  });

  test('nadwyżka pieczątek przechodzi na następną kartę', () async {
    final db = FakeFirebaseFirestore();
    await db.doc('users/ola').set({'displayName': 'Ola', 'marketingConsent': false, 'stamps': 8, 'rewardsRedeemed': 0});
    final backend = FirebaseBackend(db: db, auth: MockFirebaseAuth(mockUser: user, signedIn: true));
    await backend.addStamps('ola', 5);
    expect((await db.doc('users/ola').get()).data()!['stamps'], 13);
    await backend.redeemReward('ola');
    final card = (await db.doc('users/ola').get()).data()!;
    expect(card['stamps'], 3);
    expect(card['rewardsRedeemed'], 1);
  });
}
