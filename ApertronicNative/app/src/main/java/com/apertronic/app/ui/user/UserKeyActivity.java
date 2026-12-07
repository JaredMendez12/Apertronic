package com.apertronic.app.ui.user;

import android.Manifest;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Bundle;
import android.widget.Button;
import android.widget.TextView;
import android.widget.Toast;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;
import com.apertronic.app.R;
import com.apertronic.app.services.BleBeaconService;
import com.google.firebase.auth.FirebaseAuth;
import com.google.firebase.auth.FirebaseUser;

public class UserKeyActivity extends AppCompatActivity {
    private static final int BLE_PERMISSION_CODE = 100;
    private Button btnUnlock;
    private TextView tvStatusIndicator;
    private String currentUserUid = "UID_TEST";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_user_key);

        btnUnlock = findViewById(R.id.btn_unlock);
        tvStatusIndicator = findViewById(R.id.tv_status_indicator);
        
        FirebaseUser user = FirebaseAuth.getInstance().getCurrentUser();
        if (user != null) {
            currentUserUid = user.getUid();
        }

        btnUnlock.setOnClickListener(v -> checkPermissionsAndStartBle());
    }

    private void checkPermissionsAndStartBle() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.BLUETOOTH_ADVERTISE) != PackageManager.PERMISSION_GRANTED) {
                ActivityCompat.requestPermissions(this,
                        new String[]{Manifest.permission.BLUETOOTH_ADVERTISE, Manifest.permission.BLUETOOTH_CONNECT},
                        BLE_PERMISSION_CODE);
                return;
            }
        } else {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED) {
                ActivityCompat.requestPermissions(this,
                        new String[]{Manifest.permission.ACCESS_FINE_LOCATION},
                        BLE_PERMISSION_CODE);
                return;
            }
        }
        startBleTransmission();
    }

    private void startBleTransmission() {
        tvStatusIndicator.setText("Transmitiendo Llave...");
        Intent serviceIntent = new Intent(this, BleBeaconService.class);
        serviceIntent.putExtra("USER_UID", currentUserUid);
        startService(serviceIntent);
        Toast.makeText(this, "Llave BLE activada por 15s", Toast.LENGTH_SHORT).show();
    }
}
