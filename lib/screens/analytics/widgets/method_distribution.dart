import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../models/analytics_result.dart';
import 'dashboard_cards.dart';

/// Section B — Method distribution: Donut chart + grouped bar chart per user.
class MethodDistribution extends StatelessWidget {
  final AnalyticsResult result;
  const MethodDistribution({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionTitle('Distribución por Método'),
          const SizedBox(height: 12),
          _donutCard(),
          const SizedBox(height: 16),
          _userMethodsCard(),
        ],
      ),
    );
  }

  Widget _donutCard() {
    final total = result.distribucionMetodos.values.fold(0, (a, b) => a + b);
    if (total == 0) return const SizedBox.shrink();

    final sections = result.distribucionMetodos.entries.map((e) {
      final pct = e.value / total * 100;
      final color = methodColor(e.key);
      return PieChartSectionData(
        value: e.value.toDouble(),
        color: color,
        radius: 54,
        title: '${pct.toStringAsFixed(0)}%',
        titleStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
        badgeWidget: null,
      );
    }).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kCard, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: PieChart(
              PieChartData(
                sections: sections,
                centerSpaceRadius: 46,
                sectionsSpace: 3,
                startDegreeOffset: -90,
              ),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutQuart,
            ),
          ),
          const SizedBox(height: 16),
          // Legend
          Wrap(
            spacing: 16,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: result.distribucionMetodos.entries.map((e) {
              final color = methodColor(e.key);
              final pct = e.value / total * 100;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Text(
                    '${_shortM(e.key)} · ${pct.toStringAsFixed(1)}%',
                    style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withValues(alpha: 0.7)),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _userMethodsCard() {
    if (result.metodosPorUsuario.isEmpty) return const SizedBox.shrink();

    final users = result.metodosPorUsuario.keys.toList();
    final methods = result.distribucionMetodos.keys.toList();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        color: kCard, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Método por usuario',
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: _maxUserMethodCount().toDouble() * 1.25,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final method = methods[rodIndex];
                      return BarTooltipItem(
                        '${_shortM(method)}: ${rod.toY.toInt()}',
                        GoogleFonts.inter(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, meta) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= users.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(users[idx].split(' ').first,
                              style: GoogleFonts.inter(fontSize: 10, color: Colors.white.withValues(alpha: 0.6))),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  drawHorizontalLine: true,
                  horizontalInterval: (_maxUserMethodCount() / 4).clamp(1, double.infinity),
                  getDrawingHorizontalLine: (_) => FlLine(color: Colors.white.withValues(alpha: 0.04), strokeWidth: 1),
                  drawVerticalLine: false,
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(users.length, (i) {
                  final userM = result.metodosPorUsuario[users[i]] ?? {};
                  return BarChartGroupData(
                    x: i,
                    barRods: List.generate(methods.length, (j) {
                      final cnt = userM[methods[j]] ?? 0;
                      return BarChartRodData(
                        toY: cnt.toDouble(),
                        color: methodColor(methods[j]),
                        width: 10,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      );
                    }),
                    barsSpace: 4,
                  );
                }),
              ),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutQuart,
            ),
          ),
          const SizedBox(height: 12),
          // Method legend
          Wrap(
            spacing: 12,
            children: methods.map((m) {
              final color = methodColor(m);
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
                  const SizedBox(width: 4),
                  Text(_shortM(m), style: GoogleFonts.inter(fontSize: 10, color: Colors.white.withValues(alpha: 0.5))),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  int _maxUserMethodCount() {
    int max = 1;
    for (final m in result.metodosPorUsuario.values) {
      for (final v in m.values) {
        if (v > max) max = v;
      }
    }
    return max;
  }

  static String _shortM(String m) {
    if (m.contains('NFC')) return 'NFC';
    if (m.contains('BLE') || m.contains('Manos') || m.contains('Bluetooth')) return 'BLE';
    if (m.contains('Wi-Fi') || m.contains('App') || m.contains('Remota')) return 'Wi-Fi';
    return m;
  }
}
