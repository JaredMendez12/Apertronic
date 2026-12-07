# Apertronic — control de acceso inteligente para puertas (IoT)

App móvil en Flutter para una cerradura inteligente con ESP32. El celular funciona como llave por **Bluetooth LE**, la puerta también se abre con **tarjeta NFC** o **de forma remota desde la app**, y cada acceso queda registrado en **Firebase** para analizarlo.

Proyecto personal de Jared Méndez Valencia ([@JaredMendez12](https://github.com/JaredMendez12)).

## Funciones

- **Llave Bluetooth:** el celular anuncia un identificador en el campo *Manufacturer Data* de BLE; el ESP32 lo lee al escanear y abre la puerta si corresponde a una llave autorizada.
- **Varios métodos de acceso:** llave BLE, tarjeta NFC (con alta de tarjetas pendientes de aprobar) y apertura remota desde la app.
- **Usuarios autorizados:** inicio de sesión con Firebase Auth, rol de administrador y un máximo configurable de usuarios.
- **Historial en tiempo real:** cada acceso se guarda en Cloud Firestore con usuario, método y hora.
- **Analítica:** mapa de calor de actividad por día y hora, distribución por método de acceso, comparativas y análisis por usuario.
- **Detección de anomalías:** marca accesos fuera de lo normal para cada usuario con el criterio media ± 2σ y genera alertas.
- **Notificaciones** locales para alertas y eventos de la puerta.

## Tecnologías

| Área | Herramientas |
| --- | --- |
| App | Flutter, Dart, Provider |
| Backend | Firebase Auth, Cloud Firestore |
| Hardware | ESP32 (lector BLE y NFC) |
| Bluetooth | `flutter_ble_peripheral`, canal nativo en Kotlin |
| Gráficas | `fl_chart` |

La carpeta `ApertronicNative/` contiene una primera versión de la app hecha en Java nativo para Android.

## Ejecutar en local

1. Crea un proyecto en [Firebase](https://console.firebase.google.com/) con Authentication y Firestore.
2. Descarga `google-services.json` y colócalo en `android/app/`.
3. Copia `lib/core/firebase_config.example.dart` como `lib/core/firebase_config.dart` y llena los valores de tu proyecto.
4. Ejecuta:

```bash
flutter pub get
flutter run
```

La llave Bluetooth requiere un celular Android físico con soporte para *BLE advertising*.

## Nota de seguridad

Es un prototipo académico. La llave BLE envía un identificador fijo sin cifrar, así que otro dispositivo podría imitarla. Para una puerta real habría que usar un esquema de desafío-respuesta con claves por usuario y reglas de Firestore restringidas por rol.
