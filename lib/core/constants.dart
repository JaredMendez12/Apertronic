/// Application-wide constants for Apertronic IoT
class AppConstants {
  // ═══════════════════════════════════════════════════
  // USER LIMITS
  // ═══════════════════════════════════════════════════
  static const int maxAuthorizedUsers = 3;
  static const String adminRole = 'admin';
  static const String userRole = 'usuario';

  // ═══════════════════════════════════════════════════
  // FIRESTORE COLLECTIONS
  // ═══════════════════════════════════════════════════
  static const String usersCollection = 'usuarios_autorizados';
  static const String historyCollection = 'historial_accesos';
  static const String alertsCollection = 'alertas';
  static const String remoteControlCollection = 'control_remoto';
  static const String pendingCardsCollection = 'tarjetas_pendientes';

  // ═══════════════════════════════════════════════════
  // BLE CONFIGURATION
  // ═══════════════════════════════════════════════════
  static const int bleTransmitDurationSeconds = 15;
  static const String bleServiceUuid = '0000FF01-0000-1000-8000-00805F9B34FB';

  /// Nombres BLE que se intentan poner como nombre del adaptador (best-effort).
  /// La identificación real de la llave va en manufacturer data (confiable en Android).
  static const String bleNameJared = 'LLAVE_JARED';
  static const String bleNameInvitado = 'LLAVE_INVITADO';

  // ═══════════════════════════════════════════════════
  // UI SIZES
  // ═══════════════════════════════════════════════════
  static const double mainButtonSize = 200.0;
}
