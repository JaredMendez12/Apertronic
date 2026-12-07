package com.example.apertronic_app

import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.content.Context
import android.content.SharedPreferences
import android.os.Bundle
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.apertronic.app/bluetooth"
    private lateinit var prefs: SharedPreferences

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        prefs = getSharedPreferences("apertronic_prefs", Context.MODE_PRIVATE)
        // Restaurar en el arranque por si la app se cerró inesperadamente
        restoreBluetoothNameOnStartup()
    }

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            val bluetoothManager = getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
            val bluetoothAdapter = bluetoothManager?.adapter
            if (bluetoothAdapter == null) {
                result.error("NO_BLUETOOTH", "El dispositivo no soporta Bluetooth", null)
                return@setMethodCallHandler
            }

            when (call.method) {
                "setBluetoothName" -> {
                    val newName = call.argument<String>("name")
                    if (newName != null) {
                        try {
                            val savedName = prefs.getString("original_bt_name", null)
                            if (savedName == null) {
                                val currentName = bluetoothAdapter.name
                                prefs.edit().putString("original_bt_name", currentName).apply()
                            }
                            val success = bluetoothAdapter.setName(newName)
                            result.success(success)
                        } catch (e: SecurityException) {
                            result.error("PERMISSION_DENIED", "Faltan permisos para cambiar el nombre de Bluetooth: ${e.message}", null)
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "El nombre no puede ser nulo", null)
                    }
                }
                "restoreBluetoothName" -> {
                    try {
                        val savedName = prefs.getString("original_bt_name", null)
                        if (savedName != null) {
                            val success = bluetoothAdapter.setName(savedName)
                            prefs.edit().remove("original_bt_name").apply()
                            result.success(success)
                        } else {
                            result.success(true)
                        }
                    } catch (e: SecurityException) {
                        result.error("PERMISSION_DENIED", "Faltan permisos para restaurar el nombre de Bluetooth: ${e.message}", null)
                    }
                }
                "getBluetoothName" -> {
                    result.success(bluetoothAdapter.name)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun restoreBluetoothNameOnStartup() {
        val bluetoothManager = getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        val bluetoothAdapter = bluetoothManager?.adapter ?: return
        try {
            val savedName = prefs.getString("original_bt_name", null)
            if (savedName != null) {
                bluetoothAdapter.setName(savedName)
                prefs.edit().remove("original_bt_name").apply()
            }
        } catch (e: SecurityException) {
            // Ignorar errores de permisos en arranque
        }
    }

    override fun onDestroy() {
        // Asegurar que restauramos el nombre al destruir la app
        val bluetoothAdapter = (getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter
        if (bluetoothAdapter != null) {
            try {
                val savedName = prefs.getString("original_bt_name", null)
                if (savedName != null) {
                    bluetoothAdapter.setName(savedName)
                    prefs.edit().remove("original_bt_name").apply()
                }
            } catch (e: SecurityException) {
                // Ignorar
            }
        }
        super.onDestroy()
    }
}
