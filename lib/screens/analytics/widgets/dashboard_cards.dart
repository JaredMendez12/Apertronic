import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../models/analytics_result.dart';

// ─── Shared Design Constants ──────────────────────────────────────────────────
const kBg     = Color(0xFF0A0E21);
const kCard   = Color(0xFF1C2138);
const kCyan   = Color(0xFF00E5FF);
const kTeal   = Color(0xFF00BFA5);
const kPink   = Color(0xFFFF4081);
const kOrange = Color(0xFFFF9100);
const kGreen  = Color(0xFF69F0AE);
const kPurple = Color(0xFF7C4DFF);
const kRed    = Colors.redAccent;

// Method colors
const kColorNFC   = Color(0xFFFF9100);
const kColorBLE   = Color(0xFF448AFF);
const kColorWifi  = Color(0xFF00BFA5);
const kColorOther = Color(0xFF69F0AE);

Color methodColor(String method) {
  final m = method.toLowerCase();
  if (m.contains('nfc'))                                        return kColorNFC;
  if (m.contains('ble') || m.contains('bluetooth') || m.contains('manos')) return kColorBLE;
  if (m.contains('wifi') || m.contains('wi-fi') || m.contains('app') || m.contains('remota') || m.contains('manual')) return kColorWifi;
  return kColorOther;
}

// User colors
Color userColor(String user) {
  final u = user.toLowerCase();
  if (u.contains('jared'))  return kCyan;
  if (u.contains('invitado'))  return kPink;
  if (u.contains('daira'))  return kGreen;
  return kOrange;
}

// ─── Dashboard Summary Cards (Section A) ─────────────────────────────────────
class DashboardCards extends StatelessWidget {
  final AnalyticsResult result;
  const DashboardCards({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final ultima = result.ultimoAcceso;
    final ultimaStr = ultima == null
        ? 'Sin datos'
        : _timeAgo(ultima);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionTitle('Resumen General'),
          const SizedBox(height: 12),
          // Row 1: Total, Hoy, Semana, Mes
          Row(
            children: [
              _bigCard('Total', '${result.totalAccesos}', Icons.door_front_door_rounded, kCyan),
              const SizedBox(width: 12),
              _bigCard('Hoy', '${result.accesosHoy}', Icons.today_rounded, kTeal),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _bigCard('Esta semana', '${result.accesosSemana}', Icons.date_range_rounded, kPurple),
              const SizedBox(width: 12),
              _bigCard('Este mes', '${result.accesosMes}', Icons.calendar_month_rounded, kOrange),
            ],
          ),
          const SizedBox(height: 12),
          // Row 2: Promedio, Método top, Usuario top, Última entrada
          _infoRow([
            _infoCard('Prom/día', result.promedioPorDia.toStringAsFixed(1), Icons.bar_chart_rounded, kCyan),
            _infoCard('Método top', _shortMethod(result.metodoMasUsado), Icons.wifi_rounded, methodColor(result.metodoMasUsado)),
            _infoCard('Usuario top', result.usuarioMasActivo.split(' ').first, Icons.person_rounded, userColor(result.usuarioMasActivo)),
            _infoCard('Última entrada', ultimaStr, Icons.access_time_rounded, kTeal),
          ]),
        ],
      ),
    );
  }

  String _shortMethod(String m) {
    if (m.contains('NFC')) return 'NFC';
    if (m.contains('BLE') || m.contains('Bluetooth') || m.contains('Manos')) return 'BLE';
    if (m.contains('Wi-Fi') || m.contains('App') || m.contains('Remota')) return 'Wi-Fi';
    return m.length > 8 ? '${m.substring(0, 8)}…' : m;
  }

  Widget _bigCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.2)),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            Text(value,
                style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white, height: 1)),
            const SizedBox(height: 4),
            Text(label, style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withValues(alpha: 0.5), fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(List<Widget> children) {
    return Row(
      children: children
          .expand((w) => [Expanded(child: w), const SizedBox(width: 8)])
          .toList()
        ..removeLast(),
    );
  }

  Widget _infoCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(value, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(label, style: GoogleFonts.inter(fontSize: 9, color: Colors.white.withValues(alpha: 0.4)), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  static String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Justo ahora';
    if (diff.inMinutes < 60) return 'hace ${diff.inMinutes} min';
    if (diff.inHours < 24)  return 'hace ${diff.inHours} h';
    if (diff.inDays == 1)   return 'Ayer';
    return 'hace ${diff.inDays} días';
  }
}

// ─── Helper ───────────────────────────────────────────────────────────────────
Widget sectionTitle(String title) => Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        title,
        style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
      ),
    );
