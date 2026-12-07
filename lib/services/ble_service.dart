import 'dart:io' show Platform;
import 'package:flutter/services.dart';
import 'package:flutter_ble_peripheral/flutter_ble_peripheral.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/constants.dart';

/// Identificadores de llave codificados en Manufacturer Data.
///
/// Formato del campo (3 bytes):
///   [0xAP, 0xTR] = company ID  (0x4150, 0x5452 = "APTR" — Apertronic)
///   [0x01]       = LLAVE_JARED
///   [0x02]       = LLAVE_INVITADO
///
/// El ESP32 lee estos bytes al escanear y los compara para identificar la llave.
/// Esto funciona de forma 100% confiable en Android (y en iOS), sin depender
/// del nombre del adaptador Bluetooth — que en Android no se puede cambiar
/// por paquete como en iOS.
class BleService {
  final FlutterBlePeripheral _blePeripheral = FlutterBlePeripheral();
  static const MethodChannel _btChannel =
      MethodChannel('com.apertronic.app/bluetooth');

  // Company ID (2 bytes, little-endian): 0x4150 = 'AP'
  static const int _companyIdLow = 0x50;
  static const int _companyIdHigh = 0x41;

  // Key IDs
  static const int _keyJared = 0x01;
  static const int _keyInvitado = 0x02;

  /// Devuelve el byte identificador según el [bleName].
  int _keyByte(String bleName) =>
      bleName == AppConstants.bleNameJared ? _keyJared : _keyInvitado;

  /// Inicia el advertising BLE.
  ///
  /// Usa manufacturer data para identificar la llave (confiable en Android).
  /// En paralelo intenta renombrar el adaptador para que nRF Connect también
  /// muestre el nombre correcto, pero no falla si el rename no funciona.
  Future<void> startAdvertising(String bleName) async {
    // ── 1. Permisos ──
    if (Platform.isAndroid) {
      final statuses = await [
        Permission.bluetoothAdvertise,
        Permission.bluetoothConnect,
        Permission.bluetoothScan,
        Permission.locationWhenInUse,
      ].request();

      final denied = statuses.entries
          .where((e) => !e.value.isGranted)
          .map((e) => e.key.toString())
          .toList();

      if (denied.isNotEmpty) {
        throw Exception(
          'Se requieren los siguientes permisos para el modo manos libres: '
          '${denied.join(", ")}. '
          'Ve a Ajustes → Apertronic → Permisos para habilitarlos.',
        );
      }

      // ── 2. Intentar rename del adaptador (best-effort) ──
      // En Android el nombre del adaptador en el advertisement depende del
      // hardware/versión del SO. Lo intentamos pero no bloqueamos si falla.
      try {
        await _btChannel.invokeMethod<bool>(
          'setBluetoothName',
          {'name': bleName},
        );
        await Future.delayed(const Duration(milliseconds: 800));
      } catch (_) {
        // No es crítico — la identificación real va en manufacturer data.
      }
    }

    // ── 3. Manufacturer data con el ID de la llave ──
    // Android pone automáticamente [companyIdLow, companyIdHigh] antes de estos bytes.
    // Paquete final en el aire: [0x50, 0x41, keyByte]
    //   0x50 0x41 = company ID "AP" (Apertronic)
    //   0x01      = LLAVE_JARED
    //   0x02      = LLAVE_INVITADO
    final advertiseData = AdvertiseData(
      includeDeviceName: false, // No necesitamos el nombre; ESP32 lee manufacturer data
      serviceUuid: AppConstants.bleServiceUuid,
      manufacturerId: (_companyIdHigh << 8) | _companyIdLow, // 0x4150 → aire: [0x50, 0x41]
      manufacturerData: Uint8List.fromList([_keyByte(bleName)]), // 0x01=JARED, 0x02=INVITADO
    );

    // ── 4. Advertise settings ──
    final advertiseSettings = AdvertiseSettings(
      connectable: true,
      timeout: 0,
      advertiseMode: AdvertiseMode.advertiseModeLowLatency,
      txPowerLevel: AdvertiseTxPower.advertiseTxPowerHigh,
    );

    // ── 5. Iniciar ──
    try {
      await _blePeripheral.start(
        advertiseData: advertiseData,
        advertiseSettings: advertiseSettings,
      );
    } catch (e) {
      if (Platform.isAndroid) {
        try {
          await _btChannel.invokeMethod('restoreBluetoothName');
        } catch (_) {}
      }
      throw Exception(
        'No se pudo iniciar la transmisión BLE. '
        'Asegúrate de que el Bluetooth está encendido y tu dispositivo '
        'soporta BLE Peripheral: $e',
      );
    }
  }

  /// Detiene el advertising y restaura el nombre del adaptador.
  Future<void> stopAdvertising() async {
    try {
      final isAdv = await _blePeripheral.isAdvertising;
      if (isAdv) await _blePeripheral.stop();
    } catch (e) {
      throw Exception('Error al detener la transmisión BLE: $e');
    } finally {
      if (Platform.isAndroid) {
        try {
          await _btChannel.invokeMethod('restoreBluetoothName');
        } catch (_) {}
      }
    }
  }

  /// Si el advertising está activo.
  Future<bool> get isCurrentlyAdvertising async {
    try {
      return await _blePeripheral.isAdvertising;
    } catch (_) {
      return false;
    }
  }
}
