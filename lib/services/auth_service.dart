import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_role.dart';

/// Result of a login attempt: either an error message or the user's role.
class AuthResult {
  final String? error;
  final UserRole role;
  const AuthResult.success(this.role) : error = null;
  const AuthResult.failure(this.error) : role = UserRole.customer;
}

/// Firebase Authentication + the user's profile document in Firestore
/// (collection "users", document id = the user's uid, field "role").
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<AuthResult> signIn({required String email, required String password}) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final role = await _readRole(cred.user!.uid);
      return AuthResult.success(role);
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(authMessage(e));
    } on FirebaseException catch (e) {
      await _auth.signOut(); // signed in, but the profile could not be read
      return AuthResult.failure(firestoreMessage(e));
    } catch (_) {
      return const AuthResult.failure('Something went wrong. Please try again.');
    }
  }

  /// Creates a customer account. Returns null on success or an error message.
  Future<String?> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await cred.user!.updateDisplayName(name);
      await _db.collection('users').doc(cred.user!.uid).set({
        'name': name,
        'email': email.trim(),
        'phone': '+92$phone',
        'role': 'customer', // restaurants/admins are created by an admin, never here
        'createdAt': FieldValue.serverTimestamp(),
      });
      return null;
    } on FirebaseAuthException catch (e) {
      return authMessage(e);
    } on FirebaseException catch (e) {
      return firestoreMessage(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  Future<String?> sendPasswordReset({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return authMessage(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  Future<void> signOut() => _auth.signOut();

  /// Role of the user who is already signed in (auto-login), or null if nobody is.
  Future<UserRole?> currentUserRole() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      return await _readRole(user.uid);
    } catch (_) {
      return null; // treat as signed out; the login screen will appear
    }
  }

  Future<UserRole> _readRole(String uid) async {
    final snap = await _db.collection('users').doc(uid).get();
    final value = snap.data()?['role'] as String?;
    return UserRole.values.firstWhere(
      (r) => r.name == value,
      orElse: () => UserRole.customer,
    );
  }

  static String authMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
      default:
        return 'Authentication failed (${e.code}).';
    }
  }

  static String firestoreMessage(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'You do not have permission to do that.';
      case 'unavailable':
        return 'Cannot reach the server. Check your connection.';
      default:
        return 'Database error (${e.code}).';
    }
  }
}