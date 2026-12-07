import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dashboard_cards.dart';

/// Section E — Heatmap: weekday (rows) x hour (columns), color intensity = count.
class ActivityHeatmap extends StatelessWidget {
  final List<List<int>> heatmap; // [7][24]
  const ActivityHeatmap({super.key, required this.heatmap});

  static const _days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  @override
  Widget build(BuildContext context) {
    // Find max for normalization
    int maxVal = 1;
    for (final row in heatmap) {
      for (final v in row) {
        if (v > maxVal) maxVal = v;
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionTitle('Mapa de Calor de Actividad'),
          const SizedBox(height: 4),
          Text('Intensidad de accesos: día × hora',
              style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withValues(alpha: 0.4))),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kCard, borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
            ),
            child: Column(
              children: [
                // Hour axis labels (show every 3 hours)
                Padding(
                  padding: const EdgeInsets.only(left: 32, bottom: 4),
                  child: Row(
                    children: List.generate(24, (h) {
                      if (h % 3 != 0) return const Expanded(child: SizedBox.shrink());
                      return Expanded(
                        child: Text(
                          '$h',
                          style: GoogleFonts.inter(fontSize: 7, color: Colors.white.withValues(alpha: 0.35)),
                          textAlign: TextAlign.center,
                        ),
                      );
                    }),
                  ),
                ),
                // Grid rows
                ...List.generate(7, (dayIdx) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      children: [
                        // Day label
                        SizedBox(
                          width: 32,
                          child: Text(
                            _days[dayIdx],
                            style: GoogleFonts.inter(fontSize: 9, color: Colors.white.withValues(alpha: 0.5)),
                          ),
                        ),
                        // Hour cells
                        ...List.generate(24, (hourIdx) {
                          final count = heatmap[dayIdx][hourIdx];
                          final intensity = count == 0 ? 0.0 : (count / maxVal).clamp(0.1, 1.0);
                          return Expanded(
                            child: Container(
                              height: 14,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                color: _heatColor(intensity),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 12),
                // Scale legend
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('Sin accesos', style: GoogleFonts.inter(fontSize: 9, color: Colors.white.withValues(alpha: 0.35))),
                    const SizedBox(width: 8),
                    ...List.generate(5, (i) {
                      final t = (i + 1) / 5;
                      return Container(
                        width: 16, height: 10,
                        margin: const EdgeInsets.only(right: 2),
                        decoration: BoxDecoration(
                          color: _heatColor(t),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      );
                    }),
                    const SizedBox(width: 4),
                    Text('Máximo', style: GoogleFonts.inter(fontSize: 9, color: Colors.white.withValues(alpha: 0.35))),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Color _heatColor(double intensity) {
    if (intensity <= 0) return const Color(0xFF1C2138);
    // Gradient: deep-navy → teal → cyan → bright cyan
    return Color.lerp(
      const Color(0xFF0D2137),
      const Color(0xFF00E5FF),
      intensity,
    )!;
  }
}
