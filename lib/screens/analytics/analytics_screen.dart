import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/analytics_result.dart';
import '../../services/analytics_service.dart';
import 'widgets/dashboard_cards.dart';
import 'widgets/method_distribution.dart';
import 'widgets/time_activity.dart';
import 'widgets/activity_heatmap.dart';
import 'widgets/user_analysis.dart';
import 'widgets/anomaly_detection.dart';
import 'widgets/comparatives.dart';

/// Main Analytics screen with 5 tabs covering all analytics sections.
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AnalyticsService _service = AnalyticsService();

  AnalyticsResult? _result;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries = await _service.fetchAll();
      final result = _service.compute(entries);
      setState(() {
        _result = result;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildTabBar(),
            Expanded(
              child: _loading
                  ? _buildLoading()
                  : _error != null
                      ? _buildError()
                      : _result!.totalAccesos == 0
                          ? _buildEmpty()
                          : _buildTabContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 16, 0),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: kCyan.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.bar_chart_rounded, color: kCyan, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Análisis',
                    style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                Text('Estadísticas y métricas del sistema',
                    style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withValues(alpha: 0.4))),
              ],
            ),
          ),
          // Refresh button
          IconButton(
            onPressed: _loading ? null : _loadData,
            icon: AnimatedRotation(
              turns: _loading ? 1 : 0,
              duration: const Duration(milliseconds: 700),
              child: Icon(
                Icons.refresh_rounded,
                color: _loading ? Colors.white24 : kCyan,
              ),
            ),
            tooltip: 'Actualizar análisis',
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    final tabs = [
      (Icons.dashboard_rounded, 'Resumen'),
      (Icons.donut_large_rounded, 'Métodos'),
      (Icons.timeline_rounded, 'Tiempo'),
      (Icons.person_search_rounded, 'Usuarios'),
      (Icons.warning_amber_rounded, 'Anomalías'),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: kCard, borderRadius: BorderRadius.circular(14),
        ),
        child: TabBar(
          controller: _tabController,
          indicator: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelColor: kCyan,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.3),
          tabs: tabs.map((t) => Tab(
            icon: Icon(t.$1, size: 18),
            iconMargin: EdgeInsets.zero,
          )).toList(),
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    final result = _result!;

    return TabBarView(
      controller: _tabController,
      children: [
        // Tab 0: Dashboard + Comparativas
        _scrollable([
          DashboardCards(result: result),
          const SizedBox(height: 28),
          Comparatives(result: result),
          const SizedBox(height: 24),
        ]),

        // Tab 1: Método distribution
        _scrollable([
          MethodDistribution(result: result),
          const SizedBox(height: 24),
        ]),

        // Tab 2: Time activity + heatmap
        _scrollable([
          TimeActivity(result: result),
          const SizedBox(height: 28),
          ActivityHeatmap(heatmap: result.heatmap),
          const SizedBox(height: 24),
        ]),

        // Tab 3: User analysis
        _scrollable([
          UserAnalysis(result: result),
          const SizedBox(height: 24),
        ]),

        // Tab 4: Anomalies
        _scrollable([
          AnomalyDetection(result: result),
          const SizedBox(height: 24),
        ]),
      ],
    );
  }

  Widget _scrollable(List<Widget> children) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 48, height: 48,
            child: CircularProgressIndicator(color: kCyan, strokeWidth: 3),
          ),
          const SizedBox(height: 20),
          Text('Calculando análisis…',
              style: GoogleFonts.inter(fontSize: 14, color: Colors.white.withValues(alpha: 0.5))),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 36),
            ),
            const SizedBox(height: 16),
            Text('Error al cargar datos',
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 8),
            Text(_error ?? '', textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withValues(alpha: 0.4))),
            const SizedBox(height: 24),
            TextButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh_rounded, color: kCyan),
              label: Text('Reintentar', style: GoogleFonts.inter(color: kCyan, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: kCyan.withValues(alpha: 0.06),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.bar_chart_rounded, color: kCyan.withValues(alpha: 0.4), size: 44),
          ),
          const SizedBox(height: 20),
          Text('Sin datos de acceso',
              style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 8),
          Text('Los análisis aparecerán cuando haya registros en el historial.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 13, color: Colors.white.withValues(alpha: 0.4))),
        ],
      ),
    );
  }
}
