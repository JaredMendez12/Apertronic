import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/constants.dart';
import '../models/authorized_user.dart';

/// Authentication and Firestore user management service.
/// Implements "El Guardián" — transactional user registration with seat limits.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ═══════════════════════════════════════════════════
  // AUTHENTICATION
  // ═══════════════════════════════════════════════════

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Register a new user with seat-limit enforcement via Firestore Transaction.
  /// "El Guardián": If non-admin seats >= 3, throws 'cupos-agotados'.
  Future<AuthorizedUser> registerUser({
    required String email,
    required String password,
    required String nombre,
  }) async {
    // Step 1: Create Firebase Auth user
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final uid = credential.user!.uid;

    // Step 2: Check seat limit before writing
    // Count existing non-admin users
    final allUsersSnapshot = await _firestore
        .collection(AppConstants.usersCollection)
        .where('rol', isNotEqualTo: AppConstants.adminRole)
        .get();

    final nonAdminCount = allUsersSnapshot.docs.length;

    if (nonAdminCount >= AppConstants.maxAuthorizedUsers) {
      // Delete the auth user since we can't register them
      await credential.user!.delete();
      throw FirebaseException(
        plugin: 'firestore',
        message: 'Cupos Agotados: No se pueden registrar más de ${AppConstants.maxAuthorizedUsers} usuarios.',
        code: 'cupos-agotados',
      );
    }

    // Step 3: Write user document within a transaction for atomicity
    final userRef =
        _firestore.collection(AppConstants.usersCollection).doc(uid);

    await _firestore.runTransaction((transaction) async {
      transaction.set(userRef, {
        'uid': uid,
        'nombre': nombre,
        'rol': AppConstants.userRole,
        'estado': true,
        'fecha_registro': FieldValue.serverTimestamp(),
      });
    });

    return AuthorizedUser(
      uid: uid,
      nombre: nombre,
      rol: AppConstants.userRole,
      estado: true,
      fechaRegistro: Timestamp.now(),
    );
  }

  /// Sign in an existing user and verify they are authorized.
  Future<AuthorizedUser?> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final uid = credential.user!.uid;

    // Fetch user profile from Firestore
    final doc = await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .get();

    if (!doc.exists) {
      await _auth.signOut();
      throw FirebaseException(
        plugin: 'firestore',
        message: 'Usuario no autorizado en el sistema.',
        code: 'no-autorizado',
      );
    }

    final user = AuthorizedUser.fromFirestore(doc);

    if (!user.estado) {
      await _auth.signOut();
      throw FirebaseException(
        plugin: 'firestore',
        message: 'Tu acceso ha sido deshabilitado por el administrador.',
        code: 'acceso-deshabilitado',
      );
    }

    return user;
  }

  /// Sign out the current user.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // ═══════════════════════════════════════════════════
  // REAL-TIME USER STREAM (Sync Guardian)
  // ═══════════════════════════════════════════════════

  /// Stream the current user's document for real-time state monitoring.
  /// If `estado` changes to false, downstream listeners can kill BLE.
  Stream<AuthorizedUser?> userStream(String uid) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      return AuthorizedUser.fromFirestore(doc);
    });
  }

  // ═══════════════════════════════════════════════════
  // ADMIN OPERATIONS
  // ═══════════════════════════════════════════════════

  /// Get all authorized users (admin only).
  Stream<List<AuthorizedUser>> allUsersStream() {
    return _firestore
        .collection(AppConstants.usersCollection)
        .orderBy('fecha_registro', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AuthorizedUser.fromFirestore(doc))
            .toList());
  }

  /// Toggle user access state (admin only).
  Future<void> toggleUserAccess(String uid, bool newState) async {
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .update({'estado': newState});
  }

  /// Remove a user from the authorized list (admin only).
  Future<void> removeUser(String uid) async {
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .delete();
  }
}
