import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../models/analytics_result.dart';
import 'dashboard_cards.dart';

/// Section E — Anomaly Detection feed/timeline.
class AnomalyDetection extends StatelessWidget {
  final AnalyticsResult result;
  const AnomalyDetection({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionTitle('Detección de Anomalías'),
          const SizedBox(height: 4),
          Text(
            'Basado en media ± 2σ por usuario',
            style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withValues(alpha: 0.4)),
          ),
          const SizedBox(height: 12),
          if (result.anomalias.isEmpty)
            _emptyState()
          else
            ...result.anomalias.take(20).map((a) => _anomalyCard(a)),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kCard, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kGreen.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: kGreen.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.verified_user_rounded, color: kGreen, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sin anomalías detectadas',
                    style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                const SizedBox(height: 4),
                Text('Todos los accesos están dentro del patrón habitual.',
                    style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withValues(alpha: 0.5))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _anomalyCard(Anomaly anomaly) {
    final isDanger = anomaly.level == AnomalyLevel.danger;
    final color = isDanger ? Colors.redAccent : kOrange;
    final icon = isDanger ? Icons.warning_rounded : Icons.info_outline_rounded;
    final df = DateFormat('dd MMM yyyy, HH:mm', 'es');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  anomaly.descripcion,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 11, color: Colors.white.withValues(alpha: 0.35)),
                    const SizedBox(width: 4),
                    Text(
                      df.format(anomaly.fechaHora),
                      style: GoogleFonts.inter(fontSize: 10, color: Colors.white.withValues(alpha: 0.4)),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isDanger ? 'SOSPECHOSO' : 'INUSUAL',
                        style: GoogleFonts.inter(fontSize: 8, fontWeight: FontWeight.w800, color: color, letterSpacing: 0.5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
