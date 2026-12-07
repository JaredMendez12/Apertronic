import 'package:firebase_core/firebase_core.dart';

/// Firebase configuration for Apertronic IoT project.
/// Copia este archivo como firebase_config.dart y llena los valores de tu proyecto de Firebase.
class FirebaseConfig {
  static const String apiKey = 'TU_API_KEY';
  static const String projectId = 'TU_PROJECT_ID';
  static const String messagingSenderId = 'TU_SENDER_ID';
  static const String appId = 'TU_APP_ID';

  static FirebaseOptions get androidOptions => const FirebaseOptions(
        apiKey: apiKey,
        appId: appId,
        messagingSenderId: messagingSenderId,
        projectId: projectId,
        storageBucket: 'TU_PROJECT_ID.firebasestorage.app',
      );

  static Future<FirebaseApp> initialize() async {
    return await Firebase.initializeApp(
      options: androidOptions,
    );
  }
}
