import 'dart:convert';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/models/protocol_models.dart';
import '../../core/theme/physio_theme.dart';

/// Reusable crisp clinical Doctor Card matching PPT Slide 6 verbatim.
/// Strictly zero patient imagery — structured telemetry & 7-day trend only.
class DoctorCardWidget extends StatelessWidget {
  const DoctorCardWidget({
    super.key,
    required this.progress,
    this.summary,
    this.compact = false,
  });

  final PatientProgressData progress;
  final ClinicalSummaryData? summary;
  final bool compact;

  /// Formats a concise, privacy-safe WhatsApp text handoff message (zero video).
  static String buildWhatsAppShareText(
    PatientProgressData progress, {
    ClinicalSummaryData? summary,
    SessionTelemetrySummary? latestSession,
  }) {
    final trendLine = progress.sevenDayTrend
        .map((p) => '${p.dayLabel}:${p.peakRomDeg.toStringAsFixed(0)}°')
        .join(' → ');
    final note = summary?.clinicianNote.isNotEmpty == true
        ? summary!.clinicianNote
        : 'Clean reps: ${progress.totalCleanReps} (${progress.totalCompensatedReps} compensated). Peak flexion ${progress.peakFlexionDeg.toStringAsFixed(1)}° (+${progress.peakFlexionDeltaDeg.toStringAsFixed(1)}° vs Wk 3); valgus ${progress.valgusRatePercent}% (down from ${progress.previousValgusRatePercent}%).';
    final latestLine = latestSession != null
        ? '\nLatest Session (${ExerciseProtocol.byId(latestSession.protocolId).shortName}): '
            '${latestSession.cleanReps}/${latestSession.targetReps} clean reps · '
            'Peak ${latestSession.peakRomDeg.toStringAsFixed(1)}° · '
            'IMU Tilt +${latestSession.imuPitchDeg.toStringAsFixed(1)}°'
        : '';

    return [
      'PHYSIOMIRROR · 12 KB WHATSAPP DOCTOR CARD',
      'Patient: ${progress.patientName} (${progress.patientAge}y) · ${progress.clinicianName}',
      'Phase: ${progress.rehabPhaseLabel}',
      'Adherence: ${progress.adherenceDays}/${progress.adherenceTotalDays} Days',
      'Clean Reps: ${progress.totalCleanReps} (${progress.totalCompensatedReps} compensated)',
      'Peak Flexion: ${progress.peakFlexionDeg.toStringAsFixed(1)}° (+${progress.peakFlexionDeltaDeg.toStringAsFixed(1)}° vs Wk 3)',
      'Valgus Rate: ${progress.valgusRatePercent}% (down from ${progress.previousValgusRatePercent}%)',
      'L/R Asymmetry: ${progress.lrAsymmetryDeg.toStringAsFixed(1)}° · Pain VAS: ${progress.painVasStart}/10 → ${progress.painVasCurrent}/10',
      '7-Day Peak Trend: $trendLine$latestLine',
      'Clinician Note: $note',
      'Privacy: Zero video attached (structured metrics only).',
      'Note: Adherence & form guidance aid for clinician-prescribed physiotherapy. Not a diagnostic device.',
    ].join('\n');
  }

  /// Generates a self-contained, crisp <= 12 KB vector SVG Doctor Card offline
  /// so 100% Airplane Mode exports work identically to the FastAPI SVG route.
  static String buildOfflineDoctorCardSvg(
    PatientProgressData progress, {
    ClinicalSummaryData? summary,
  }) {
    final pts = progress.sevenDayTrend;
    const chartLeft = 48.0;
    const chartRight = 556.0;
    const chartTop = 236.0;
    const chartBottom = 330.0;

    final values = pts.map((e) => e.peakRomDeg).toList();
    final minVal = values.isEmpty ? 70.0 : math.min(70.0, values.reduce(math.min) - 4);
    final maxVal = values.isEmpty ? 95.0 : math.max(95.0, values.reduce(math.max) + 4);
    final span = math.max(10.0, maxVal - minVal);

    final coordBuffer = StringBuffer();
    final dotsBuffer = StringBuffer();
    final xLabelsBuffer = StringBuffer();

    for (var i = 0; i < pts.length; i++) {
      final fracX = pts.length <= 1 ? 0.5 : i / (pts.length - 1);
      final x = chartLeft + fracX * (chartRight - chartLeft);
      final normY = (pts[i].peakRomDeg - minVal) / span;
      final y = chartBottom - normY * (chartBottom - chartTop);
      if (i > 0) coordBuffer.write(' ');
      coordBuffer.write('${x.toStringAsFixed(1)},${y.toStringAsFixed(1)}');

      final isLast = i == pts.length - 1;
      final fill = isLast ? '#C84B24' : '#11644D';
      final r = isLast ? '5.5' : '3.8';
      dotsBuffer.writeln(
        '  <circle cx="${x.toStringAsFixed(1)}" cy="${y.toStringAsFixed(1)}" r="$r" fill="$fill" stroke="#FFFFFF" stroke-width="2"/>',
      );
      xLabelsBuffer.writeln(
        '  <text x="${x.toStringAsFixed(1)}" y="348" text-anchor="middle" font-family="monospace" font-size="10" fill="#5E5B54">${_xmlEscape(pts[i].dayLabel)}</text>',
      );
    }

    final noteText = _xmlEscape(
      _truncate(
        summary?.clinicianNote.isNotEmpty == true
            ? summary!.clinicianNote
            : 'Peak flexion ${progress.peakFlexionDeg.toStringAsFixed(1)}° (+${progress.peakFlexionDeltaDeg.toStringAsFixed(1)}°). Valgus down ${progress.previousValgusRatePercent}% to ${progress.valgusRatePercent}%.',
        125,
      ),
    );
    final noteSource = summary?.source == 'gemini-helium'
        ? 'Gemini Note Included'
        : 'Offline Note Included';

    return '''<svg xmlns="http://www.w3.org/2000/svg" width="600" height="450" viewBox="0 0 600 450">
  <rect width="600" height="450" rx="18" fill="#FAF9F5" stroke="#E5E0D5" stroke-width="1.5"/>
  <rect x="20" y="20" width="560" height="410" rx="14" fill="#FFFFFF" stroke="#E5E0D5" stroke-width="1"/>
  <circle cx="42" cy="44" r="5" fill="#11644D"/>
  <text x="55" y="48" font-family="monospace" font-size="11" font-weight="700" fill="#5E5B54">PHYSIOMIRROR · 12 KB WHATSAPP DOCTOR CARD</text>
  <rect x="470" y="32" width="90" height="24" rx="12" fill="#E8F3EE" stroke="#C5E0D3"/>
  <text x="515" y="48" text-anchor="middle" font-family="monospace" font-size="11" font-weight="700" fill="#11644D">${progress.adherenceDays}/${progress.adherenceTotalDays} DAYS</text>
  <text x="36" y="74" font-family="sans-serif" font-size="15" font-weight="700" fill="#181817">${_xmlEscape(_truncate(progress.rehabPhaseLabel, 58))}</text>
  <text x="36" y="92" font-family="sans-serif" font-size="12" fill="#5E5B54">${_xmlEscape(progress.patientName)}, ${progress.patientAge}y · ${_xmlEscape(progress.clinicianName)}</text>
  <rect x="36" y="108" width="166" height="82" rx="12" fill="#FAF9F5" stroke="#E5E0D5"/>
  <text x="50" y="128" font-family="monospace" font-size="10" font-weight="700" fill="#5E5B54">CLEAN REPS</text>
  <text x="50" y="160" font-family="monospace" font-size="26" font-weight="700" fill="#181817">${progress.totalCleanReps}</text>
  <text x="50" y="178" font-family="sans-serif" font-size="11" fill="#5E5B54">${progress.totalCompensatedReps} compensated</text>
  <rect x="216" y="108" width="168" height="82" rx="12" fill="#FAF9F5" stroke="#E5E0D5"/>
  <text x="230" y="128" font-family="monospace" font-size="10" font-weight="700" fill="#5E5B54">PEAK FLEXION</text>
  <text x="230" y="160" font-family="monospace" font-size="26" font-weight="700" fill="#11644D">${progress.peakFlexionDeg.toStringAsFixed(1)}°</text>
  <text x="230" y="178" font-family="sans-serif" font-size="11" fill="#11644D">+${progress.peakFlexionDeltaDeg.toStringAsFixed(1)}° vs Wk 3</text>
  <rect x="398" y="108" width="164" height="82" rx="12" fill="#FAF9F5" stroke="#E5E0D5"/>
  <text x="412" y="128" font-family="monospace" font-size="10" font-weight="700" fill="#5E5B54">VALGUS RATE</text>
  <text x="412" y="160" font-family="monospace" font-size="26" font-weight="700" fill="#C84B24">${progress.valgusRatePercent}%</text>
  <text x="412" y="178" font-family="sans-serif" font-size="11" fill="#5E5B54">down from ${progress.previousValgusRatePercent}%</text>
  <rect x="36" y="204" width="526" height="154" rx="12" fill="#FAF9F5" stroke="#E5E0D5"/>
  <text x="50" y="224" font-family="monospace" font-size="10" font-weight="700" fill="#5E5B54">7-DAY PEAK KNEE FLEXION TREND (DEG)</text>
  <line x1="48" y1="252" x2="556" y2="252" stroke="#E5E0D5" stroke-dasharray="4,4"/>
  <line x1="48" y1="312" x2="556" y2="312" stroke="#E5E0D5" stroke-dasharray="4,4"/>
  <polyline fill="none" stroke="#11644D" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" points="${coordBuffer.toString()}"/>
${dotsBuffer.toString()}${xLabelsBuffer.toString()}  <text x="36" y="382" font-family="monospace" font-size="11" fill="#181817">L/R Asymmetry: ${progress.lrAsymmetryDeg.toStringAsFixed(1)}°  |  Pain VAS: ${progress.painVasStart}/10 -> ${progress.painVasCurrent}/10  |  $noteSource</text>
  <text x="36" y="402" font-family="sans-serif" font-size="11" fill="#5E5B54">$noteText</text>
  <text x="36" y="420" font-family="sans-serif" font-size="9.5" fill="#837F76">Zero video attached · Adherence &amp; form guidance aid for clinician-prescribed physiotherapy. Not diagnostic.</text>
</svg>''';
  }

  static int svgByteSize(String svg) => utf8.encode(svg).length;

  static String _xmlEscape(String input) => input
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  static String _truncate(String input, int maxChars) {
    if (input.length <= maxChars) return input;
    return '${input.substring(0, maxChars - 1)}…';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasGeminiNote = summary?.source == 'gemini-helium';
    final clinicianSummaryText = summary?.clinicianNote.isNotEmpty == true
        ? summary!.clinicianNote
        : 'Week 4 progress: ${progress.totalCleanReps} clean reps (${progress.totalCompensatedReps} compensated). '
            'Peak flexion reached ${progress.peakFlexionDeg.toStringAsFixed(1)}° (+${progress.peakFlexionDeltaDeg.toStringAsFixed(1)}° vs Wk 3); '
            'valgus rate dropped from ${progress.previousValgusRatePercent}% to ${progress.valgusRatePercent}%. '
            'Pain VAS improved ${progress.painVasStart}/10 → ${progress.painVasCurrent}/10.';

    return Container(
      decoration: BoxDecoration(
        color: PhysioColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PhysioColors.border, width: 1.2),
      ),
      padding: EdgeInsets.all(compact ? 16 : 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: PhysioColors.spruce,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'PHYSIOMIRROR · 12 KB WHATSAPP DOCTOR CARD',
                            style: PhysioTheme.telemetry(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: PhysioColors.slate,
                              letterSpacing: 0.4,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      progress.rehabPhaseLabel,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: PhysioColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${progress.patientName}, ${progress.patientAge}y · ${progress.clinicianName}',
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        color: PhysioColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: PhysioColors.sageWash,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: PhysioColors.sageBorder),
                ),
                child: Text(
                  '${progress.adherenceDays}/${progress.adherenceTotalDays} DAYS',
                  style: PhysioTheme.telemetry(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: PhysioColors.spruce,
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: compact ? 14 : 18),

          // 3-Tile Metrics Strip
          LayoutBuilder(
            builder: (context, constraints) {
              final stackTiles = constraints.maxWidth < 340;
              final tiles = [
                _DoctorMetricTile(
                  label: 'CLEAN REPS',
                  value: '${progress.totalCleanReps}',
                  subtitle: '${progress.totalCompensatedReps} compensated',
                  valueColor: PhysioColors.ink,
                ),
                _DoctorMetricTile(
                  label: 'PEAK FLEXION',
                  value: '${progress.peakFlexionDeg.toStringAsFixed(1)}°',
                  subtitle:
                      '+${progress.peakFlexionDeltaDeg.toStringAsFixed(1)}° vs Wk 3',
                  valueColor: PhysioColors.spruce,
                  subtitleColor: PhysioColors.spruce,
                ),
                _DoctorMetricTile(
                  label: 'VALGUS RATE',
                  value: '${progress.valgusRatePercent}%',
                  subtitle: 'down from ${progress.previousValgusRatePercent}%',
                  valueColor: progress.valgusRatePercent <= 12
                      ? PhysioColors.spruce
                      : PhysioColors.terracotta,
                ),
              ];

              if (stackTiles) {
                return Column(
                  children: [
                    for (var i = 0; i < tiles.length; i++) ...[
                      tiles[i],
                      if (i < tiles.length - 1) const SizedBox(height: 8),
                    ],
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: tiles[0]),
                  const SizedBox(width: 10),
                  Expanded(child: tiles[1]),
                  const SizedBox(width: 10),
                  Expanded(child: tiles[2]),
                ],
              );
            },
          ),

          SizedBox(height: compact ? 14 : 18),

          // 7-Day Peak Knee Flexion Trend Chart
          _SevenDayRomTrendChart(
            points: progress.sevenDayTrend,
            height: compact ? 138 : 164,
          ),

          SizedBox(height: compact ? 14 : 16),

          // Footer Telemetry Row
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _TelemetryChip(
                icon: Icons.balance_rounded,
                label:
                    'L/R Asymmetry: ${progress.lrAsymmetryDeg.toStringAsFixed(1)}°',
              ),
              _TelemetryChip(
                icon: Icons.healing_outlined,
                label:
                    'Pain VAS: ${progress.painVasStart}/10 → ${progress.painVasCurrent}/10',
                highlighted: progress.painVasCurrent <= progress.painVasStart,
              ),
              _TelemetryChip(
                icon: hasGeminiNote
                    ? Icons.auto_awesome_outlined
                    : Icons.verified_outlined,
                label: hasGeminiNote
                    ? 'Gemini Note Included'
                    : 'Gemini / Offline Note Included',
                highlighted: true,
              ),
            ],
          ),

          if (summary != null &&
              summary!.patientEncouragement.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: PhysioColors.sageWash,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: PhysioColors.sageBorder),
              ),
              child: Text(
                summary!.patientEncouragement,
                style: textTheme.bodyMedium?.copyWith(
                  color: PhysioColors.spruceDark,
                  fontSize: 15.5,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: PhysioColors.paper,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: PhysioColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CLINICIAN PROGRESS NOTE',
                  style: PhysioTheme.telemetry(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: PhysioColors.slate,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  clinicianSummaryText,
                  style: textTheme.bodyMedium?.copyWith(
                    color: PhysioColors.ink,
                    fontSize: 14.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Zero-video privacy & non-diagnostic clinical boundary disclaimer
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.shield_outlined,
                  size: 16,
                  color: PhysioColors.spruce,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Zero video attached · Structured telemetry only. '
                  'Adherence & form guidance aid for clinician-prescribed physiotherapy. '
                  'Not a diagnostic or medical prescription device.',
                  style: textTheme.bodySmall?.copyWith(
                    color: PhysioColors.muted,
                    fontSize: 12.5,
                    height: 1.38,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DoctorMetricTile extends StatelessWidget {
  const _DoctorMetricTile({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.valueColor,
    this.subtitleColor,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color valueColor;
  final Color? subtitleColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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
              letterSpacing: 0.35,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: PhysioTheme.telemetry(
                fontSize: 27,
                fontWeight: FontWeight.w700,
                color: valueColor,
                height: 1.05,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12.5,
                  color: subtitleColor ?? PhysioColors.slate,
                  fontWeight: FontWeight.w500,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SevenDayRomTrendChart extends StatelessWidget {
  const _SevenDayRomTrendChart({
    required this.points,
    required this.height,
  });

  final List<DailyRomPoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox.shrink();
    }

    final spots = <FlSpot>[
      for (var i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].peakRomDeg),
    ];

    final rawMin = points.map((p) => p.peakRomDeg).reduce(math.min);
    final rawMax = points.map((p) => p.peakRomDeg).reduce(math.max);
    final bool useStandardKneeScale = rawMin >= 70.0 && rawMax <= 96.0;
    final double minY =
        useStandardKneeScale ? 70.0 : ((rawMin - 6) / 5).floor() * 5.0;
    final double maxY =
        useStandardKneeScale ? 96.0 : ((rawMax + 6) / 5).ceil() * 5.0;
    final double yInterval = useStandardKneeScale ? 15.0 : math.max(5.0, ((maxY - minY) / 3).roundToDouble());
    final latestPoint = points.last;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 16, 12),
      decoration: BoxDecoration(
        color: PhysioColors.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PhysioColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '7-DAY PEAK KNEE FLEXION TREND (DEG)',
                  style: PhysioTheme.telemetry(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: PhysioColors.slate,
                    letterSpacing: 0.35,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: PhysioColors.clayWash,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: PhysioColors.clayBorder),
                ),
                child: Text(
                  '${latestPoint.dayLabel}: ${latestPoint.peakRomDeg.toStringAsFixed(1)}°',
                  style: PhysioTheme.telemetry(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: PhysioColors.terracotta,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: height,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: math.max(1, points.length - 1).toDouble(),
                minY: minY,
                maxY: maxY,
                clipData: const FlClipData.none(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: yInterval,
                  checkToShowHorizontalLine: (value) {
                    if (useStandardKneeScale) {
                      return (value - 75.0).abs() < 0.1 ||
                          (value - 90.0).abs() < 0.1;
                    }
                    return true;
                  },
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: PhysioColors.borderStrong,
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
                      reservedSize: 38,
                      interval: useStandardKneeScale ? 5.0 : yInterval,
                      getTitlesWidget: (value, meta) {
                        if (useStandardKneeScale &&
                            (value - 75.0).abs() > 0.1 &&
                            (value - 90.0).abs() > 0.1) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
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
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final idx = value.round();
                        if (idx < 0 || idx >= points.length) {
                          return const SizedBox.shrink();
                        }
                        final isLatest = idx == points.length - 1;
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            points[idx].dayLabel,
                            style: PhysioTheme.telemetry(
                              fontSize: 11,
                              fontWeight:
                                  isLatest ? FontWeight.w700 : FontWeight.w500,
                              color: isLatest
                                  ? PhysioColors.terracotta
                                  : PhysioColors.slate,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  handleBuiltInTouches: true,
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => PhysioColors.hudObsidian,
                    tooltipRoundedRadius: 10,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final idx = spot.x.round().clamp(0, points.length - 1);
                        final pt = points[idx];
                        return LineTooltipItem(
                          '${pt.dayLabel} · ${pt.peakRomDeg.toStringAsFixed(1)}°\n'
                          '${pt.completed ? "${pt.cleanReps} clean reps" : "Rest day"}',
                          PhysioTheme.telemetry(
                            fontSize: 11.5,
                            color: PhysioColors.hudMint,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: 0.28,
                    color: PhysioColors.spruce,
                    barWidth: 3.2,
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
                      getDotPainter: (spot, percent, barData, index) {
                        final isLatest = index == spots.length - 1;
                        final isCompleted = index < points.length
                            ? points[index].completed
                            : true;
                        if (isLatest) {
                          return FlDotCirclePainter(
                            radius: 6.0,
                            color: PhysioColors.terracotta,
                            strokeWidth: 2.5,
                            strokeColor: PhysioColors.white,
                          );
                        }
                        return FlDotCirclePainter(
                          radius: 4.0,
                          color: isCompleted
                              ? PhysioColors.spruce
                              : PhysioColors.muted,
                          strokeWidth: 2.0,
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
}

class _TelemetryChip extends StatelessWidget {
  const _TelemetryChip({
    required this.icon,
    required this.label,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: highlighted ? PhysioColors.sageWash : PhysioColors.stone,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlighted ? PhysioColors.sageBorder : PhysioColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: highlighted ? PhysioColors.spruce : PhysioColors.slate,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: PhysioTheme.telemetry(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: highlighted ? PhysioColors.spruceDark : PhysioColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
