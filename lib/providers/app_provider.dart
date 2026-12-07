import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../models/authorized_user.dart';

/// Application state provider.
/// Manages active user profile, BLE toggle state, command sending,
/// and Firebase Authentication operations.
class AppProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final NotificationService _notificationService = NotificationService();

  // ═══════════════════════════════════════════════════
  // STATE
  // ═══════════════════════════════════════════════════
  AuthorizedUser? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  String _activeUser = 'Jared Méndez';
  bool _bleActive = false;
  bool _isSendingCommand = false;

  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<AuthorizedUser?>? _userDocSubscription;

  // ═══════════════════════════════════════════════════
  // CONSTRUCTOR
  // ═══════════════════════════════════════════════════
  AppProvider() {
    _initAuthListener();
  }

  // ═══════════════════════════════════════════════════
  // GETTERS
  // ═══════════════════════════════════════════════════
  AuthService get authService => _authService;

  AuthorizedUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;

  String get activeUser => _activeUser;
  bool get bleActive => _bleActive;
  bool get isSendingCommand => _isSendingCommand;

  /// Returns the BLE advertising name based on the active user.
  String get bleName {
    final name = _activeUser.toLowerCase();
    if (name.contains('jared')) {
      return 'LLAVE_JARED';
    } else if (name.contains('invitado')) {
      return 'LLAVE_INVITADO';
    } else {
      final parts = _activeUser.trim().split(RegExp(r'\s+'));
      if (parts.isNotEmpty && parts.first.isNotEmpty) {
        return 'LLAVE_${parts.first.toUpperCase()}';
      }
      return 'LLAVE_ACCESO';
    }
  }

  // ═══════════════════════════════════════════════════
  // SETTERS / ACTION METHODS
  // ═══════════════════════════════════════════════════

  void _initAuthListener() {
    _authSubscription?.cancel();
    _authSubscription = _authService.authStateChanges.listen((User? firebaseUser) {
      _userDocSubscription?.cancel();
      if (firebaseUser == null) {
        _currentUser = null;
        _notificationService.dispose();
        notifyListeners();
      } else {
        // Initialize notifications and start listening
        _notificationService.initialize().then((_) {
          _notificationService.requestPermissions();
          _notificationService.startListening();
        }).catchError((e) {
          debugPrint('[AppProvider] Error setting up notifications: $e');
        });

        // Listen to the user's Firestore document in real-time
        _userDocSubscription = _authService.userStream(firebaseUser.uid).listen((AuthorizedUser? user) {
          _currentUser = user;
          if (user != null) {
            _activeUser = user.nombre;
          }
          notifyListeners();
        });
      }
    });
  }

  void setActiveUser(String user) {
    _activeUser = user;
    notifyListeners();
  }

  void setBleActive(bool value) {
    _bleActive = value;
    notifyListeners();
  }

  void setIsSendingCommand(bool value) {
    _isSendingCommand = value;
    notifyListeners();
  }

  // ═══════════════════════════════════════════════════
  // AUTH OPERATIONS
  // ═══════════════════════════════════════════════════

  Future<bool> signIn(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _authService.signIn(email: email, password: password);
      _isLoading = false;
      if (user != null) {
        _currentUser = user;
        _activeUser = user.nombre;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(String email, String password, String name) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _authService.registerUser(
        email: email,
        password: password,
        nombre: name,
      );
      _isLoading = false;
      _currentUser = user;
      _activeUser = user.nombre;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();

    await _authService.signOut();
    _currentUser = null;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> toggleUserAccess(String uid, bool newState) async {
    try {
      await _authService.toggleUserAccess(uid, newState);
      notifyListeners();
    } catch (e) {
      debugPrint('[AppProvider] Error toggling user access: $e');
    }
  }

  Future<void> removeUser(String uid) async {
    try {
      await _authService.removeUser(uid);
      notifyListeners();
    } catch (e) {
      debugPrint('[AppProvider] Error removing user: $e');
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _userDocSubscription?.cancel();
    _notificationService.dispose();
    super.dispose();
  }
}
