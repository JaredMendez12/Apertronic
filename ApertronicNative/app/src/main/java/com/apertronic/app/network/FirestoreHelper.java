package com.apertronic.app.network;

import com.google.firebase.firestore.FirebaseFirestore;
import com.google.firebase.firestore.Transaction;
import com.google.firebase.firestore.DocumentReference;
import com.google.firebase.firestore.QuerySnapshot;
import com.google.firebase.firestore.EventListener;
import com.google.firebase.firestore.Query;
import com.google.android.gms.tasks.Task;
import com.apertronic.app.data.models.User;

public class FirestoreHelper {
    private final FirebaseFirestore db = FirebaseFirestore.getInstance();
    private static final String COL_USERS = "usuarios_autorizados";
    private static final String COL_HISTORY = "historial_accesos";
    private static final String COL_ALERTS = "alertas";
    private static final int MAX_USERS = 3;

    public Task<Void> registerUserWithTransaction(User newUser) {
        return db.runTransaction(transaction -> {
            // Transaction logic to check limit
            QuerySnapshot usersSnapshot = db.collection(COL_USERS).get().getResult();
            if (usersSnapshot != null && usersSnapshot.size() >= MAX_USERS) {
                throw new Exception("Transacción fallida: Límite estricto de 3 cupos alcanzado.");
            }
            DocumentReference newUserRef = db.collection(COL_USERS).document(newUser.getUid());
            transaction.set(newUserRef, newUser);
            return null;
        });
    }

    public void listenToAlerts(EventListener<QuerySnapshot> listener) {
        db.collection(COL_ALERTS)
          .whereEqualTo("status", "ACTIVE")
          .addSnapshotListener(listener);
    }

    public void listenToHistory(EventListener<QuerySnapshot> listener) {
        db.collection(COL_HISTORY)
          .orderBy("timestamp", Query.Direction.DESCENDING)
          .addSnapshotListener(listener);
    }
}
