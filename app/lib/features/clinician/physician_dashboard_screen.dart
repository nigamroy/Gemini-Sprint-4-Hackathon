import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/models/protocol_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/physio_theme.dart';
import '../summary/doctor_card_widget.dart';

/// Clinician Report & Safe ROM Ceiling Console.
/// Displays 7-day progression, compensation fault breakdown, multilingual
/// Gemini/offline structured notes, and live Safe ROM Ceiling prescription controls.
class PhysicianDashboardScreen extends ConsumerStatefulWidget {
  const PhysicianDashboardScreen({super.key});

  @override
  ConsumerState<PhysicianDashboardScreen> createState() =>
      _PhysicianDashboardScreenState();
}

class _PhysicianDashboardScreenState
    extends ConsumerState<PhysicianDashboardScreen> {
  String _selectedProtocolId = 'standing_hip_abduction';
  SupportedLanguage? _summaryLangOverride;

  double _safeRomCeilingDeg = 95.0;
  int _targetReps = 12;
  int _targetSets = 3;
  double _holdDurationSec = 1.5;
  final TextEditingController _noteController = TextEditingController();

  bool _savingPrescription = false;
  bool _refreshing = false;
  bool _initializedForm = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _loadProtocolIntoForm(
    String protocolId,
    PatientProgressData progress,
  ) {
    final rx = progress.prescriptionFor(protocolId);
    final bounds = _ceilingBoundsFor(protocolId);
    _selectedProtocolId = protocolId;
    _safeRomCeilingDeg =
        rx.safeRomCeilingDeg.clamp(bounds.$1, bounds.$2).toDouble();
    _targetReps = rx.targetReps.clamp(3, 30);
    _targetSets = rx.targetSets.clamp(1, 6);
    _holdDurationSec = rx.holdDurationSec.clamp(0.5, 15.0);
    _noteController.text = rx.clinicianNote;
  }

  (double, double) _ceilingBoundsFor(String protocolId) {
    return switch (protocolId) {
      'mini_box_squat' => (60.0, 120.0),
      'terminal_knee_extension' => (170.0, 188.0),
      'shoulder_abduction' => (70.0, 165.0),
      'glute_bridge' => (165.0, 195.0),
      'standing_hip_abduction' => (25.0, 65.0),
      'single_leg_stance' => (10.0, 30.0),
      _ => (45.0, 180.0),
    };
  }

  SupportedLanguage _resolveSummaryLang(SupportedLanguage appLang) {
    final override = _summaryLangOverride;
    return override ?? appLang;
  }

  Future<void> _handleRefresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    final activeLang = _resolveSummaryLang(ref.read(languageProvider));
    await ref.read(patientProgressProvider.notifier).refresh();
    ref.invalidate(clinicalSummaryProvider(activeLang));
    if (!mounted) return;
    final progress = ref.read(patientProgressProvider);
    setState(() {
      _loadProtocolIntoForm(_selectedProtocolId, progress);
      _refreshing = false;
    });
  }

  Future<void> _savePrescription() async {
    if (_savingPrescription) return;
    setState(() => _savingPrescription = true);

    final progress = ref.read(patientProgressProvider);
    final existing = progress.prescriptionFor(_selectedProtocolId);
    final updated = existing.copyWith(
      safeRomCeilingDeg: double.parse(_safeRomCeilingDeg.toStringAsFixed(1)),
      targetReps: _targetReps,
      targetSets: _targetSets,
      holdDurationSec: double.parse(_holdDurationSec.toStringAsFixed(1)),
      clinicianNote: _noteController.text.trim(),
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );

    final synced = await ref
        .read(patientProgressProvider.notifier)
        .updatePrescription(updated);

    if (!mounted) return;
    setState(() => _savingPrescription = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: PhysioColors.spruce,
        behavior: SnackBarBehavior.floating,
        content: Text(
          synced
              ? 'Safe ROM Ceiling updated (${updated.safeRomCeilingDeg.toStringAsFixed(0)}°) — synced & active immediately in Patient HUD.'
              : 'Safe ROM Ceiling updated (${updated.safeRomCeilingDeg.toStringAsFixed(0)}°) — active immediately in Patient HUD (offline).',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(patientProgressProvider);
    final backendLive = ref.watch(backendReachableProvider);
    final appLang = ref.watch(languageProvider);
    final effectiveSummaryLang = _summaryLangOverride ?? appLang;
    final summaryAsync =
        ref.watch(clinicalSummaryProvider(effectiveSummaryLang));

    if (!_initializedForm) {
      _loadProtocolIntoForm(_selectedProtocolId, progress);
      _initializedForm = true;
    }

    final totalReps = progress.totalCleanReps + progress.totalCompensatedReps;
    final cleanPct = totalReps > 0
        ? ((progress.totalCleanReps / totalReps) * 100).round()
        : 100;

    return Scaffold(
      backgroundColor: PhysioColors.paper,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context, progress, backendLive),
                  const SizedBox(height: 20),

                  // 4-Metric KPI Strip
                  _buildKpiStrip(context, progress, cleanPct),
                  const SizedBox(height: 20),

                  // Responsive 2-Column Charts Row
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 820;
                      final leftChart = _buildRomTrendCard(context, progress);
                      final rightChart =
                          _buildFaultBreakdownCard(context, progress);
                      if (wide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: leftChart),
                            const SizedBox(width: 16),
                            Expanded(child: rightChart),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          leftChart,
                          const SizedBox(height: 16),
                          rightChart,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  // Structured Clinical Progress Note Card
                  _buildStructuredNoteCard(context, summaryAsync),
                  const SizedBox(height: 20),

                  // Safe ROM Ceiling & Prescription Controls
                  _buildPrescriptionConsoleCard(context, progress),
                  const SizedBox(height: 22),

                  // Embedded Live Doctor Card Preview
                  Text(
                    'Patient\'s Live 12 KB WhatsApp Doctor Card Preview',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Exact lightweight telemetry card generated on the patient\'s device with zero video or bedroom images.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 15,
                        ),
                  ),
                  const SizedBox(height: 12),
                  DoctorCardWidget(
                    progress: progress,
                    summary: summaryAsync.valueOrNull,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    PatientProgressData progress,
    bool backendLive,
  ) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PhysioColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PhysioColors.border),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 14,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.of(ref.watch(languageProvider))
                    .physicianConsoleTitle,
                style: textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${progress.patientName}, ${progress.patientAge}y · Post-ACL Week 4',
                    style: textTheme.titleMedium?.copyWith(
                      color: PhysioColors.ink,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: PhysioColors.stone,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: PhysioColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.medical_services_outlined,
                          size: 15,
                          color: PhysioColors.spruce,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          progress.clinicianName,
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: PhysioColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: backendLive
                      ? PhysioColors.sageWash
                      : PhysioColors.stone,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: backendLive
                        ? PhysioColors.sageBorder
                        : PhysioColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: backendLive
                            ? PhysioColors.spruce
                            : PhysioColors.slate,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      backendLive ? 'FastAPI Live' : 'Local Offline Mode',
                      style: PhysioTheme.telemetry(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: backendLive
                            ? PhysioColors.spruce
                            : PhysioColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(56, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                onPressed: _refreshing ? null : _handleRefresh,
                icon: _refreshing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: PhysioColors.spruce,
                        ),
                      )
                    : const Icon(Icons.refresh_rounded, size: 19),
                label: const Text('Refresh'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiStrip(
    BuildContext context,
    PatientProgressData progress,
    int cleanPct,
  ) {
    final cards = [
      _ClinicianKpiCard(
        label: 'WEEKLY ADHERENCE',
        value: '${progress.adherenceDays}/${progress.adherenceTotalDays} days',
        footnote: 'Consistent bedroom floor sessions',
        valueColor: PhysioColors.spruce,
      ),
      _ClinicianKpiCard(
        label: 'CLEAN REPS',
        value: '${progress.totalCleanReps}',
        footnote: '$cleanPct% clean · ${progress.totalCompensatedReps} compensated',
        valueColor: PhysioColors.ink,
      ),
      _ClinicianKpiCard(
        label: 'PEAK FLEXION ROM',
        value: '${progress.peakFlexionDeg.toStringAsFixed(1)}°',
        footnote: '+${progress.peakFlexionDeltaDeg.toStringAsFixed(1)}° vs Week 3',
        valueColor: PhysioColors.spruce,
      ),
      _ClinicianKpiCard(
        label: 'VALGUS & PAIN VAS',
        value: '${progress.valgusRatePercent}% · ${progress.painVasCurrent}/10',
        footnote:
            'Valgus ↓ from ${progress.previousValgusRatePercent}% · VAS ${progress.painVasStart}→${progress.painVasCurrent}',
        valueColor: progress.valgusRatePercent <= 12
            ? PhysioColors.spruce
            : PhysioColors.terracotta,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 860) {
          return Row(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                Expanded(child: cards[i]),
                if (i < cards.length - 1) const SizedBox(width: 12),
              ],
            ],
          );
        }
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final card in cards)
              SizedBox(
                width: constraints.maxWidth >= 460
                    ? (constraints.maxWidth - 12) / 2
                    : constraints.maxWidth,
                child: card,
              ),
          ],
        );
      },
    );
  }

  Widget _buildRomTrendCard(
    BuildContext context,
    PatientProgressData progress,
  ) {
    final pts = progress.sevenDayTrend;
    final spots = [
      for (var i = 0; i < pts.length; i++)
        FlSpot(i.toDouble(), pts[i].peakRomDeg),
    ];
    final rawMin =
        pts.isEmpty ? 70.0 : pts.map((p) => p.peakRomDeg).reduce(math.min);
    final rawMax =
        pts.isEmpty ? 95.0 : pts.map((p) => p.peakRomDeg).reduce(math.max);
    final minY = ((rawMin - 6) / 5).floor() * 5.0;
    final maxY = ((rawMax + 6) / 5).ceil() * 5.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PhysioColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PhysioColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.of(ref.watch(languageProvider)).sevenDayRomTrend,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Text(
                'L/R Asym ${progress.lrAsymmetryDeg.toStringAsFixed(1)}°',
                style: PhysioTheme.telemetry(
                  fontSize: 12,
                  color: PhysioColors.slate,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '3D IMU-deskewed peak knee flexion across home sessions (°).',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 14.5,
                ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 210,
            child: spots.isEmpty
                ? const Center(child: Text('No trend data recorded yet.'))
                : LineChart(
                    LineChartData(
                      minX: 0,
                      maxX: math.max(1, spots.length - 1).toDouble(),
                      minY: minY,
                      maxY: maxY,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 5,
                        getDrawingHorizontalLine: (_) => const FlLine(
                          color: PhysioColors.border,
                          strokeWidth: 1,
                          dashArray: [4, 4],
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            interval: 5,
                            getTitlesWidget: (value, meta) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Text(
                                '${value.toInt()}°',
                                style: PhysioTheme.telemetry(
                                  fontSize: 11,
                                  color: PhysioColors.muted,
                                  fontWeight: FontWeight.w500,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: 1,
                            getTitlesWidget: (value, meta) {
                              final idx = value.round();
                              if (idx < 0 || idx >= pts.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  pts[idx].dayLabel,
                                  style: PhysioTheme.telemetry(
                                    fontSize: 11.5,
                                    color: idx == pts.length - 1
                                        ? PhysioColors.terracotta
                                        : PhysioColors.slate,
                                    fontWeight: idx == pts.length - 1
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (_) => PhysioColors.hudObsidian,
                          tooltipRoundedRadius: 10,
                          getTooltipItems: (touched) => touched.map((s) {
                            final idx = s.x.round().clamp(0, pts.length - 1);
                            final p = pts[idx];
                            return LineTooltipItem(
                              '${p.dayLabel}: ${p.peakRomDeg.toStringAsFixed(1)}°\n${p.cleanReps} clean reps',
                              PhysioTheme.telemetry(
                                fontSize: 11.5,
                                color: PhysioColors.hudMint,
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          curveSmoothness: 0.28,
                          color: PhysioColors.spruce,
                          barWidth: 3.4,
                          isStrokeCapRound: true,
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                PhysioColors.spruce.withValues(alpha: 0.16),
                                PhysioColors.spruce.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, pct, bar, index) {
                              final isLast = index == spots.length - 1;
                              return FlDotCirclePainter(
                                radius: isLast ? 6.0 : 4.2,
                                color: isLast
                                    ? PhysioColors.terracotta
                                    : PhysioColors.spruce,
                                strokeWidth: 2.2,
                                strokeColor: PhysioColors.white,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFaultBreakdownCard(
    BuildContext context,
    PatientProgressData progress,
  ) {
    final counts = [
      progress.faultBreakdown['PAIN_ROM_LIMIT'] ?? 0,
      progress.faultBreakdown['PRIMARY_ALIGNMENT'] ?? 0,
      progress.faultBreakdown['POSTURAL_COMPENSATION'] ?? 0,
      progress.faultBreakdown['FAST_DROP'] ?? 0,
    ];
    const labels = ['Safe ROM', 'Valgus/Align', 'Trunk Lean', 'Fast Drop'];
    const colors = [
      PhysioColors.terracotta,
      Color(0xFFD66A43),
      Color(0xFFB57724),
      PhysioColors.spruce,
    ];

    final maxCount = counts.fold<int>(4, math.max);
    final maxY = ((maxCount + 3) / 4).ceil() * 4.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PhysioColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PhysioColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Compensation Fault Breakdown',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Text(
                'Priority 1 → 4',
                style: PhysioTheme.telemetry(
                  fontSize: 12,
                  color: PhysioColors.slate,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Deterministic clinical cues triggered across the last 7 days.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 14.5,
                ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 210,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                alignment: BarChartAlignment.spaceAround,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: math.max(2, (maxY / 4).roundToDouble()),
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: PhysioColors.border,
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  ),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => PhysioColors.hudObsidian,
                    tooltipRoundedRadius: 10,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        '${labels[group.x]}: ${rod.toY.toInt()} events',
                        PhysioTheme.telemetry(
                          fontSize: 12,
                          color: PhysioColors.hudMint,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      interval: math.max(2, (maxY / 4).roundToDouble()),
                      getTitlesWidget: (value, meta) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Text(
                          '${value.toInt()}',
                          style: PhysioTheme.telemetry(
                            fontSize: 11,
                            color: PhysioColors.muted,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= labels.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            labels[i],
                            style: PhysioTheme.telemetry(
                              fontSize: 11,
                              color: PhysioColors.slate,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < counts.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: counts[i].toDouble(),
                          color: colors[i],
                          width: 30,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: maxY,
                            color: PhysioColors.stone,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStructuredNoteCard(
    BuildContext context,
    AsyncValue<ClinicalSummaryData> summaryAsync,
  ) {
    final summary = summaryAsync.valueOrNull;
    final isGemini = summary?.source == 'gemini-helium';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PhysioColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PhysioColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.of(ref.watch(languageProvider))
                        .structuredProgressNote,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Generated solely from validated JSON telemetry — never raw video or pose frames.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 14.5,
                        ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isGemini ? PhysioColors.sageWash : PhysioColors.stone,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isGemini
                        ? PhysioColors.sageBorder
                        : PhysioColors.border,
                  ),
                ),
                child: Text(
                  summary?.source ?? 'loading...',
                  style: PhysioTheme.telemetry(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isGemini ? PhysioColors.spruce : PhysioColors.slate,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // 5-language preview selector
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final lang in SupportedLanguage.values)
                ChoiceChip(
                  selected: (_summaryLangOverride ?? ref.watch(languageProvider)) == lang,
                  onSelected: (_) => setState(() => _summaryLangOverride = lang),
                  selectedColor: PhysioColors.spruce,
                  backgroundColor: PhysioColors.stone,
                  labelStyle: TextStyle(
                    color: (_summaryLangOverride ?? ref.watch(languageProvider)) == lang
                        ? Colors.white
                        : PhysioColors.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: (_summaryLangOverride ?? ref.watch(languageProvider)) == lang
                          ? PhysioColors.spruce
                          : PhysioColors.border,
                    ),
                  ),
                  label: Text('${lang.shortLabel} · ${lang.fullName}'),
                ),
            ],
          ),
          const SizedBox(height: 16),
          summaryAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: LinearProgressIndicator(
                color: PhysioColors.spruce,
                backgroundColor: PhysioColors.stone,
              ),
            ),
            error: (_, __) => Text(
              'Offline clinical template active. Refresh when connected.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            data: (data) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: PhysioColors.sageWash,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: PhysioColors.sageBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PATIENT ENCOURAGEMENT (${_resolveSummaryLang(ref.watch(languageProvider)).fullName.toUpperCase()})',
                        style: PhysioTheme.telemetry(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: PhysioColors.spruce,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        data.patientEncouragement,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: PhysioColors.spruceDark,
                              fontWeight: FontWeight.w500,
                              fontSize: 16,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: PhysioColors.paper,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: PhysioColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CONCISE CLINICIAN HANDOFF NOTE',
                        style: PhysioTheme.telemetry(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: PhysioColors.slate,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        data.clinicianNote,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontSize: 15.5,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  data.safetyDisclaimer,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: PhysioColors.muted,
                        fontSize: 12.5,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrescriptionConsoleCard(
    BuildContext context,
    PatientProgressData progress,
  ) {
    final protocol = ExerciseProtocol.byId(_selectedProtocolId);
    final bounds = _ceilingBoundsFor(_selectedProtocolId);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PhysioColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PhysioColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.tune_rounded,
                color: PhysioColors.spruce,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.of(ref.watch(languageProvider))
                          .safeRomCeilingControls,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      'Changes enforce Priority 1 pain/graft ceilings immediately in the Patient Floor HUD.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 14.5,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // All 6 locked protocol chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in ExerciseProtocol.allProtocols)
                ChoiceChip(
                  selected: p.protocolId == _selectedProtocolId,
                  onSelected: (_) {
                    setState(() {
                      _loadProtocolIntoForm(p.protocolId, progress);
                    });
                  },
                  selectedColor: PhysioColors.spruce,
                  backgroundColor: PhysioColors.stone,
                  labelStyle: TextStyle(
                    color: p.protocolId == _selectedProtocolId
                        ? Colors.white
                        : PhysioColors.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: p.protocolId == _selectedProtocolId
                          ? PhysioColors.spruce
                          : PhysioColors.border,
                    ),
                  ),
                  label: Text(
                    AppStrings.of(ref.watch(languageProvider))
                        .protocolShortName(p),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 16),

          // Selected Protocol Clinical Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: PhysioColors.paper,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: PhysioColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.of(ref.watch(languageProvider))
                            .protocolDisplayName(protocol),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${protocol.indication} · Target ROM '
                        '${protocol.targetRomMinDeg.toStringAsFixed(0)}°–${protocol.targetRomMaxDeg.toStringAsFixed(0)}°',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontSize: 14,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: PhysioColors.clayWash,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: PhysioColors.clayBorder),
                  ),
                  child: Text(
                    'CEILING ${_safeRomCeilingDeg.toStringAsFixed(0)}°',
                    style: PhysioTheme.telemetry(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: PhysioColors.terracotta,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Safe ROM Ceiling Slider + Steppers
          Row(
            children: [
              Expanded(
                child: Text(
                  'Safe ROM Ceiling (Priority 1 Alert Limit)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                      ),
                ),
              ),
              _MiniStepButton(
                icon: Icons.remove_rounded,
                tooltip: 'Decrease ceiling 1°',
                onTap: () => setState(() {
                  _safeRomCeilingDeg =
                      (_safeRomCeilingDeg - 1.0).clamp(bounds.$1, bounds.$2);
                }),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  '${_safeRomCeilingDeg.toStringAsFixed(0)}°',
                  style: PhysioTheme.telemetry(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: PhysioColors.terracotta,
                  ),
                ),
              ),
              _MiniStepButton(
                icon: Icons.add_rounded,
                tooltip: 'Increase ceiling 1°',
                onTap: () => setState(() {
                  _safeRomCeilingDeg =
                      (_safeRomCeilingDeg + 1.0).clamp(bounds.$1, bounds.$2);
                }),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: PhysioColors.terracotta,
              thumbColor: PhysioColors.terracotta,
              inactiveTrackColor: PhysioColors.clayWash,
              trackHeight: 6,
            ),
            child: Slider(
              value: _safeRomCeilingDeg,
              min: bounds.$1,
              max: bounds.$2,
              divisions: (bounds.$2 - bounds.$1).round(),
              label: '${_safeRomCeilingDeg.toStringAsFixed(0)}°',
              onChanged: (v) =>
                  setState(() => _safeRomCeilingDeg = v.roundToDouble()),
            ),
          ),

          const SizedBox(height: 12),

          // Reps, Sets, and Hold Duration Steppers
          LayoutBuilder(
            builder: (context, constraints) {
              final repsTile = _StepperControlTile(
                label: 'TARGET REPS',
                valueText: '$_targetReps',
                onDecrement: () => setState(
                  () => _targetReps = (_targetReps - 1).clamp(3, 30),
                ),
                onIncrement: () => setState(
                  () => _targetReps = (_targetReps + 1).clamp(3, 30),
                ),
              );
              final setsTile = _StepperControlTile(
                label: 'TARGET SETS',
                valueText: '$_targetSets',
                onDecrement: () => setState(
                  () => _targetSets = (_targetSets - 1).clamp(1, 6),
                ),
                onIncrement: () => setState(
                  () => _targetSets = (_targetSets + 1).clamp(1, 6),
                ),
              );
              final holdTile = _StepperControlTile(
                label: 'HOLD DURATION',
                valueText: '${_holdDurationSec.toStringAsFixed(1)}s',
                onDecrement: () => setState(
                  () => _holdDurationSec =
                      ((_holdDurationSec - 0.5) * 10).round() / 10.0 < 0.5
                          ? 0.5
                          : ((_holdDurationSec - 0.5) * 10).round() / 10.0,
                ),
                onIncrement: () => setState(
                  () => _holdDurationSec =
                      ((_holdDurationSec + 0.5) * 10).round() / 10.0 > 15.0
                          ? 15.0
                          : ((_holdDurationSec + 0.5) * 10).round() / 10.0,
                ),
              );

              if (constraints.maxWidth >= 680) {
                return Row(
                  children: [
                    Expanded(child: repsTile),
                    const SizedBox(width: 12),
                    Expanded(child: setsTile),
                    const SizedBox(width: 12),
                    Expanded(child: holdTile),
                  ],
                );
              }
              return Column(
                children: [
                  repsTile,
                  const SizedBox(height: 10),
                  setsTile,
                  const SizedBox(height: 10),
                  holdTile,
                ],
              );
            },
          ),

          const SizedBox(height: 16),

          // Clinician Note Field
          Text(
            'Clinician Guidance Note',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 15.5,
                ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _noteController,
            maxLines: 2,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontSize: 15.5,
                ),
            decoration: const InputDecoration(
              hintText:
                  'e.g., Focus on smooth tempo; keep knee aligned over 2nd toe.',
            ),
          ),

          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 60),
              ),
              onPressed: _savingPrescription ? null : _savePrescription,
              icon: _savingPrescription
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.verified_user_outlined, size: 22),
              label: Text(
                _savingPrescription
                    ? '...'
                    : '${AppStrings.of(ref.watch(languageProvider)).saveSafeCeiling} (${_safeRomCeilingDeg.toStringAsFixed(0)}°)',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClinicianKpiCard extends StatelessWidget {
  const _ClinicianKpiCard({
    required this.label,
    required this.value,
    required this.footnote,
    required this.valueColor,
  });

  final String label;
  final String value;
  final String footnote;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PhysioColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PhysioColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: PhysioTheme.telemetry(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: PhysioColors.slate,
              letterSpacing: 0.35,
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: PhysioTheme.telemetry(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            footnote,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: PhysioColors.slate,
                  fontSize: 13,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _MiniStepButton extends StatelessWidget {
  const _MiniStepButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: PhysioColors.stone,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: PhysioColors.border),
            ),
            child: Icon(icon, size: 22, color: PhysioColors.ink),
          ),
        ),
      ),
    );
  }
}

class _StepperControlTile extends StatelessWidget {
  const _StepperControlTile({
    required this.label,
    required this.valueText,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String label;
  final String valueText;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: PhysioColors.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PhysioColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: PhysioTheme.telemetry(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: PhysioColors.slate,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MiniStepButton(
                icon: Icons.remove_rounded,
                tooltip: 'Decrease $label',
                onTap: onDecrement,
              ),
              Text(
                valueText,
                style: PhysioTheme.telemetry(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: PhysioColors.ink,
                ),
              ),
              _MiniStepButton(
                icon: Icons.add_rounded,
                tooltip: 'Increase $label',
                onTap: onIncrement,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
