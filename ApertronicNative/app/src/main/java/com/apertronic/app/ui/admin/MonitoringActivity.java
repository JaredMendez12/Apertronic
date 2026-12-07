package com.apertronic.app.ui.admin;

import android.graphics.Color;
import android.os.Bundle;
import android.widget.TextView;
import androidx.appcompat.app.AppCompatActivity;
import androidx.cardview.widget.CardView;
import com.apertronic.app.R;
import com.apertronic.app.network.FirestoreHelper;

public class MonitoringActivity extends AppCompatActivity {
    private CardView cvAlertPanel;
    private TextView tvAlertMessage;
    private FirestoreHelper firestoreHelper;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_monitoring);

        cvAlertPanel = findViewById(R.id.cv_alert_panel);
        tvAlertMessage = findViewById(R.id.tv_alert_message);
        firestoreHelper = new FirestoreHelper();

        setupAlertsListener();
    }

    private void setupAlertsListener() {
        firestoreHelper.listenToAlerts((snapshot, e) -> {
            if (snapshot != null && !snapshot.isEmpty()) {
                cvAlertPanel.setCardBackgroundColor(Color.parseColor("#D32F2F"));
                tvAlertMessage.setTextColor(Color.WHITE);
                tvAlertMessage.setText("¡ALERTA!: " + snapshot.getDocuments().get(0).getString("mensaje"));
            } else {
                cvAlertPanel.setCardBackgroundColor(Color.parseColor("#E0E0E0"));
                tvAlertMessage.setTextColor(Color.parseColor("#424242"));
                tvAlertMessage.setText("Sistema Seguro: Sin alertas activas.");
            }
        });
    }
}
