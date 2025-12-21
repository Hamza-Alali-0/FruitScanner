import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserProfile {
  final String uid;
  final String? firstName;
  final String? lastName;
  final String? email;
  final String? photoBase64;

  const UserProfile({
    required this.uid,
    this.firstName,
    this.lastName,
    this.email,
    this.photoBase64,
  });

  String get fullName {
    final fn = (firstName ?? '').trim();
    final ln = (lastName ?? '').trim();
    final combined = [fn, ln].where((s) => s.isNotEmpty).join(' ');
    if (combined.isNotEmpty) return combined;
    final mail = (email ?? '').trim();
    if (mail.isNotEmpty) return mail.split('@').first;
    return 'Utilisateur';
  }

  bool get hasPhoto => (photoBase64 ?? '').trim().isNotEmpty;

  Uint8List? get photoBytes {
    final b64 = (photoBase64 ?? '').trim();
    if (b64.isEmpty) return null;
    try {
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }

  static UserProfile fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserProfile(
      uid: doc.id,
      firstName: (data['firstName'] as String?)?.trim(),
      lastName: (data['lastName'] as String?)?.trim(),
      email: (data['email'] as String?)?.trim(),
      photoBase64: (data['photoBase64'] as String?)?.trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'photoBase64': photoBase64,
    };
  }
}

class UserProfileService {
  UserProfileService._();

  static final UserProfileService instance = UserProfileService._();

  final _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _docRef(String uid) {
    return _db.collection('users').doc(uid);
  }

  Stream<UserProfile?> watchCurrentUserProfile() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Stream<UserProfile?>.empty();
    return _docRef(user.uid).snapshots().map((snap) {
      if (!snap.exists) return null;
      return UserProfile.fromDoc(snap);
    });
  }

  Future<UserProfile?> fetchCurrentUserProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final snap = await _docRef(user.uid).get();
    if (!snap.exists) return null;
    return UserProfile.fromDoc(snap);
  }

  Future<void> upsertCurrentUserProfile({
    required String firstName,
    required String lastName,
    String? email,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Utilisateur non connecté.');

    await _docRef(user.uid).set({
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'email': (email ?? user.email ?? '').trim(),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> ensureUserDocExists() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final ref = _docRef(user.uid);
    final snap = await ref.get();
    if (snap.exists) return;

    final display = (user.displayName ?? '').trim();
    final parts = display
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    final firstName = parts.isNotEmpty ? parts.first : '';
    final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';

    await ref.set({
      'firstName': firstName,
      'lastName': lastName,
      'email': (user.email ?? '').trim(),
      'photoBase64': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updatePhotoBase64(String base64Image) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Utilisateur non connecté.');

    await _docRef(user.uid).set({
      'photoBase64': base64Image.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
