import 'package:cloud_firestore/cloud_firestore.dart';

/// Modelo de datos para un documento de la colección `alertas` en Firestore.
///
/// Estructura esperada del documento:
/// ```json
/// {
///   "tipo":             "Intrusión / Anomalía",
///   "descripcion":      "Acceso atípico de Invitado usando NFC",
///   "score":            -0.031244,
///   "leida":            false,
///   "fecha_incidente":  "2026-05-24 10:27:10-06:00",
///   "fecha_generacion": <Timestamp de servidor>
/// }
/// ```
class Alerta {
  /// ID único del documento en Firestore (doc.id).
  final String id;

  /// Categoría o tipo de alerta (ej. "Intrusión / Anomalía").
  final String tipo;

  /// Texto descriptivo del evento detectado.
  final String descripcion;

  /// Puntuación de anomalía calculada por el sistema.
  /// Valores negativos indican mayor desviación del comportamiento normal.
  final double score;

  /// Indica si el usuario ya revisó esta alerta.
  final bool leida;

  /// Fecha y hora en que ocurrió el incidente (String ISO desde Firestore).
  final String fechaIncidente;

  /// Marca temporal del servidor cuando se generó la alerta.
  final Timestamp fechaGeneracion;

  Alerta({
    required this.id,
    required this.tipo,
    required this.descripcion,
    required this.score,
    required this.leida,
    required this.fechaIncidente,
    required this.fechaGeneracion,
  });

  /// Factory constructor que castea de forma segura un [DocumentSnapshot]
  /// de Firestore a un objeto [Alerta].
  ///
  /// Maneja valores nulos asignando defaults para evitar excepciones en
  /// documentos con campos faltantes o incompletos.
  factory Alerta.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    return Alerta(
      id: doc.id,
      tipo: data['tipo'] as String? ?? 'Sin tipo',
      descripcion: data['descripcion'] as String? ?? '',
      score: (data['score'] as num?)?.toDouble() ?? 0.0,
      leida: data['leida'] as bool? ?? false,
      fechaIncidente: data['fecha_incidente'] as String? ?? '',
      fechaGeneracion: data['fecha_generacion'] is Timestamp
          ? data['fecha_generacion'] as Timestamp
          : Timestamp.now(),
    );
  }
}
