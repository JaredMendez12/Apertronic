import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/constants.dart';

/// Notification service for real-time Firestore events.
/// Manages two independent listeners and two notification channels:
///   - alertas        → security irregularities from the magnetic sensor
///   - historial_accesos → door-open confirmations from the ESP32
class NotificationService {
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  StreamSubscription<QuerySnapshot>? _alertSubscription;
  StreamSubscription<QuerySnapshot>? _accessSubscription;

  // ─── Security alerts channel ───
  static const String _alertChannelId = 'apertronic_alerts';
  static const String _alertChannelName = 'Alertas de Seguridad';
  static const String _alertChannelDesc =
      'Notificaciones de irregularidades detectadas por sensores IoT';

  // ─── Door-open channel ───
  static const String _accessChannelId = 'apertronic_access';
  static const String _accessChannelName = 'Accesos a la Puerta';
  static const String _accessChannelDesc =
      'Notificaciones cuando el ESP32 abre la cerradura';

  // ═══════════════════════════════════════════════════
  // INITIALIZATION
  // ═══════════════════════════════════════════════════

  /// Requests notification permissions.
  Future<void> requestPermissions() async {
    final status = await Permission.notification.status;
    if (status.isDenied || status.isPermanentlyDenied) {
      final result = await Permission.notification.request();
      debugPrint('[Notification] Permission request result: $result');
    }
  }

  Future<void> initialize() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint('[Notification] Tapped: ${response.payload}');
      },
    );

    final androidPlugin = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    // Security alerts channel — high importance, sound + vibration
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _alertChannelId,
        _alertChannelName,
        description: _alertChannelDesc,
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );

    // Door-open channel — default importance (informational)
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _accessChannelId,
        _accessChannelName,
        description: _accessChannelDesc,
        importance: Importance.defaultImportance,
        playSound: true,
        enableVibration: false,
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // LISTENERS
  // ═══════════════════════════════════════════════════

  void startListening() {
    _startAlertListener();
    _startAccessListener();
  }

  /// Listens to `alertas` — fires for unread security events from the ESP32.
  void _startAlertListener() {
    _alertSubscription?.cancel();
    _alertSubscription = _firestore
        .collection(AppConstants.alertsCollection)
        .where('leida', isEqualTo: false)
        .orderBy('fecha_generacion', descending: true)
        .snapshots()
        .listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          if (data != null) {
            final body =
                data['descripcion'] as String? ?? 'Se detectó una irregularidad.';
            _showNotification(
              id: change.doc.id.hashCode,
              channelId: _alertChannelId,
              channelName: _alertChannelName,
              channelDesc: _alertChannelDesc,
              importance: Importance.high,
              priority: Priority.high,
              title: data['tipo'] as String? ?? '⚠️ Alerta de Seguridad',
              body: body,
            );
          }
        }
      }
    }, onError: (e) {
      debugPrint('[Notification] Alert listener error: $e');
    });
  }

  /// Listens to `historial_accesos` — fires whenever the ESP32 confirms a
  /// door-open event (BLE, NFC, or remote WiFi).
  void _startAccessListener() {
    _accessSubscription?.cancel();

    // Anchor to "now" so we only notify about events that happen after app launch,
    // not the entire history already in Firestore.
    final startTime = DateTime.now();

    _accessSubscription = _firestore
        .collection(AppConstants.historyCollection)
        .orderBy('fecha_hora', descending: true)
        .limit(1)
        .snapshots()
        .listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type != DocumentChangeType.added) continue;

        final data = change.doc.data();
        if (data == null) continue;

        // Ignore documents that were already in Firestore before the app started
        final ts = data['fecha_hora'] ?? data['fecha'];
        if (ts != null) {
          final docTime = ts.toDate();
          if (docTime.isBefore(startTime)) continue;
        }

        final usuario = data['usuario'] as String? ?? 'Usuario';
        final metodo  = data['metodo']  as String? ?? 'desconocido';

        _showNotification(
          id: change.doc.id.hashCode,
          channelId: _accessChannelId,
          channelName: _accessChannelName,
          channelDesc: _accessChannelDesc,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          title: '🔓 Puerta Abierta',
          body: '$usuario abrió la puerta vía $metodo',
        );
      }
    }, onError: (e) {
      debugPrint('[Notification] Access listener error: $e');
    });
  }

  // ═══════════════════════════════════════════════════
  // SHOW NOTIFICATION
  // ═══════════════════════════════════════════════════

  Future<void> _showNotification({
    required int id,
    required String channelId,
    required String channelName,
    required String channelDesc,
    required Importance importance,
    required Priority priority,
    required String title,
    required String body,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDesc,
      importance: importance,
      priority: priority,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      styleInformation: BigTextStyleInformation(body),
    );

    await _notificationsPlugin.show(
      id,
      title,
      body,
      NotificationDetails(android: androidDetails),
    );
    debugPrint('[Notification] Shown: $title — $body');
  }

  // ═══════════════════════════════════════════════════
  // CLEANUP
  // ═══════════════════════════════════════════════════

  void dispose() {
    _alertSubscription?.cancel();
    _accessSubscription?.cancel();
    _alertSubscription = null;
    _accessSubscription = null;
  }
}
