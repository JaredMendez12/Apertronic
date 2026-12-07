import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import '../models/access_entry.dart';
import '../models/analytics_result.dart';

/// Reads all documents from `historial_accesos` and computes the full
/// [AnalyticsResult] in pure Dart — no external backend.
class AnalyticsService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String _collection = 'historial_accesos';

  static const _weekDayNames = [
    'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'
  ];

  // ─── Public API ────────────────────────────────────────────────────────────

  Future<List<AccessEntry>> fetchAll() async {
    final snap = await _db
        .collection(_collection)
        .orderBy('fecha_hora', descending: true)
        .get();
    return snap.docs.map((d) => AccessEntry.fromFirestore(d)).toList();
  }

  Stream<List<AccessEntry>> streamAll() {
    return _db
        .collection(_collection)
        .orderBy('fecha_hora', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => AccessEntry.fromFirestore(d)).toList());
  }

  /// Compute all analytics from a raw list of entries.
  AnalyticsResult compute(List<AccessEntry> entries) {
    if (entries.isEmpty) return _empty();

    final now = DateTime.now();
    final today = _dayOnly(now);
    final weekStart = today.subtract(Duration(days: now.weekday - 1));
    final prevWeekStart = weekStart.subtract(const Duration(days: 7));
    final monthStart = DateTime(now.year, now.month, 1);

    // ── Basic counts ──────────────────────────────────────────────────────────
    final accesosHoy = entries.where((e) => _dayOnly(e.fechaHora) == today).length;
    final accesosSemana = entries.where((e) => !_dayOnly(e.fechaHora).isBefore(weekStart)).length;
    final accesosSemanaAnterior = entries.where((e) {
      final d = _dayOnly(e.fechaHora);
      return !d.isBefore(prevWeekStart) && d.isBefore(weekStart);
    }).length;
    final accesosMes = entries.where((e) => !_dayOnly(e.fechaHora).isBefore(monthStart)).length;

    // Days with at least one entry
    final uniqueDays = entries.map((e) => _dayOnly(e.fechaHora)).toSet();
    final promedioPorDia = uniqueDays.isEmpty ? 0.0 : entries.length / uniqueDays.length;

    // ── Method distribution ───────────────────────────────────────────────────
    final distribucionMetodos = <String, int>{};
    for (final e in entries) {
      distribucionMetodos[e.methodKey] = (distribucionMetodos[e.methodKey] ?? 0) + 1;
    }
    final topMethodEntry = distribucionMetodos.entries.reduce((a, b) => a.value >= b.value ? a : b);
    final metodoMasUsadoPct = topMethodEntry.value / entries.length * 100;

    // ── User aggregates ───────────────────────────────────────────────────────
    final byUser = <String, List<AccessEntry>>{};
    for (final e in entries) {
      (byUser[e.usuario] ??= []).add(e);
    }
    final topUser = byUser.entries.reduce((a, b) => a.value.length >= b.value.length ? a : b);

    // ── Methods per user ──────────────────────────────────────────────────────
    final metodosPorUsuario = <String, Map<String, int>>{};
    for (final user in byUser.keys) {
      metodosPorUsuario[user] = {};
      for (final e in byUser[user]!) {
        metodosPorUsuario[user]![e.methodKey] = (metodosPorUsuario[user]![e.methodKey] ?? 0) + 1;
      }
    }

    // ── Day-of-week distribution (0=Mon, 6=Sun) ───────────────────────────────
    final accesosPorDiaSemana = <int, int>{for (var i = 0; i < 7; i++) i: 0};
    for (final e in entries) {
      // weekday returns 1=Mon..7=Sun → convert to 0-based
      accesosPorDiaSemana[e.fechaHora.weekday - 1] = (accesosPorDiaSemana[e.fechaHora.weekday - 1] ?? 0) + 1;
    }

    // ── Franja horaria ────────────────────────────────────────────────────────
    final accesosPorFranja = {
      'Madrugada\n(0–6h)': 0,
      'Mañana\n(6–12h)': 0,
      'Tarde\n(12–18h)': 0,
      'Noche\n(18–24h)': 0,
    };
    for (final e in entries) {
      final h = e.fechaHora.hour;
      if (h < 6) {
        accesosPorFranja['Madrugada\n(0–6h)'] = accesosPorFranja['Madrugada\n(0–6h)']! + 1;
      } else if (h < 12) {
        accesosPorFranja['Mañana\n(6–12h)'] = accesosPorFranja['Mañana\n(6–12h)']! + 1;
      } else if (h < 18) {
        accesosPorFranja['Tarde\n(12–18h)'] = accesosPorFranja['Tarde\n(12–18h)']! + 1;
      } else {
        accesosPorFranja['Noche\n(18–24h)'] = accesosPorFranja['Noche\n(18–24h)']! + 1;
      }
    }

    // ── Timeline: last 30 days by user ────────────────────────────────────────
    final last30 = today.subtract(const Duration(days: 29));
    final timelineMap = <DateTime, Map<String, int>>{};
    for (int i = 0; i < 30; i++) {
      timelineMap[last30.add(Duration(days: i))] = {};
    }
    for (final e in entries) {
      final d = _dayOnly(e.fechaHora);
      if (!d.isBefore(last30) && !d.isAfter(today)) {
        timelineMap[d] ??= {};
        timelineMap[d]![e.usuario] = (timelineMap[d]![e.usuario] ?? 0) + 1;
      }
    }
    final timelineData = timelineMap.entries.toList()..sort((a, b) => a.key.compareTo(b.key));

    // ── Heatmap: weekday × hour ───────────────────────────────────────────────
    final heatmap = List.generate(7, (_) => List<int>.filled(24, 0));
    for (final e in entries) {
      heatmap[e.fechaHora.weekday - 1][e.fechaHora.hour]++;
    }

    // ── Per-user stats ────────────────────────────────────────────────────────
    final userStatsMap = <String, UserStats>{};
    for (final user in byUser.keys) {
      final userEntries = byUser[user]!;
      userStatsMap[user] = _computeUserStats(user, userEntries, now);
    }

    // ── Anomalies ─────────────────────────────────────────────────────────────
    final anomalias = _detectAnomalies(byUser, entries, now);

    return AnalyticsResult(
      totalAccesos: entries.length,
      accesosHoy: accesosHoy,
      accesosSemana: accesosSemana,
      accesosMes: accesosMes,
      promedioPorDia: promedioPorDia,
      metodoMasUsado: topMethodEntry.key,
      metodoMasUsadoPct: metodoMasUsadoPct,
      usuarioMasActivo: topUser.key,
      ultimoAcceso: entries.isNotEmpty ? entries.first.fechaHora : null,
      distribucionMetodos: distribucionMetodos,
      metodosPorUsuario: metodosPorUsuario,
      accesosPorDiaSemana: accesosPorDiaSemana,
      accesosPorFranja: accesosPorFranja,
      timelineData: timelineData,
      userStats: userStatsMap,
      anomalias: anomalias,
      accesosSemanaActual: accesosSemana,
      accesosSemanaAnterior: accesosSemanaAnterior,
      heatmap: heatmap,
    );
  }

  // ─── User Stats ────────────────────────────────────────────────────────────

  UserStats _computeUserStats(String user, List<AccessEntry> entries, DateTime now) {
    final hours = entries.map((e) => e.fechaHora.hour + e.fechaHora.minute / 60.0).toList();
    final horaPromedio = hours.isEmpty ? 0.0 : hours.reduce((a, b) => a + b) / hours.length;

    // Day-of-week frequency
    final dayCount = <int, int>{};
    for (final e in entries) {
      final wd = e.fechaHora.weekday - 1; // 0=Mon
      dayCount[wd] = (dayCount[wd] ?? 0) + 1;
    }
    final topDay = dayCount.isEmpty ? 0 : dayCount.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    final diaMasActivo = _weekDayNames[topDay];

    // Method preference
    final methodCount = <String, int>{};
    for (final e in entries) {
      methodCount[e.methodKey] = (methodCount[e.methodKey] ?? 0) + 1;
    }
    final topMethod = methodCount.isEmpty
        ? MapEntry('N/A', 0)
        : methodCount.entries.reduce((a, b) => a.value >= b.value ? a : b);
    final metodoFavoritoPct = entries.isEmpty ? 0.0 : topMethod.value / entries.length * 100;

    // Accesos por día (timeline)
    final dayMap = <DateTime, int>{};
    for (final e in entries) {
      final d = _dayOnly(e.fechaHora);
      dayMap[d] = (dayMap[d] ?? 0) + 1;
    }
    final accesosPorDia = (dayMap.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));

    // Distribución horaria
    final distribucionHoraria = <int, int>{};
    for (final e in entries) {
      distribucionHoraria[e.fechaHora.hour] = (distribucionHoraria[e.fechaHora.hour] ?? 0) + 1;
    }

    // Last access
    final lastAccess = entries.isNotEmpty
        ? entries.reduce((a, b) => a.fechaHora.isAfter(b.fechaHora) ? a : b).fechaHora
        : now;
    final diasDesdeUltimo = now.difference(lastAccess).inDays;

    return UserStats(
      nombre: user,
      totalAccesos: entries.length,
      horaPromedio: horaPromedio,
      diaMasActivo: diaMasActivo,
      metodoFavorito: topMethod.key,
      metodoFavoritoPct: metodoFavoritoPct,
      diasDesdeUltimoAcceso: diasDesdeUltimo,
      accesosPorDia: accesosPorDia,
      distribucionHoraria: distribucionHoraria,
      accesosPorMetodo: methodCount,
    );
  }

  // ─── Anomaly Detection (Mean ± 2σ) ────────────────────────────────────────

  List<Anomaly> _detectAnomalies(
    Map<String, List<AccessEntry>> byUser,
    List<AccessEntry> allEntries,
    DateTime now,
  ) {
    final anomalias = <Anomaly>[];

    // Reference date for "inactive user return"
    final inactivityThreshold = now.subtract(const Duration(days: 14));

    for (final user in byUser.keys) {
      final entries = byUser[user]!;
      if (entries.length < 5) continue; // insuficiente muestra

      // Compute mean and std dev of hour
      final hours = entries.map((e) => e.fechaHora.hour.toDouble()).toList();
      final mean = hours.reduce((a, b) => a + b) / hours.length;
      final variance = hours.map((h) => pow(h - mean, 2)).reduce((a, b) => a + b) / hours.length;
      final std = sqrt(variance);

      // Per-day frequency
      final dayMap = <DateTime, int>{};
      for (final e in entries) {
        final d = _dayOnly(e.fechaHora);
        dayMap[d] = (dayMap[d] ?? 0) + 1;
      }
      final dayCounts = dayMap.values.toList();
      final dayMean = dayCounts.reduce((a, b) => a + b) / dayCounts.length;
      final dayVariance = dayCounts.map((c) => pow(c - dayMean, 2)).reduce((a, b) => a + b) / dayCounts.length;
      final dayStd = sqrt(dayVariance);

      // Inactive user check: if all recent entries (last 14 days) are 0 but there's a new one
      final recentEntries = entries.where((e) => e.fechaHora.isAfter(inactivityThreshold)).toList();
      final olderEntries = entries.where((e) => !e.fechaHora.isAfter(inactivityThreshold)).toList();
      if (olderEntries.isNotEmpty && recentEntries.isNotEmpty) {
        // Gap detection: more than 14 days gap then new activity
        final lastOld = olderEntries.reduce((a, b) => a.fechaHora.isAfter(b.fechaHora) ? a : b);
        final firstNew = recentEntries.reduce((a, b) => a.fechaHora.isBefore(b.fechaHora) ? a : b);
        final gap = firstNew.fechaHora.difference(lastOld.fechaHora).inDays;
        if (gap >= 14) {
          anomalias.add(Anomaly(
            level: AnomalyLevel.warning,
            descripcion: '${user.split(" ").first} reapareció después de $gap días inactivo/a.',
            fechaHora: firstNew.fechaHora,
            usuario: user,
            metodo: firstNew.metodo,
          ));
        }
      }

      // Per-entry anomaly checks
      for (final e in entries) {
        final h = e.fechaHora.hour.toDouble();
        final dayCount = dayMap[_dayOnly(e.fechaHora)] ?? 1;

        // Early morning access
        if (e.fechaHora.hour >= 0 && e.fechaHora.hour < 6) {
          anomalias.add(Anomaly(
            level: AnomalyLevel.danger,
            descripcion:
                '${user.split(" ").first} accedió a las ${_hhmm(e.fechaHora)} — horario de madrugada sospechoso.',
            fechaHora: e.fechaHora,
            usuario: user,
            metodo: e.metodo,
          ));
          continue;
        }

        // Outside 2σ from mean hour
        if (std > 0.5 && (h - mean).abs() > 2 * std) {
          anomalias.add(Anomaly(
            level: AnomalyLevel.warning,
            descripcion:
                '${user.split(" ").first} accedió a las ${_hhmm(e.fechaHora)} — fuera de su patrón habitual.',
            fechaHora: e.fechaHora,
            usuario: user,
            metodo: e.metodo,
          ));
          continue;
        }

        // Unusually high daily count
        if (dayStd > 0 && (dayCount - dayMean) > 2 * dayStd) {
          anomalias.add(Anomaly(
            level: AnomalyLevel.warning,
            descripcion:
                '${user.split(" ").first} tuvo $dayCount accesos el ${_ddmmm(e.fechaHora)} — actividad inusualmente alta.',
            fechaHora: e.fechaHora,
            usuario: user,
            metodo: e.metodo,
          ));
        }
      }
    }

    // Sort newest first, remove duplicates by user+day for high-count
    anomalias.sort((a, b) => b.fechaHora.compareTo(a.fechaHora));
    return anomalias;
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────

  static DateTime _dayOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static String _hhmm(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  static String _ddmmm(DateTime dt) {
    const months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
    return '${dt.day} ${months[dt.month - 1]}';
  }

  AnalyticsResult _empty() => AnalyticsResult(
        totalAccesos: 0,
        accesosHoy: 0,
        accesosSemana: 0,
        accesosMes: 0,
        promedioPorDia: 0,
        metodoMasUsado: '-',
        metodoMasUsadoPct: 0,
        usuarioMasActivo: '-',
        ultimoAcceso: null,
        distribucionMetodos: {},
        metodosPorUsuario: {},
        accesosPorDiaSemana: {for (var i = 0; i < 7; i++) i: 0},
        accesosPorFranja: {},
        timelineData: [],
        userStats: {},
        anomalias: [],
        accesosSemanaActual: 0,
        accesosSemanaAnterior: 0,
        heatmap: List.generate(7, (_) => List<int>.filled(24, 0)),
      );
}
