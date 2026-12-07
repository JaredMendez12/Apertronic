import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/alerta_model.dart';

// ─── Design tokens (coherente con el resto de la app) ────────────────────────
const _kBg    = Color(0xFF0A0E21);
const _kCard  = Color(0xFF141929);
const _kCard2 = Color(0xFF1C2138);
const _kCyan  = Color(0xFF00E5FF);
const _kTeal  = Color(0xFF00BFA5);

/// Pantalla completa de Alertas de Seguridad.
///
/// Lee en tiempo real la colección `alertas` de Firestore mediante un
/// [StreamBuilder], ordena por `fecha_generacion` descendente y permite
/// marcar alertas como leídas al hacer tap.
class PantallaAlertas extends StatelessWidget {
  const PantallaAlertas({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            const SizedBox(height: 8),
            Expanded(child: _buildAlertaStream()),
          ],
        ),
      ),
    );
  }

  // ─── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Row(
        children: [
          // Botón de retroceso
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: _kCard2,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white.withValues(alpha: 0.6), size: 18),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: Colors.orangeAccent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.notifications_active_rounded,
                color: Colors.orangeAccent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Alertas de Seguridad',
                    style: GoogleFonts.inter(
                        fontSize: 20, fontWeight: FontWeight.w800,
                        color: Colors.white)),
                Text('Notificaciones del sistema',
                    style: GoogleFonts.inter(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.4))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── StreamBuilder principal ───────────────────────────────────────────────
  /// Escucha la colección `alertas` en tiempo real.
  /// Cada vez que un documento se crea, modifica o elimina en Firestore,
  /// el StreamBuilder reconstruye automáticamente la lista de alertas.
  Widget _buildAlertaStream() {
    return StreamBuilder<QuerySnapshot>(
      // Stream en tiempo real: ordena por fecha_generacion descendente
      // para que las alertas más recientes aparezcan primero.
      stream: FirebaseFirestore.instance
          .collection('alertas')
          .orderBy('fecha_generacion', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        // ── Estado: Cargando ──
        // Mientras el Stream se conecta por primera vez, muestra un indicador.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: _kCyan, strokeWidth: 2.5),
          );
        }

        // ── Estado: Error ──
        if (snapshot.hasError) {
          return _buildEmptyState(
            Icons.error_outline_rounded,
            'Error de conexión',
            'No se pudieron cargar las alertas: ${snapshot.error}',
            Colors.redAccent,
          );
        }

        // ── Estado: Sin datos ──
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return _buildEmptyState(
            Icons.verified_user_rounded,
            'Todo en orden',
            'No se han detectado alertas de seguridad.\nEl sistema está funcionando correctamente.',
            _kTeal,
          );
        }

        // ── Estado: Con datos ──
        // Casteamos cada documento a nuestro modelo [Alerta] de forma segura.
        final alertas = docs.map((d) => Alerta.fromFirestore(d)).toList();

        // Conteo de no leídas para el indicador superior
        final noLeidas = alertas.where((a) => !a.leida).length;

        return Column(
          children: [
            // Badge resumen
            if (noLeidas > 0) _buildResumenBadge(noLeidas),
            // Lista de alertas
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                itemCount: alertas.length,
                itemBuilder: (_, i) => _buildAlertaCard(alertas[i]),
              ),
            ),
          ],
        );
      },
    );
  }

  // ─── Badge de resumen ──────────────────────────────────────────────────────
  Widget _buildResumenBadge(int count) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.orangeAccent.withValues(alpha: 0.08),
            Colors.redAccent.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orangeAccent.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              color: Colors.orangeAccent.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text('$count',
                  style: GoogleFonts.inter(
                      fontSize: 12, fontWeight: FontWeight.w800,
                      color: Colors.orangeAccent)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$count alerta${count == 1 ? '' : 's'} sin revisar',
              style: GoogleFonts.inter(
                  fontSize: 12, fontWeight: FontWeight.w600,
                  color: Colors.orangeAccent),
            ),
          ),
          Icon(Icons.arrow_forward_ios_rounded,
              size: 12, color: Colors.orangeAccent.withValues(alpha: 0.5)),
        ],
      ),
    );
  }

  // ─── Card de alerta individual ─────────────────────────────────────────────
  Widget _buildAlertaCard(Alerta alerta) {
    final isRead = alerta.leida;

    // Colores dependientes del estado de lectura
    final bgColor = isRead
        ? _kCard
        : Colors.redAccent.withValues(alpha: 0.04);
    final borderColor = isRead
        ? Colors.white.withValues(alpha: 0.04)
        : Colors.redAccent.withValues(alpha: 0.15);
    final iconColor = isRead
        ? Colors.white.withValues(alpha: 0.25)
        : Colors.orangeAccent;
    final titleWeight = isRead ? FontWeight.w500 : FontWeight.w700;

    // Parseo seguro de fecha_incidente para mostrar en formato legible
    String fechaFormateada = '';
    if (alerta.fechaIncidente.isNotEmpty) {
      try {
        final parsed = DateTime.parse(alerta.fechaIncidente);
        fechaFormateada = DateFormat("dd MMM yyyy · HH:mm", 'es').format(parsed);
      } catch (_) {
        fechaFormateada = alerta.fechaIncidente;
      }
    } else {
      // Fallback a fecha_generacion si no hay fecha_incidente
      fechaFormateada = DateFormat("dd MMM yyyy · HH:mm", 'es')
          .format(alerta.fechaGeneracion.toDate());
    }

    // Formato del score a 3 decimales
    final scoreStr = alerta.score.toStringAsFixed(3);

    // Color del score dependiendo de la gravedad
    final Color scoreColor;
    final absScore = alerta.score.abs();
    if (absScore > 0.5) {
      scoreColor = Colors.redAccent;
    } else if (absScore > 0.1) {
      scoreColor = Colors.orangeAccent;
    } else {
      scoreColor = Colors.white.withValues(alpha: 0.4);
    }

    return GestureDetector(
      // ── Interacción: Al hacer tap, marca como leída en Firestore ──
      onTap: () {
        if (!isRead) {
          // Actualiza el campo `leida` a true en el documento específico
          // usando el doc.id almacenado en el modelo.
          FirebaseFirestore.instance
              .collection('alertas')
              .doc(alerta.id)
              .update({'leida': true});
          HapticFeedback.lightImpact();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Leading: Ícono de advertencia ──
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isRead
                    ? Icons.notifications_none_rounded
                    : Icons.warning_amber_rounded,
                color: iconColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),

            // ── Contenido central ──
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Título (tipo de alerta)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          alerta.tipo,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: titleWeight,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      // ── Trailing: Indicador de estado ──
                      if (!isRead)
                        // Círculo rojo indicador de "no leída"
                        Container(
                          width: 9, height: 9,
                          decoration: const BoxDecoration(
                            color: Colors.redAccent,
                            shape: BoxShape.circle,
                          ),
                        )
                      else
                        // Palomita verde de "ya leída"
                        const Icon(Icons.check_circle_rounded,
                            color: _kTeal, size: 16),
                    ],
                  ),

                  // Descripción
                  if (alerta.descripcion.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      alerta.descripcion,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: isRead ? 0.4 : 0.6),
                        height: 1.4,
                      ),
                    ),
                  ],

                  const SizedBox(height: 8),

                  // Fila inferior: Score + Fecha
                  Row(
                    children: [
                      // Badge de score
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: scoreColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: scoreColor.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.analytics_outlined,
                                size: 10, color: scoreColor),
                            const SizedBox(width: 4),
                            Text(
                              'Score: $scoreStr',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: scoreColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Fecha formateada
                      Expanded(
                        child: Text(
                          fechaFormateada,
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Estado vacío / error ──────────────────────────────────────────────────
  Widget _buildEmptyState(
      IconData icon, String title, String subtitle, Color color) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.07),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color.withValues(alpha: 0.5), size: 40),
            ),
            const SizedBox(height: 18),
            Text(title,
                style: GoogleFonts.inter(
                    fontSize: 16, fontWeight: FontWeight.w700,
                    color: Colors.white)),
            const SizedBox(height: 6),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.35),
                    height: 1.5)),
          ],
        ),
      ),
    );
  }
}
