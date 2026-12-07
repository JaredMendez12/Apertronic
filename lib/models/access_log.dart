import 'package:cloud_firestore/cloud_firestore.dart';
import 'access_record.dart';

/// Model for access history entries from `historial_accesos` collection.
class AccessLog {
  final String id;
  final DateTime fechaHora;
  final String metodo;
  final String usuario;

  AccessLog({
    required this.id,
    required this.fechaHora,
    required this.metodo,
    required this.usuario,
  });

  factory AccessLog.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawDate = data['fecha_hora'] ?? data['fecha'];
    
    return AccessLog(
      id: doc.id,
      fechaHora: parseTimestamp(rawDate).toDate(),
      metodo: data['metodo'] ?? 'Desconocido',
      usuario: data['usuario'] ?? 'Desconocido',
    );
  }
}

