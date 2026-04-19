import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService extends ChangeNotifier {
  final _auth = FirebaseAuth.instance;
  final _db   = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  bool isLoading = true;
  String? userRole;
  Map<String, dynamic>? userData;

  AuthService() {
    _auth.authStateChanges().listen(_onAuth);
  }

  Future<void> _onAuth(User? u) async {
    if (u != null) {
      final d = await _db.collection('users').doc(u.uid).get();
      userData = d.data();
      userRole = userData?['role'] ?? 'participant';
    } else {
      userRole = null;
      userData = null;
    }
    isLoading = false;
    notifyListeners();
  }

  Future<String?> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(), password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found': return 'Aucun compte avec cet email.';
        case 'wrong-password': return 'Mot de passe incorrect.';
        case 'invalid-credential': return 'Email ou mot de passe incorrect.';
        default: return 'Erreur : ${e.message}';
      }
    }
  }

  Future<String?> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    try {
      final c = await _auth.createUserWithEmailAndPassword(
        email: email.trim(), password: password);
      await c.user!.updateDisplayName(name);
      await _db.collection('users').doc(c.user!.uid).set({
        'uid': c.user!.uid,
        'name': name,
        'email': email.trim(),
        'role': role,
        'createdAt': FieldValue.serverTimestamp(),
        'totalScore': 0,
        'gamesPlayed': 0,
        'avatar': 'default',
      });
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use': return 'Email déjà utilisé.';
        case 'weak-password': return 'Mot de passe trop faible (min 6 chars).';
        default: return 'Erreur : ${e.message}';
      }
    }
  }

  Future<void> signOut() => _auth.signOut();
}
