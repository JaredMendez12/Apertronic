// Analytics result models — no external imports needed

// ─── User Stats ──────────────────────────────────────────────────────────────
class UserStats {
  final String nombre;
  final int totalAccesos;
  final double horaPromedio;     // fractional hour (e.g. 14.5 = 14:30)
  final String diaMasActivo;
  final String metodoFavorito;
  final double metodoFavoritoPct;
  final int diasDesdeUltimoAcceso;
  final List<MapEntry<DateTime, int>> accesosPorDia;
  final Map<int, int> distribucionHoraria;   // hour → count
  final Map<String, int> accesosPorMetodo;

  const UserStats({
    required this.nombre,
    required this.totalAccesos,
    required this.horaPromedio,
    required this.diaMasActivo,
    required this.metodoFavorito,
    required this.metodoFavoritoPct,
    required this.diasDesdeUltimoAcceso,
    required this.accesosPorDia,
    required this.distribucionHoraria,
    required this.accesosPorMetodo,
  });
}

// ─── Anomaly ─────────────────────────────────────────────────────────────────
enum AnomalyLevel { warning, danger }

class Anomaly {
  final AnomalyLevel level;
  final String descripcion;
  final DateTime fechaHora;
  final String usuario;
  final String metodo;

  const Anomaly({
    required this.level,
    required this.descripcion,
    required this.fechaHora,
    required this.usuario,
    required this.metodo,
  });
}

// ─── Full Analytics Result ────────────────────────────────────────────────────
class AnalyticsResult {
  // Section A – Summary
  final int totalAccesos;
  final int accesosHoy;
  final int accesosSemana;
  final int accesosMes;
  final double promedioPorDia;
  final String metodoMasUsado;
  final double metodoMasUsadoPct;
  final String usuarioMasActivo;
  final DateTime? ultimoAcceso;

  // Section B – Method distribution
  final Map<String, int> distribucionMetodos;  // method → count
  final Map<String, Map<String, int>> metodosPorUsuario; // user → method → count

  // Section C – Time activity
  final Map<int, int> accesosPorDiaSemana;    // 0=Mon..6=Sun → count
  final Map<String, int> accesosPorFranja;    // franja → count
  final List<MapEntry<DateTime, Map<String, int>>> timelineData; // date → user → count

  // Section D – Per-user stats
  final Map<String, UserStats> userStats;

  // Section E – Anomalies
  final List<Anomaly> anomalias;

  // Section F – Comparatives
  final int accesosSemanaActual;
  final int accesosSemanaAnterior;

  // Heatmap: weekday (0-6) x hour (0-23) → count
  final List<List<int>> heatmap;

  const AnalyticsResult({
    required this.totalAccesos,
    required this.accesosHoy,
    required this.accesosSemana,
    required this.accesosMes,
    required this.promedioPorDia,
    required this.metodoMasUsado,
    required this.metodoMasUsadoPct,
    required this.usuarioMasActivo,
    required this.ultimoAcceso,
    required this.distribucionMetodos,
    required this.metodosPorUsuario,
    required this.accesosPorDiaSemana,
    required this.accesosPorFranja,
    required this.timelineData,
    required this.userStats,
    required this.anomalias,
    required this.accesosSemanaActual,
    required this.accesosSemanaAnterior,
    required this.heatmap,
  });
}
