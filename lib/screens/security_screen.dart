import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../core/constants.dart';
import '../models/access_record.dart';

// ─── Design tokens ────────────────────────────────────────────────────────────
const _kBg    = Color(0xFF0A0E21);
const _kCard  = Color(0xFF141929);
const _kCard2 = Color(0xFF1C2138);
const _kCyan  = Color(0xFF00E5FF);
const _kTeal  = Color(0xFF00BFA5);

/// Security Center — activity feed with "All" mode, grouped timelines,
/// weekday stats and mini heatmap.
class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key});

  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ─── Filter state ──────────────────────────────────────────────────────────
  DateTime _selectedDate = DateTime.now();
  bool     _showAll      = false;          // "Ver Todo" mode
  String   _searchQuery  = '';
  String   _selectedMethod = 'todos';
  String?  _selectedUser;                  // null = all users
  bool     _showSearch   = false;
  bool     _showStats    = false;          // mini stats panel

  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _dateScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    _dateScroll.dispose();
    super.dispose();
  }

  // ─── Method resolver ───────────────────────────────────────────────────────
  String _resolveMethod(String m) {
    final s = m.toLowerCase();
    if (s.contains('nfc') || s.contains('tarjeta'))                           return 'nfc';
    if (s.contains('ble') || s.contains('bluetooth') || s.contains('manos')) return 'ble';
    if (s.contains('wifi') || s.contains('wi-fi') || s.contains('app') ||
        s.contains('remota') || s.contains('manual'))                         return 'wifi';
    return 'otro';
  }

  // ─── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildHistoryTab(),
                  _buildAlertsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Top bar ───────────────────────────────────────────────────────────────
  Widget _buildTopBar() {
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
        child: _showSearch
            ? _buildSearchBar()
            : Row(
                children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: _kCyan.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.shield_rounded, color: _kCyan, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Seguridad',
                            style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                        Text('Historial de accesos',
                            style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withValues(alpha: 0.4))),
                      ],
                    ),
                  ),
                  _iconBtn(Icons.search_rounded, () => setState(() => _showSearch = true)),
                  const SizedBox(width: 6),
                  _iconBtn(
                    _showStats ? Icons.bar_chart_rounded : Icons.bar_chart_outlined,
                    () => setState(() => _showStats = !_showStats),
                    color: _showStats ? _kCyan : null,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              color: _kCard2,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _kCyan.withValues(alpha: 0.3)),
            ),
            child: TextField(
              controller: _searchCtrl,
              autofocus: true,
              onChanged: (v) => setState(() => _searchQuery = v),
              style: GoogleFonts.inter(fontSize: 14, color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Buscar usuario...',
                hintStyle: GoogleFonts.inter(color: Colors.white.withValues(alpha: 0.3), fontSize: 14),
                prefixIcon: const Icon(Icons.search_rounded, color: _kCyan, size: 18),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear_rounded, size: 16, color: Colors.white.withValues(alpha: 0.4)),
                        onPressed: () { _searchCtrl.clear(); setState(() => _searchQuery = ''); },
                      )
                    : null,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        _iconBtn(Icons.close_rounded, () {
          setState(() { _showSearch = false; _searchQuery = ''; _searchCtrl.clear(); });
        }),
      ],
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap, {Color? color}) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        color: color != null ? color.withValues(alpha: 0.1) : _kCard2,
        borderRadius: BorderRadius.circular(10),
        border: color != null ? Border.all(color: color.withValues(alpha: 0.3)) : null,
      ),
      child: Icon(icon, color: color ?? Colors.white.withValues(alpha: 0.6), size: 20),
    ),
  );

  // ─── Tabs ──────────────────────────────────────────────────────────────────
  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Container(
        height: 46,
        decoration: BoxDecoration(color: _kCard2, borderRadius: BorderRadius.circular(14)),
        child: TabBar(
          controller: _tabController,
          indicator: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelColor: _kCyan,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.35),
          tabs: const [
            Tab(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.history_rounded, size: 17),
              SizedBox(width: 6),
              Text('Historial', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ])),
            Tab(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.warning_amber_rounded, size: 17),
              SizedBox(width: 6),
              Text('Alertas', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ])),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // HISTORY TAB
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildHistoryTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection(AppConstants.historyCollection)
          .orderBy('fecha_hora', descending: true)
          .limit(200)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: _kCyan, strokeWidth: 2.5));
        }
        if (snapshot.hasError) {
          return _buildEmptyState(Icons.error_outline_rounded, 'Error de conexión', '${snapshot.error}', Colors.redAccent);
        }

        final docs = snapshot.data?.docs ?? [];
        final allRecords = docs.map((d) => AccessRecord.fromFirestore(d)).toList();

        // All unique dates with data
        final dbDates = allRecords.map((r) {
          final d = r.fecha.toDate();
          return DateTime(d.year, d.month, d.day);
        }).toSet().toList()..sort((a, b) => b.compareTo(a));

        // All unique users
        final allUsers = allRecords.map((r) => r.usuario).toSet().toList()..sort();

        // Apply filters
        var filtered = List<AccessRecord>.from(allRecords);

        // Date filter — skip if _showAll
        if (!_showAll) {
          final start = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
          final end   = start.add(const Duration(days: 1));
          filtered = filtered.where((r) {
            final d = r.fecha.toDate();
            return !d.isBefore(start) && d.isBefore(end);
          }).toList();
        }

        if (_searchQuery.isNotEmpty) {
          filtered = filtered.where((r) => r.usuario.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
        }
        if (_selectedMethod != 'todos') {
          filtered = filtered.where((r) => _resolveMethod(r.metodo) == _selectedMethod).toList();
        }
        if (_selectedUser != null) {
          filtered = filtered.where((r) => r.usuario == _selectedUser).toList();
        }

        return Column(
          children: [
            // Stats panel (collapsible)
            if (_showStats) _buildStatsPanel(allRecords),
            // Date strip
            _buildDateStrip(dbDates),
            const SizedBox(height: 8),
            // Method filter pills
            _buildMethodFilters(),
            const SizedBox(height: 6),
            // User quick filter
            if (allUsers.length > 1) _buildUserFilter(allUsers),
            if (allUsers.length > 1) const SizedBox(height: 6),
            // Result header
            _buildResultHeader(filtered.length),
            // Feed
            Expanded(
              child: filtered.isEmpty
                  ? _buildEmptyState(Icons.inbox_rounded, 'Sin registros',
                      _showAll ? 'No hay accesos con los filtros aplicados'
                               : 'No hay accesos para este día',
                      Colors.white.withValues(alpha: 0.2))
                  : _showAll
                      ? _buildGroupedFeed(filtered)
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          itemCount: filtered.length,
                          itemBuilder: (_, i) => _buildActivityCard(filtered[i]),
                        ),
            ),
          ],
        );
      },
    );
  }

  // ─── Grouped feed (Ver Todo mode) ─────────────────────────────────────────
  Widget _buildGroupedFeed(List<AccessRecord> records) {
    // Group by date
    final grouped = <DateTime, List<AccessRecord>>{};
    for (final r in records) {
      final d = r.fecha.toDate();
      final key = DateTime(d.year, d.month, d.day);
      (grouped[key] ??= []).add(r);
    }
    final days = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    // Build flat list: date header + cards
    final items = <_FeedItem>[];
    for (final day in days) {
      items.add(_FeedItem(isHeader: true, date: day));
      for (final r in grouped[day]!) {
        items.add(_FeedItem(isHeader: false, record: r));
      }
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final item = items[i];
        if (item.isHeader) return _buildDateSeparator(item.date!);
        return _buildActivityCard(item.record!);
      },
    );
  }

  Widget _buildDateSeparator(DateTime date) {
    final today     = DateTime.now();
    final normToday = DateTime(today.year, today.month, today.day);
    final normYest  = normToday.subtract(const Duration(days: 1));

    final String label;
    if (_isSameDay(date, normToday)) {
      label = 'Hoy';
    } else if (_isSameDay(date, normYest)) {
      label = 'Ayer';
    } else {
      label = DateFormat("EEEE d 'de' MMMM", 'es').format(date);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(width: 4, height: 4, decoration: const BoxDecoration(color: _kCyan, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: _kCyan.withValues(alpha: 0.8)),
          ),
          const SizedBox(width: 8),
          Expanded(child: Container(height: 1, color: _kCyan.withValues(alpha: 0.1))),
        ],
      ),
    );
  }

  // ─── Stats panel (mini heatmap + weekday bars) ────────────────────────────
  Widget _buildStatsPanel(List<AccessRecord> all) {
    // Count by weekday (0=Mon..6=Sun)
    final byDay = List<int>.filled(7, 0);
    final heatmap = List.generate(7, (_) => List<int>.filled(24, 0));
    for (final r in all) {
      final d = r.fecha.toDate();
      final wd = d.weekday - 1; // 0=Mon
      byDay[wd]++;
      heatmap[wd][d.hour]++;
    }
    final maxDay  = byDay.reduce((a, b) => a > b ? a : b).clamp(1, 9999);
    final maxHeat = heatmap.expand((r) => r).reduce((a, b) => a > b ? a : b).clamp(1, 9999);

    const days = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _kCyan.withValues(alpha: 0.1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Weekday bar chart ──
            Text('Accesos por día de semana',
                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: 0.7))),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (i) {
                final pct  = byDay[i] / maxDay;
                final isWk = i >= 5;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      children: [
                        Text('${byDay[i]}',
                            style: GoogleFonts.inter(fontSize: 8, color: Colors.white.withValues(alpha: 0.4))),
                        const SizedBox(height: 2),
                        Container(
                          height: 48 * pct + 4,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isWk
                                  ? [const Color(0xFFFF9100), const Color(0xFFFF9100).withValues(alpha: 0.4)]
                                  : [_kCyan, _kCyan.withValues(alpha: 0.3)],
                              begin: Alignment.topCenter, end: Alignment.bottomCenter,
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(days[i],
                            style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.5))),
                      ],
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),
            // ── Mini heatmap ──
            Text('Mapa de calor · día × hora',
                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: 0.7))),
            const SizedBox(height: 8),
            // Hour labels (every 6h)
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Row(
                children: List.generate(24, (h) {
                  if (h % 6 != 0) return const Expanded(child: SizedBox.shrink());
                  return Expanded(child: Text('${h}h',
                      style: GoogleFonts.inter(fontSize: 7, color: Colors.white.withValues(alpha: 0.3))));
                }),
              ),
            ),
            const SizedBox(height: 2),
            ...List.generate(7, (di) => Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                children: [
                  SizedBox(width: 14,
                    child: Text(days[di], style: GoogleFonts.inter(fontSize: 8, color: Colors.white.withValues(alpha: 0.4)))),
                  ...List.generate(24, (h) {
                    final v = heatmap[di][h];
                    final intensity = v == 0 ? 0.0 : (v / maxHeat).clamp(0.1, 1.0);
                    return Expanded(
                      child: Container(
                        height: 12,
                        margin: const EdgeInsets.symmetric(horizontal: 0.5),
                        decoration: BoxDecoration(
                          color: _heatColor(intensity),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            )),
            const SizedBox(height: 6),
            // Scale
            Row(
              children: [
                const SizedBox(width: 14),
                Text('Sin datos', style: GoogleFonts.inter(fontSize: 7, color: Colors.white.withValues(alpha: 0.3))),
                const SizedBox(width: 6),
                ...List.generate(5, (i) => Container(
                  width: 12, height: 8, margin: const EdgeInsets.only(right: 2),
                  decoration: BoxDecoration(color: _heatColor((i + 1) / 5), borderRadius: BorderRadius.circular(2)),
                )),
                const SizedBox(width: 4),
                Text('Máx', style: GoogleFonts.inter(fontSize: 7, color: Colors.white.withValues(alpha: 0.3))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Color _heatColor(double intensity) {
    if (intensity <= 0) return const Color(0xFF1A2035);
    return Color.lerp(const Color(0xFF0D2A40), const Color(0xFF00E5FF), intensity)!;
  }

  // ─── Date strip (with "Ver Todo" pill) ────────────────────────────────────
  Widget _buildDateStrip(List<DateTime> dbDates) {
    final today     = DateTime.now();
    final normToday = DateTime(today.year, today.month, today.day);
    final allDates  = <DateTime>{normToday, ...dbDates}.toList()..sort((a, b) => b.compareTo(a));

    return SizedBox(
      height: 68,
      child: ListView.builder(
        controller: _dateScroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: allDates.length + 2, // +1 "Ver Todo", +1 calendar picker
        itemBuilder: (_, i) {
          // First item: "Ver Todo" pill
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () { setState(() => _showAll = true); HapticFeedback.selectionClick(); },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    gradient: _showAll
                        ? const LinearGradient(colors: [_kCyan, _kTeal])
                        : null,
                    color: _showAll ? null : _kCard2,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _showAll ? Colors.transparent : _kCyan.withValues(alpha: 0.25)),
                    boxShadow: _showAll ? [BoxShadow(color: _kCyan.withValues(alpha: 0.3), blurRadius: 10)] : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.all_inclusive_rounded, size: 14, color: _showAll ? Colors.black : _kCyan),
                      const SizedBox(width: 6),
                      Text('Ver Todo',
                          style: GoogleFonts.inter(
                            fontSize: 12, fontWeight: FontWeight.w700,
                            color: _showAll ? Colors.black : _kCyan,
                          )),
                    ],
                  ),
                ),
              ),
            );
          }

          // Last item: calendar picker
          if (i == allDates.length + 1) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: () => _pickDate(dbDates),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 48,
                  decoration: BoxDecoration(
                    color: _kCard2,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
                  ),
                  child: const Icon(Icons.calendar_month_rounded, color: _kCyan, size: 20),
                ),
              ),
            );
          }

          // Date chips
          final date       = allDates[i - 1];
          final isSelected = !_showAll && _isSameDay(date, _selectedDate);
          final isToday    = _isSameDay(date, normToday);
          final hasData    = dbDates.any((d) => _isSameDay(d, date));

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () { setState(() { _showAll = false; _selectedDate = date; }); HapticFeedback.selectionClick(); },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 50,
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? const LinearGradient(colors: [_kCyan, _kTeal], begin: Alignment.topLeft, end: Alignment.bottomRight)
                      : null,
                  color: isSelected ? null : _kCard2,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected ? Colors.transparent
                        : hasData ? _kCyan.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.07),
                  ),
                  boxShadow: isSelected ? [BoxShadow(color: _kCyan.withValues(alpha: 0.3), blurRadius: 8)] : null,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isToday ? 'HOY' : DateFormat('EEE', 'es').format(date).toUpperCase().replaceAll('.', ''),
                          style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w700,
                              color: isSelected ? Colors.black : Colors.white.withValues(alpha: 0.4)),
                        ),
                        const SizedBox(height: 1),
                        Text(DateFormat('dd').format(date),
                            style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800,
                                color: isSelected ? Colors.black : Colors.white, height: 1.1)),
                        Text(DateFormat('MMM', 'es').format(date).replaceAll('.', ''),
                            style: GoogleFonts.inter(fontSize: 9,
                                color: isSelected ? Colors.black.withValues(alpha: 0.6) : Colors.white.withValues(alpha: 0.35))),
                      ],
                    ),
                    if (hasData && !isSelected)
                      Positioned(top: 5, right: 5,
                        child: Container(width: 5, height: 5,
                            decoration: const BoxDecoration(color: _kCyan, shape: BoxShape.circle))),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Method pills ──────────────────────────────────────────────────────────
  static const _methods = [
    ('todos', Icons.apps_rounded,      'Todos',       _kCyan),
    ('nfc',   Icons.nfc_rounded,       'NFC',         Color(0xFFFF9100)),
    ('ble',   Icons.bluetooth_rounded, 'Bluetooth',   Color(0xFF448AFF)),
    ('wifi',  Icons.wifi_rounded,      'App / Wi-Fi', _kTeal),
  ];

  Widget _buildMethodFilters() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _methods.map((m) {
            final sel   = _selectedMethod == m.$1;
            final color = m.$4;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () { setState(() => _selectedMethod = m.$1); HapticFeedback.selectionClick(); },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: sel ? color.withValues(alpha: 0.13) : _kCard2,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: sel ? color.withValues(alpha: 0.45) : Colors.white.withValues(alpha: 0.06)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(m.$2, size: 13, color: sel ? color : Colors.white.withValues(alpha: 0.3)),
                    const SizedBox(width: 5),
                    Text(m.$3,
                        style: GoogleFonts.inter(fontSize: 12,
                            fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                            color: sel ? color : Colors.white.withValues(alpha: 0.4))),
                  ]),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ─── User quick filter ─────────────────────────────────────────────────────
  Widget _buildUserFilter(List<String> users) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // "Todos los usuarios"
            _userChip(null),
            ...users.map((u) => _userChip(u)),
          ],
        ),
      ),
    );
  }

  Widget _userChip(String? user) {
    final sel = _selectedUser == user;
    final (grad, initials) = user != null ? _userStyle(user) : ([Colors.white.withValues(alpha: 0.2), Colors.white.withValues(alpha: 0.1)], '');
    final color = grad.first;
    final label = user?.split(' ').first ?? 'Todos';

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () { setState(() => _selectedUser = user); HapticFeedback.selectionClick(); },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: sel ? color.withValues(alpha: 0.12) : _kCard2,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: sel ? color.withValues(alpha: 0.4) : Colors.white.withValues(alpha: 0.06)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (user != null) ...[
              Container(
                width: 16, height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: grad),
                ),
                child: Center(child: Text(initials,
                    style: GoogleFonts.inter(fontSize: 8, fontWeight: FontWeight.w800, color: Colors.white))),
              ),
              const SizedBox(width: 6),
            ] else ...[
              Icon(Icons.people_rounded, size: 13, color: sel ? Colors.white : Colors.white.withValues(alpha: 0.35)),
              const SizedBox(width: 5),
            ],
            Text(label,
                style: GoogleFonts.inter(fontSize: 12,
                    fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                    color: sel ? color : Colors.white.withValues(alpha: 0.4))),
          ]),
        ),
      ),
    );
  }

  // ─── Result header ─────────────────────────────────────────────────────────
  Widget _buildResultHeader(int count) {
    String label;
    if (_showAll) {
      label = _selectedUser != null ? _selectedUser!.split(' ').first : 'Todos los registros';
    } else {
      final isToday = _isSameDay(_selectedDate, DateTime.now());
      label = isToday ? 'Hoy' : DateFormat("EEEE d 'de' MMMM", 'es').format(_selectedDate);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
      child: Row(
        children: [
          Text(label,
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.55))),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: _kCyan.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(20)),
            child: Text('$count acceso${count == 1 ? '' : 's'}',
                style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: _kCyan)),
          ),
        ],
      ),
    );
  }

  // ─── Activity card ─────────────────────────────────────────────────────────
  Widget _buildActivityCard(AccessRecord record) {
    final date   = record.fecha.toDate();
    final method = _resolveMethod(record.metodo);

    final (IconData mIcon, Color mColor, String mLabel) = switch (method) {
      'nfc'  => (Icons.nfc_rounded,             const Color(0xFFFF9100), 'Tarjeta NFC'),
      'ble'  => (Icons.bluetooth_rounded,        const Color(0xFF448AFF), 'Bluetooth'),
      'wifi' => (Icons.wifi_rounded,             const Color(0xFF00BFA5), 'App Remota'),
      _      => (Icons.device_unknown_rounded,   Colors.white54,          'Desconocido'),
    };

    final (List<Color> grad, String initials) = _userStyle(record.usuario);
    final timeStr = DateFormat('HH:mm').format(date);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Left color strip
                Container(width: 4,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: grad, begin: Alignment.topCenter, end: Alignment.bottomCenter))),
                // Main
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        // Avatar
                        Container(
                          width: 44, height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: grad, begin: Alignment.topLeft, end: Alignment.bottomRight),
                          ),
                          child: Center(child: Text(initials,
                              style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white))),
                        ),
                        const SizedBox(width: 12),
                        // Info
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(child: Text(record.usuario,
                                    style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                                    maxLines: 1, overflow: TextOverflow.ellipsis)),
                                Text(timeStr, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600,
                                    color: Colors.white.withValues(alpha: 0.3))),
                              ]),
                              const SizedBox(height: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: mColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: mColor.withValues(alpha: 0.22)),
                                ),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  Icon(mIcon, size: 11, color: mColor),
                                  const SizedBox(width: 5),
                                  Text(mLabel, style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: mColor)),
                                ]),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Right OK panel
                Container(
                  width: 44,
                  decoration: BoxDecoration(
                    color: _kTeal.withValues(alpha: 0.05),
                    border: Border(left: BorderSide(color: _kTeal.withValues(alpha: 0.1))),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.check_circle_outline_rounded, color: _kTeal, size: 18),
                    const SizedBox(height: 3),
                    Text('OK', style: GoogleFonts.inter(fontSize: 8, fontWeight: FontWeight.w800, color: _kTeal)),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────
  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  (List<Color>, String) _userStyle(String name) {
    final n = name.toLowerCase();
    final List<Color> grad;
    if (n.contains('jared')) {
      grad = [const Color(0xFF00E5FF), const Color(0xFF00BFA5)];
    } else if (n.contains('invitado')) {
      grad = [const Color(0xFFFF4081), const Color(0xFFFF80AB)];
    } else if (n.contains('admin')) {
      grad = [const Color(0xFF7C4DFF), const Color(0xFFB388FF)];
    } else {
      grad = [const Color(0xFFFF9100), const Color(0xFFFFC400)];
    }
    final parts = name.trim().split(RegExp(r'\s+'));
    final initials = parts.length >= 2
        ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
        : name.isNotEmpty ? name[0].toUpperCase() : '?';
    return (grad, initials);
  }

  // ─── Calendar picker ───────────────────────────────────────────────────────
  Future<void> _pickDate(List<DateTime> dbDates) async {
    final today = DateTime.now();
    int year = _selectedDate.year, month = _selectedDate.month;

    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => StatefulBuilder(builder: (ctx, setSt) {
        final first  = DateTime(year, month, 1);
        final offset = first.weekday % 7;
        final days   = DateTime(year, month + 1, 0).day;
        final total  = offset + days;

        return Dialog(
          backgroundColor: _kCard2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                _calNavBtn(Icons.chevron_left_rounded, () => setSt(() {
                  if (month == 1) { month = 12; year--; } else { month--; }
                })),
                Expanded(child: Text(
                  DateFormat('MMMM yyyy', 'es').format(first),
                  style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                  textAlign: TextAlign.center)),
                _calNavBtn(Icons.chevron_right_rounded, () => setSt(() {
                  if (month == 12) { month = 1; year++; } else { month++; }
                })),
              ]),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: ['D','L','M','X','J','V','S'].map((d) => SizedBox(width: 36,
                  child: Text(d, textAlign: TextAlign.center,
                      style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700,
                          color: _kCyan.withValues(alpha: 0.5))))).toList()),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7, mainAxisSpacing: 4, crossAxisSpacing: 4),
                itemCount: total,
                itemBuilder: (_, idx) {
                  if (idx < offset) return const SizedBox.shrink();
                  final dn   = idx - offset + 1;
                  final date = DateTime(year, month, dn);
                  final isSel  = _isSameDay(date, _selectedDate);
                  final isTod  = _isSameDay(date, today);
                  final hasRec = dbDates.any((d) => _isSameDay(d, date));
                  return GestureDetector(
                    onTap: () => Navigator.pop(ctx, date),
                    child: Container(alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: isSel ? const LinearGradient(colors: [_kCyan, _kTeal]) : null,
                        border: isTod && !isSel ? Border.all(color: _kCyan.withValues(alpha: 0.4)) : null,
                      ),
                      child: Stack(alignment: Alignment.center, children: [
                        Text('$dn', style: GoogleFonts.inter(fontSize: 13,
                            fontWeight: isSel || isTod ? FontWeight.w700 : FontWeight.w500,
                            color: isSel ? Colors.black : hasRec ? _kCyan : Colors.white.withValues(alpha: 0.7))),
                        if (hasRec && !isSel) Positioned(bottom: 3,
                          child: Container(width: 4, height: 4,
                              decoration: const BoxDecoration(color: _kTeal, shape: BoxShape.circle))),
                      ]),
                    ),
                  );
                },
              ),
            ]),
          ),
        );
      }),
    );

    if (picked != null) {
      setState(() {
        _showAll = false;
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Widget _calNavBtn(IconData icon, VoidCallback onTap) => IconButton(
    onPressed: onTap,
    icon: Icon(icon, color: Colors.white.withValues(alpha: 0.7)),
    style: IconButton.styleFrom(
      backgroundColor: Colors.white.withValues(alpha: 0.05),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );

  // ═══════════════════════════════════════════════════════════════════════════
  // ALERTS TAB
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildAlertsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection(AppConstants.alertsCollection)
          .orderBy('fecha_generacion', descending: true)
          .limit(30)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: _kCyan, strokeWidth: 2.5));
        }
        if (snapshot.hasError) {
          return _buildEmptyState(Icons.error_outline_rounded, 'Error', '${snapshot.error}', Colors.redAccent);
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return _buildEmptyState(Icons.verified_user_rounded, 'Sin alertas',
              'El sistema no ha detectado actividad sospechosa.', _kTeal);
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          itemCount: docs.length,
          itemBuilder: (_, i) => _buildAlertCard(AlertRecord.fromFirestore(docs[i])),
        );
      },
    );
  }

  Widget _buildAlertCard(AlertRecord alert) {
    final date   = alert.fecha.toDate();
    final isRead = alert.leida;
    final color  = isRead ? Colors.white.withValues(alpha: 0.25) : Colors.orangeAccent;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isRead ? _kCard : Colors.orangeAccent.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isRead ? Colors.white.withValues(alpha: 0.04) : Colors.orangeAccent.withValues(alpha: 0.2)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
          child: Icon(isRead ? Icons.notifications_none_rounded : Icons.warning_amber_rounded, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(alert.titulo,
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white))),
            if (!isRead) Container(width: 8, height: 8,
                decoration: const BoxDecoration(color: Colors.orangeAccent, shape: BoxShape.circle)),
          ]),
          if (alert.descripcion.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(alert.descripcion,
                style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withValues(alpha: 0.5), height: 1.4)),
          ],
          const SizedBox(height: 6),
          Text(DateFormat("dd MMM · HH:mm", 'es').format(date),
              style: GoogleFonts.inter(fontSize: 10, color: Colors.white.withValues(alpha: 0.3))),
        ])),
      ]),
    );
  }

  // ─── Empty state ───────────────────────────────────────────────────────────
  Widget _buildEmptyState(IconData icon, String title, String subtitle, Color color) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.07), shape: BoxShape.circle),
            child: Icon(icon, color: color.withValues(alpha: 0.5), size: 40)),
          const SizedBox(height: 18),
          Text(title, style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 6),
          Text(subtitle, textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 13, color: Colors.white.withValues(alpha: 0.35), height: 1.5)),
        ]),
      ),
    );
  }
}

// ─── Internal feed item ───────────────────────────────────────────────────────
class _FeedItem {
  final bool isHeader;
  final DateTime? date;
  final AccessRecord? record;
  const _FeedItem({required this.isHeader, this.date, this.record});
}
