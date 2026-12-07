import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Sends the open command to Firestore.
  /// Uses set() with merge to avoid errors if the document doesn't exist yet.
  Future<void> sendOpenCommand(String user) async {
    try {
      await _firestore
          .collection('control_puerta')
          .doc('estado_actual')
          .set(
        {
          'abrir_ahora': true,
          'solicitado_por': user,
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      throw Exception(
        'No se pudo enviar el comando de apertura. '
        'Verifica tu conexión a internet: $e',
      );
    }
  }

  /// Returns a real-time stream of the access log collection,
  /// ordered by most recent first, limited to 50 entries.
  Stream<QuerySnapshot> getAccessLogStream() {
    return _firestore
        .collection('historial_accesos')
        .orderBy('fecha_hora', descending: true)
        .limit(50)
        .snapshots();
  }
}
