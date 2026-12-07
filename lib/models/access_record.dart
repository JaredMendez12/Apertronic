import 'package:cloud_firestore/cloud_firestore.dart';

/// Safely parses a dynamic raw date value (Timestamp, String, int) into a Firestore Timestamp.
Timestamp parseTimestamp(dynamic rawDate) {
  if (rawDate == null) return Timestamp.now();
  if (rawDate is Timestamp) return rawDate;
  if (rawDate is int) {
    return Timestamp.fromMillisecondsSinceEpoch(rawDate);
  }
  if (rawDate is String) {
    // Try standard ISO-8601 parsing first
    final parsed = DateTime.tryParse(rawDate);
    if (parsed != null) return Timestamp.fromDate(parsed);

    // Try custom formats (e.g. "07/06/2026 12:56:47" or "07-06-2026 12:56:47")
    try {
      final parts = rawDate.split(RegExp(r'[/\-\s:]'));
      if (parts.length >= 3) {
        int? day = int.tryParse(parts[0]);
        int? month = int.tryParse(parts[1]);
        int? year = int.tryParse(parts[2]);
        int hour = parts.length > 3 ? (int.tryParse(parts[3]) ?? 0) : 0;
        int minute = parts.length > 4 ? (int.tryParse(parts[4]) ?? 0) : 0;
        int second = parts.length > 5 ? (int.tryParse(parts[5]) ?? 0) : 0;

        if (day != null && month != null && year != null) {
          if (year < 100) year += 2000;
          // Defensive check in case month and day are swapped (e.g., US style)
          if (month > 12 && day <= 12) {
            final temp = month;
            month = day;
            day = temp;
          }
          return Timestamp.fromDate(DateTime(year, month, day, hour, minute, second));
        }
      }
    } catch (_) {}
  }
  return Timestamp.now();
}

/// Model for access history entries.
class AccessRecord {
  final String id;
  final String metodo;
  final String usuario;
  final Timestamp fecha;

  AccessRecord({
    required this.id,
    required this.metodo,
    required this.usuario,
    required this.fecha,
  });

  factory AccessRecord.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawDate = data['fecha_hora'] ?? data['fecha'];

    return AccessRecord(
      id: doc.id,
      metodo: data['metodo'] ?? 'Desconocido',
      usuario: data['usuario'] ?? 'Anónimo',
      fecha: parseTimestamp(rawDate),
    );
  }
}

/// Model for system alerts.
class AlertRecord {
  final String id;
  final String titulo;
  final String descripcion;
  final Timestamp fecha;
  final bool leida;

  AlertRecord({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.fecha,
    required this.leida,
  });

  factory AlertRecord.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    // El campo en Firestore es 'fecha_generacion', no 'fecha'
    final rawDate = data['fecha_generacion'] ?? data['fecha'];

    return AlertRecord(
      id: doc.id,
      // El campo en Firestore es 'tipo', no 'titulo'
      titulo: data['tipo'] ?? data['titulo'] ?? 'Alerta',
      descripcion: data['descripcion'] ?? '',
      fecha: parseTimestamp(rawDate),
      leida: data['leida'] ?? false,
    );
  }
}

