import 'package:cloud_firestore/cloud_firestore.dart';

/// Model representing an authorized user in the system.
class AuthorizedUser {
  final String uid;
  final String nombre;
  final String rol;
  final bool estado;
  final Timestamp fechaRegistro;

  AuthorizedUser({
    required this.uid,
    required this.nombre,
    required this.rol,
    required this.estado,
    required this.fechaRegistro,
  });

  factory AuthorizedUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AuthorizedUser(
      uid: data['uid'] ?? doc.id,
      nombre: data['nombre'] ?? 'Sin nombre',
      rol: data['rol'] ?? 'usuario',
      estado: data['estado'] ?? false,
      fechaRegistro: data['fecha_registro'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'nombre': nombre,
      'rol': rol,
      'estado': estado,
      'fecha_registro': fechaRegistro,
    };
  }

  bool get isAdmin => rol == 'admin';
  bool get isActive => estado;

  AuthorizedUser copyWith({
    String? uid,
    String? nombre,
    String? rol,
    bool? estado,
    Timestamp? fechaRegistro,
  }) {
    return AuthorizedUser(
      uid: uid ?? this.uid,
      nombre: nombre ?? this.nombre,
      rol: rol ?? this.rol,
      estado: estado ?? this.estado,
      fechaRegistro: fechaRegistro ?? this.fechaRegistro,
    );
  }
}
