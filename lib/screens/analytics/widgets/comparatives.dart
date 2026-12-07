import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../models/analytics_result.dart';
import 'dashboard_cards.dart';

/// Section F — Comparative stats: user table + week-over-week change.
class Comparatives extends StatelessWidget {
  final AnalyticsResult result;
  const Comparatives({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionTitle('Comparativas'),
          const SizedBox(height: 12),
          _weekComparisonCard(),
          const SizedBox(height: 16),
          _userComparisonTable(),
        ],
      ),
    );
  }

  Widget _weekComparisonCard() {
    final current = result.accesosSemanaActual;
    final prev = result.accesosSemanaAnterior;
    final diff = current - prev;
    final hasPrev = prev > 0;
    final pct = hasPrev ? (diff / prev * 100).abs() : 0.0;
    final isUp = diff >= 0;
    final color = isUp ? kGreen : Colors.redAccent;
    final arrow = isUp ? Icons.trending_up_rounded : Icons.trending_down_rounded;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kCard, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Semana Actual vs Anterior',
                    style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _weekBox('Esta semana', current, kCyan),
                    const SizedBox(width: 16),
                    _weekBox('Sem. anterior', prev, Colors.white.withValues(alpha: 0.4)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Icon(arrow, color: color, size: 28),
              ),
              const SizedBox(height: 6),
              Text(
                hasPrev ? '${pct.toStringAsFixed(0)}%' : 'N/A',
                style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, color: color),
              ),
              Text(
                isUp ? 'más accesos' : 'menos accesos',
                style: GoogleFonts.inter(fontSize: 10, color: Colors.white.withValues(alpha: 0.4)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _weekBox(String label, int count, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 10, color: Colors.white.withValues(alpha: 0.4))),
        Text('$count', style: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w800, color: color)),
        Text('accesos', style: GoogleFonts.inter(fontSize: 10, color: Colors.white.withValues(alpha: 0.3))),
      ],
    );
  }

  Widget _userComparisonTable() {
    if (result.userStats.isEmpty) return const SizedBox.shrink();

    final users = result.userStats.values.toList()
      ..sort((a, b) => b.totalAccesos.compareTo(a.totalAccesos));

    return Container(
      decoration: BoxDecoration(
        color: kCard, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                const SizedBox(width: 44),
                Expanded(child: _colHeader('Usuario')),
                _colHeader('Total', width: 50),
                _colHeader('Hora prom.', width: 70),
                _colHeader('Método fav.', width: 70),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white10),
          // Rows
          ...users.asMap().entries.map((entry) {
            final i = entry.key;
            final s = entry.value;
            final color = userColor(s.nombre);
            final avgH = s.horaPromedio;
            final avgStr = '${avgH.toInt().toString().padLeft(2, '0')}:${((avgH % 1) * 60).toInt().toString().padLeft(2, '0')}';

            return Container(
              decoration: BoxDecoration(
                color: i.isEven ? Colors.transparent : Colors.white.withValues(alpha: 0.015),
                borderRadius: i == users.length - 1
                    ? const BorderRadius.vertical(bottom: Radius.circular(20))
                    : null,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    // Avatar
                    Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
                      child: Center(
                        child: Text(
                          _initials(s.nombre),
                          style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: color),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.nombre.split(' ').first,
                              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                          Text(s.diaMasActivo,
                              style: GoogleFonts.inter(fontSize: 10, color: Colors.white.withValues(alpha: 0.4))),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 50,
                      child: Text('${s.totalAccesos}',
                          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                          textAlign: TextAlign.center),
                    ),
                    SizedBox(
                      width: 70,
                      child: Text(avgStr,
                          style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withValues(alpha: 0.7)),
                          textAlign: TextAlign.center),
                    ),
                    SizedBox(
                      width: 70,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        decoration: BoxDecoration(
                          color: methodColor(s.metodoFavorito).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _shortM(s.metodoFavorito),
                          style: GoogleFonts.inter(
                              fontSize: 9, fontWeight: FontWeight.w700,
                              color: methodColor(s.metodoFavorito)),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _colHeader(String label, {double? width}) {
    final child = Text(label,
        style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.4)),
        textAlign: TextAlign.center);
    if (width != null) return SizedBox(width: width, child: child);
    return child;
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
    return m.length > 6 ? '${m.substring(0, 6)}…' : m;
  }
}
