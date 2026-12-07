import 'package:cloud_firestore/cloud_firestore.dart';

/// Unified model for a single access entry from `historial_accesos`.
/// Handles all date string formats written by the ESP32 or the app.
class AccessEntry {
  final String id;
  final DateTime fechaHora;
  final String metodo;
  final String usuario;

  AccessEntry({
    required this.id,
    required this.fechaHora,
    required this.metodo,
    required this.usuario,
  });

  // ─── Canonical method names ────────────────────────────────────────────────
  static const String methodNFC = 'Tarjeta NFC';
  static const String methodBLE = 'Manos Libres (BLE)';
  static const String methodWifi = 'App Remota (Wi-Fi)';

  String get methodKey {
    final m = metodo.toLowerCase();
    if (m.contains('nfc')) return methodNFC;
    if (m.contains('ble') || m.contains('bluetooth') || m.contains('manos')) return methodBLE;
    if (m.contains('wifi') || m.contains('wi-fi') || m.contains('app') || m.contains('remota') || m.contains('manual')) return methodWifi;
    return metodo;
  }

  // ─── Factory ───────────────────────────────────────────────────────────────
  factory AccessEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawDate = data['fecha_hora'] ?? data['fecha'];
    return AccessEntry(
      id: doc.id,
      fechaHora: _parseDateTime(rawDate),
      metodo: data['metodo'] as String? ?? 'Desconocido',
      usuario: data['usuario'] as String? ?? 'Anónimo',
    );
  }

  // ─── Date Parser ──────────────────────────────────────────────────────────
  static DateTime _parseDateTime(dynamic raw) {
    if (raw == null) return DateTime.now();

    // Firestore Timestamp
    if (raw is Timestamp) return raw.toDate();

    // int (millis)
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);

    if (raw is! String) return DateTime.now();
    final s = raw.trim();

    // Try ISO-8601 first
    final iso = DateTime.tryParse(s);
    if (iso != null) return iso;

    // Spanish format: "4 de junio de 2026 a las 1:47:37 p.m. UTC-6"
    return _parseSpanishDate(s) ?? DateTime.now();
  }

  static final Map<String, int> _months = {
    'enero': 1, 'febrero': 2, 'marzo': 3, 'abril': 4,
    'mayo': 5, 'junio': 6, 'julio': 7, 'agosto': 8,
    'septiembre': 9, 'octubre': 10, 'noviembre': 11, 'diciembre': 12,
  };

  static DateTime? _parseSpanishDate(String s) {
    try {
      // Normalize: lowercase, remove extra spaces
      final normalized = s.toLowerCase().trim();

      // Extract day number
      final dayMatch = RegExp(r'^(\d+)').firstMatch(normalized);
      if (dayMatch == null) return null;
      final day = int.parse(dayMatch.group(1)!);

      // Extract month name
      int? month;
      for (final entry in _months.entries) {
        if (normalized.contains(entry.key)) {
          month = entry.value;
          break;
        }
      }
      if (month == null) return null;

      // Extract year
      final yearMatch = RegExp(r'(\d{4})').firstMatch(normalized);
      if (yearMatch == null) return null;
      final year = int.parse(yearMatch.group(1)!);

      // Extract time: look for pattern like "1:47:37 p.m." or "13:47:37"
      // Remove "a las" and UTC offset
      var timeStr = normalized
          .replaceAll(RegExp(r'utc[+-]\d+', caseSensitive: false), '')
          .trim();

      // Find time with optional am/pm
      final timeMatch = RegExp(
        r'(\d{1,2}):(\d{2})(?::(\d{2}))?\s*(a\.?m\.?|p\.?m\.?)?',
      ).firstMatch(timeStr);

      int hour = 0, minute = 0, second = 0;
      if (timeMatch != null) {
        hour = int.parse(timeMatch.group(1)!);
        minute = int.parse(timeMatch.group(2)!);
        second = int.tryParse(timeMatch.group(3) ?? '') ?? 0;
        final ampm = (timeMatch.group(4) ?? '').replaceAll('.', '').trim();
        if (ampm == 'pm' && hour < 12) hour += 12;
        if (ampm == 'am' && hour == 12) hour = 0;
      }

      return DateTime(year, month, day, hour, minute, second);
    } catch (_) {
      return null;
    }
  }
}
