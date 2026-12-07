import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../models/analytics_result.dart';
import 'dashboard_cards.dart';

/// Section C — Time-based activity: day-of-week bar, franja bar, per-user
/// area line chart (last 30 days).
class TimeActivity extends StatelessWidget {
  final AnalyticsResult result;
  const TimeActivity({super.key, required this.result});

  static const _days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionTitle('Actividad por Tiempo'),
          const SizedBox(height: 12),
          _dayOfWeekCard(),
          const SizedBox(height: 16),
          _franjaCard(),
          const SizedBox(height: 16),
          _timelineCard(),
        ],
      ),
    );
  }

  Widget _dayOfWeekCard() {
    final maxY = (result.accesosPorDiaSemana.values.isEmpty ? 1 : result.accesosPorDiaSemana.values.reduce((a, b) => a > b ? a : b)).toDouble();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        color: kCard, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Accesos por día de la semana',
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                maxY: maxY * 1.3,
                alignment: BarChartAlignment.spaceAround,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(
                      '${_days[g.x]}: ${rod.toY.toInt()}',
                      GoogleFonts.inter(color: Colors.white, fontSize: 11),
                    ),
                  ),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(_days[v.toInt()],
                            style: GoogleFonts.inter(fontSize: 10, color: Colors.white.withValues(alpha: 0.5))),
                      ),
                    ),
                  ),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(color: Colors.white.withValues(alpha: 0.04), strokeWidth: 1)),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(7, (i) {
                  final count = result.accesosPorDiaSemana[i] ?? 0;
                  final isWeekend = i >= 5;
                  return BarChartGroupData(x: i, barRods: [
                    BarChartRodData(
                      toY: count.toDouble(),
                      gradient: LinearGradient(
                        colors: isWeekend
                            ? [kOrange, kOrange.withValues(alpha: 0.4)]
                            : [kCyan, kCyan.withValues(alpha: 0.4)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      width: 22,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                    ),
                  ]);
                }),
              ),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutQuart,
            ),
          ),
        ],
      ),
    );
  }

  Widget _franjaCard() {
    if (result.accesosPorFranja.isEmpty) return const SizedBox.shrink();

    final entries = result.accesosPorFranja.entries.toList();
    final maxY = entries.map((e) => e.value).reduce((a, b) => a > b ? a : b).toDouble();
    final colors = [kPurple, kCyan, kOrange, kTeal];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        color: kCard, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Accesos por franja horaria',
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                maxY: maxY * 1.3,
                alignment: BarChartAlignment.spaceAround,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(
                      '${entries[g.x].key.replaceAll('\n', ' ')}: ${rod.toY.toInt()}',
                      GoogleFonts.inter(color: Colors.white, fontSize: 11),
                    ),
                  ),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= entries.length) return const SizedBox.shrink();
                        final parts = entries[idx].key.split('\n');
                        return Column(
                          children: [
                            const SizedBox(height: 6),
                            Text(parts[0], style: GoogleFonts.inter(fontSize: 9, color: Colors.white.withValues(alpha: 0.5))),
                            if (parts.length > 1)
                              Text(parts[1], style: GoogleFonts.inter(fontSize: 8, color: Colors.white.withValues(alpha: 0.3))),
                          ],
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(color: Colors.white.withValues(alpha: 0.04), strokeWidth: 1)),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(entries.length, (i) {
                  return BarChartGroupData(x: i, barRods: [
                    BarChartRodData(
                      toY: entries[i].value.toDouble(),
                      color: colors[i % colors.length],
                      width: 32,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                    ),
                  ]);
                }),
              ),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutQuart,
            ),
          ),
        ],
      ),
    );
  }

  Widget _timelineCard() {
    if (result.timelineData.isEmpty) return const SizedBox.shrink();

    final users = result.userStats.keys.toList();
    if (users.isEmpty) return const SizedBox.shrink();

    // Build line chart spots per user
    final spotsByUser = <String, List<FlSpot>>{};
    for (int i = 0; i < result.timelineData.length; i++) {
      final entry = result.timelineData[i];
      for (final user in users) {
        (spotsByUser[user] ??= []).add(FlSpot(i.toDouble(), (entry.value[user] ?? 0).toDouble()));
      }
    }

    final lineBarsData = users.map((user) {
      final color = userColor(user);
      return LineChartBarData(
        spots: spotsByUser[user] ?? [],
        isCurved: true,
        color: color,
        barWidth: 2.5,
        dotData: FlDotData(show: false),
        belowBarData: BarAreaData(
          show: true,
          color: color.withValues(alpha: 0.08),
        ),
      );
    }).toList();

    final maxY = spotsByUser.values.expand((s) => s).map((s) => s.y).fold(0.0, (a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        color: kCard, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tendencia — últimos 30 días',
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 4),
          Text('Accesos por usuario', style: GoogleFonts.inter(fontSize: 10, color: Colors.white.withValues(alpha: 0.4))),
          const SizedBox(height: 16),
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxY < 1 ? 2 : maxY * 1.3,
                lineBarsData: lineBarsData,
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 6,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= result.timelineData.length) return const SizedBox.shrink();
                        final dt = result.timelineData[idx].key;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('${dt.day}/${dt.month}',
                              style: GoogleFonts.inter(fontSize: 9, color: Colors.white.withValues(alpha: 0.4))),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(color: Colors.white.withValues(alpha: 0.04), strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (touchedSpots) => touchedSpots.map((s) {
                      final user = users[s.barIndex];
                      return LineTooltipItem(
                        '${user.split(' ').first}: ${s.y.toInt()}',
                        GoogleFonts.inter(color: userColor(user), fontSize: 11, fontWeight: FontWeight.w600),
                      );
                    }).toList(),
                  ),
                ),
              ),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutQuart,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            children: users.map((u) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 10, height: 3, color: userColor(u)),
                const SizedBox(width: 6),
                Text(u.split(' ').first, style: GoogleFonts.inter(fontSize: 11, color: Colors.white.withValues(alpha: 0.6))),
              ],
            )).toList(),
          ),
        ],
      ),
    );
  }
}
