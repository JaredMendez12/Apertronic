import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

/// Servicio Singleton de notificaciones locales para alertas de seguridad.
///
/// Escucha en tiempo real la colección `alertas` de Firestore y dispara
/// notificaciones locales Heads-Up (flotantes) cuando se inserta un nuevo
/// documento con `leida == false`.
///
/// No utiliza Firebase Cloud Messaging; todo se resuelve mediante la
/// escucha directa del Stream de Firestore + flutter_local_notifications.
///
/// Uso:
/// ```dart
/// // En main.dart (después de Firebase.initializeApp):
/// await NotificacionesService().inicializar();
/// NotificacionesService().iniciarEscuchaDeAlertas();
/// ```
class NotificacionesService {
  // ═══════════════════════════════════════════════════════
  // SINGLETON
  // ═══════════════════════════════════════════════════════

  /// Instancia única del servicio.
  static final NotificacionesService _instancia =
      NotificacionesService._internal();

  /// Factory constructor que siempre retorna la misma instancia.
  factory NotificacionesService() => _instancia;

  /// Constructor privado — solo se ejecuta una vez.
  NotificacionesService._internal();

  // ═══════════════════════════════════════════════════════
  // PROPIEDADES PRIVADAS
  // ═══════════════════════════════════════════════════════

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Suscripción activa al Stream de la colección `alertas`.
  StreamSubscription<QuerySnapshot>? _alertasSub;

  /// Nombre de la colección en Firestore.
  static const String _coleccion = 'alertas';

  // ─── Canal de Android ──────────────────────────────────────────────────────
  static const String _canalId = 'apertronic_alertas_seguridad';
  static const String _canalNombre = 'Alertas de Seguridad';
  static const String _canalDescripcion =
      'Notificaciones críticas de anomalías e intrusiones detectadas por Apertronic';

  // ═══════════════════════════════════════════════════════
  // 1. INICIALIZACIÓN DEL PLUGIN LOCAL
  // ═══════════════════════════════════════════════════════

  /// Configura el plugin de notificaciones locales para Android e iOS.
  ///
  /// Crea un canal de notificaciones con [Importance.max] y [Priority.high]
  /// para que las alertas aparezcan como Heads-Up (flotantes) e interrumpan
  /// al usuario, dado que son alertas de seguridad críticas.
  ///
  /// Debe llamarse una sola vez, idealmente en el `main()` después de
  /// `Firebase.initializeApp()`.
  Future<void> inicializar() async {
    // ── Configuración Android ──
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // ── Configuración iOS / macOS ──
    const darwinSettings = DarwinInitializationSettings(
      requestSoundPermission: true,
      requestBadgePermission: true,
      requestAlertPermission: true,
    );

    // ── Configuración combinada ──
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    // Inicializa el plugin con callback para cuando el usuario toca la notificación
    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint(
            '[NotificacionesService] Notificación tocada: ${response.payload}');
      },
    );

    // ── Crear el canal de Android con importancia máxima ──
    // Esto garantiza que las notificaciones aparezcan como Heads-Up
    // (flotantes en la parte superior de la pantalla) con sonido y vibración.
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _canalId,
        _canalNombre,
        description: _canalDescripcion,
        importance: Importance.max, // Heads-Up obligatorio
        playSound: true,
        enableVibration: true,
        showBadge: true,
      ),
    );

    debugPrint('[NotificacionesService] Plugin inicializado correctamente.');
  }

  // ═══════════════════════════════════════════════════════
  // 2. ESCUCHA ACTIVA DE FIRESTORE (STREAM)
  // ═══════════════════════════════════════════════════════

  /// Inicia la escucha en tiempo real de la colección `alertas`.
  ///
  /// El listener evalúa únicamente los documentos con tipo de cambio
  /// [DocumentChangeType.added] (nuevos documentos insertados) Y donde
  /// el campo `leida` sea `false`.
  ///
  /// Esto evita disparar notificaciones cuando:
  /// - Un documento existente se actualiza (ej. se marca como leído).
  /// - Un documento se elimina de la colección.
  /// - Un documento ya leído se modifica por cualquier razón.
  void iniciarEscuchaDeAlertas() {
    // Cancelar suscripción previa si existe (idempotente)
    _alertasSub?.cancel();

    _alertasSub = _firestore
        .collection(_coleccion)
        .orderBy('fecha_generacion', descending: true)
        .snapshots()
        .listen(
      (QuerySnapshot snapshot) {
        // Iteramos solo sobre los cambios del snapshot, no sobre todos los docs
        for (final cambio in snapshot.docChanges) {
          // ── Filtro 1: Solo documentos NUEVOS (recién insertados) ──
          // Ignoramos modificaciones (updated) y eliminaciones (removed)
          if (cambio.type != DocumentChangeType.added) continue;

          // ── Filtro 2: Solo alertas NO leídas ──
          final data = cambio.doc.data() as Map<String, dynamic>?;
          if (data == null) continue;

          final bool leida = data['leida'] as bool? ?? false;
          if (leida) continue;

          // ── Extraer campos del documento ──
          final String tipo =
              data['tipo'] as String? ?? 'Alerta de Seguridad';
          final String descripcion =
              data['descripcion'] as String? ?? 'Se detectó una anomalía en el sistema.';

          // ── Disparar la notificación local ──
          _mostrarNotificacion(
            id: cambio.doc.id.hashCode,
            titulo: tipo,
            cuerpo: descripcion,
          );

          debugPrint(
              '[NotificacionesService] Nueva alerta detectada: $tipo — $descripcion');
        }
      },
      onError: (error) {
        debugPrint(
            '[NotificacionesService] Error en listener de alertas: $error');
      },
    );

    debugPrint(
        '[NotificacionesService] Escucha de alertas iniciada en colección "$_coleccion".');
  }

  // ═══════════════════════════════════════════════════════
  // 3. DISPARO DE LA NOTIFICACIÓN LOCAL
  // ═══════════════════════════════════════════════════════

  /// Muestra una notificación local en el dispositivo.
  ///
  /// Configurada con [Importance.max] y [Priority.high] para garantizar
  /// que aparezca como Heads-Up (flotante) e interrumpa al usuario.
  Future<void> _mostrarNotificacion({
    required int id,
    required String titulo,
    required String cuerpo,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      _canalId,
      _canalNombre,
      channelDescription: _canalDescripcion,
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      enableVibration: true,
      // BigTextStyle para que la descripción completa sea visible
      // aunque el texto sea largo
      styleInformation: BigTextStyleInformation(''),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    await _plugin.show(
      id,
      titulo,
      cuerpo,
      const NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // LIMPIEZA
  // ═══════════════════════════════════════════════════════

  /// Cancela la suscripción al Stream de Firestore.
  /// Llamar al cerrar sesión o al destruir el ciclo de vida de la app.
  void detenerEscucha() {
    _alertasSub?.cancel();
    _alertasSub = null;
    debugPrint('[NotificacionesService] Escucha de alertas detenida.');
  }
}
