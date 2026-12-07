package com.apertronic.app.ui.admin;

import android.content.Intent;
import android.os.Bundle;
import android.widget.Button;
import android.widget.TextView;
import androidx.appcompat.app.AppCompatActivity;
import com.apertronic.app.R;
import com.google.firebase.firestore.FirebaseFirestore;

public class AdminDashboardActivity extends AppCompatActivity {
    private TextView tvSlotsCounter;
    private Button btnGoMonitoring;
    private FirebaseFirestore db;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_admin_dashboard);
        
        tvSlotsCounter = findViewById(R.id.tv_slots_counter);
        btnGoMonitoring = findViewById(R.id.btn_go_monitoring);
        db = FirebaseFirestore.getInstance();

        btnGoMonitoring.setOnClickListener(v -> {
            startActivity(new Intent(this, MonitoringActivity.class));
        });

        loadUsersCount();
    }

    private void loadUsersCount() {
        db.collection("usuarios_autorizados").addSnapshotListener((value, error) -> {
            if (value != null) {
                int count = value.size();
                tvSlotsCounter.setText("Cupos disponibles: " + count + " de 3");
            }
        });
    }
}
