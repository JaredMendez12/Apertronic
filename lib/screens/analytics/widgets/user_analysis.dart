import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../models/analytics_result.dart';
import 'dashboard_cards.dart';

/// Section D — Per-user analysis with dropdown selector.
class UserAnalysis extends StatefulWidget {
  final AnalyticsResult result;
  const UserAnalysis({super.key, required this.result});

  @override
  State<UserAnalysis> createState() => _UserAnalysisState();
}

class _UserAnalysisState extends State<UserAnalysis> {
  String? _selectedUser;

  @override
  void initState() {
    super.initState();
    if (widget.result.userStats.isNotEmpty) {
      _selectedUser = widget.result.userStats.keys.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    final users = widget.result.userStats.keys.toList();
    final stats = _selectedUser != null ? widget.result.userStats[_selectedUser] : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionTitle('Análisis por Usuario'),
          const SizedBox(height: 12),
          // Dropdown
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: kCard, borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kCyan.withValues(alpha: 0.3)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedUser,
                isExpanded: true,
                dropdownColor: kCard,
                style: GoogleFonts.inter(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w600),
                icon: const Icon(Icons.expand_more_rounded, color: kCyan),
                items: users.map((u) => DropdownMenuItem(
                  value: u,
                  child: Row(
                    children: [
                      Container(
                        width: 10, height: 10,
                        decoration: BoxDecoration(color: userColor(u), shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 10),
                      Text(u, style: GoogleFonts.inter(fontSize: 14, color: Colors.white)),
                    ],
                  ),
                )).toList(),
                onChanged: (v) => setState(() => _selectedUser = v),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (stats != null) ...[
            _statsGrid(stats),
            const SizedBox(height: 16),
            _activityTimeline(stats),
            const SizedBox(height: 16),
            _hourDistribution(stats),
          ],
        ],
      ),
    );
  }

  Widget _statsGrid(UserStats stats) {
    final color = userColor(stats.nombre);
    final avgH = stats.horaPromedio;
    final avgStr = '${avgH.toInt().toString().padLeft(2, '0')}:${((avgH % 1) * 60).toInt().toString().padLeft(2, '0')}';
    final inactivo = stats.diasDesdeUltimoAcceso;
    final inactivoColor = inactivo > 14 ? kOrange : (inactivo > 30 ? Colors.redAccent : kGreen);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kCard, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          // User header
          Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.5)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                ),
                child: Center(
                  child: Text(
                    _initials(stats.nombre),
                    style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(stats.nombre, style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                  Text('${stats.totalAccesos} accesos registrados',
                      style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withValues(alpha: 0.5))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Stat chips
          Row(
            children: [
              _statChip('Hora promedio', avgStr, Icons.schedule_rounded, kCyan),
              const SizedBox(width: 10),
              _statChip('Día activo', stats.diaMasActivo, Icons.calendar_today_rounded, kPurple),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _statChip(
                'Método fav.',
                _shortM(stats.metodoFavorito),
                Icons.star_rounded,
                methodColor(stats.metodoFavorito),
              ),
              const SizedBox(width: 10),
              _statChip(
                inactivo == 0 ? 'Activo hoy' : 'Último acceso',
                inactivo == 0 ? 'Hoy' : 'Hace $inactivo días',
                Icons.access_time_rounded,
                inactivoColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statChip(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: GoogleFonts.inter(fontSize: 9, color: Colors.white.withValues(alpha: 0.4))),
                  Text(value, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _activityTimeline(UserStats stats) {
    if (stats.accesosPorDia.isEmpty) return const SizedBox.shrink();

    final color = userColor(stats.nombre);
    final spots = stats.accesosPorDia.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.value.toDouble());
    }).toList();

    final maxY = stats.accesosPorDia.map((e) => e.value).fold(0, (a, b) => a > b ? a : b).toDouble();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        color: kCard, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Actividad individual',
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 16),
          SizedBox(
            height: 140,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxY < 1 ? 2 : maxY * 1.4,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: color,
                    barWidth: 2.5,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, pct, bar, idx) => FlDotCirclePainter(
                        radius: 3,
                        color: color,
                        strokeColor: kBg,
                        strokeWidth: 1.5,
                      ),
                    ),
                    belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.1)),
                  ),
                ],
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: (spots.length / 4).clamp(1, 100),
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= stats.accesosPorDia.length) return const SizedBox.shrink();
                        final dt = stats.accesosPorDia[idx].key;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(DateFormat('d/M').format(dt),
                              style: GoogleFonts.inter(fontSize: 8, color: Colors.white.withValues(alpha: 0.4))),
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
              ),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutQuart,
            ),
          ),
        ],
      ),
    );
  }

  Widget _hourDistribution(UserStats stats) {
    if (stats.distribucionHoraria.isEmpty) return const SizedBox.shrink();

    final color = userColor(stats.nombre);
    final maxH = stats.distribucionHoraria.values.isEmpty ? 1 : stats.distribucionHoraria.values.reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        color: kCard, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Distribución horaria',
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: BarChart(
              BarChartData(
                maxY: maxH.toDouble() * 1.4,
                alignment: BarChartAlignment.spaceAround,
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 4,
                      getTitlesWidget: (v, _) => Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('${v.toInt()}h',
                            style: GoogleFonts.inter(fontSize: 8, color: Colors.white.withValues(alpha: 0.35))),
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
                barGroups: List.generate(24, (h) {
                  final count = stats.distribucionHoraria[h] ?? 0;
                  return BarChartGroupData(x: h, barRods: [
                    BarChartRodData(
                      toY: count.toDouble(),
                      color: h >= 0 && h < 6
                          ? kPurple.withValues(alpha: 0.8)
                          : color.withValues(alpha: 0.85),
                      width: 8,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                    ),
                  ]);
                }),
              ),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutQuart,
            ),
          ),
        ],
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  static String _shortM(String m) {
    if (m.contains('NFC')) return 'NFC';
    if (m.contains('BLE') || m.contains('Manos') || m.contains('Bluetooth')) return 'BLE';
    if (m.contains('Wi-Fi') || m.contains('App') || m.contains('Remota')) return 'Wi-Fi';
    return m;
  }
}
