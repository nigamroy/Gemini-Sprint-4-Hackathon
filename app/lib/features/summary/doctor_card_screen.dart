import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/models/protocol_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/physio_theme.dart';
import '../../core/widgets/language_pill_bar.dart';
import 'doctor_card_widget.dart';

/// Post-session comfort check-in (Pain VAS 0-10) and 1-tap 12 KB WhatsApp
/// Doctor Card preview & clinician handoff screen.
class DoctorCardScreen extends ConsumerStatefulWidget {
  const DoctorCardScreen({
    super.key,
    this.sessionSummary,
    required this.onReturnHome,
    required this.onOpenClinician,
  });

  final SessionTelemetrySummary? sessionSummary;
  final VoidCallback onReturnHome;
  final VoidCallback onOpenClinician;

  @override
  ConsumerState<DoctorCardScreen> createState() => _DoctorCardScreenState();
}

class _DoctorCardScreenState extends ConsumerState<DoctorCardScreen> {
  late int _painVasAfter;
  bool _savingSession = false;
  bool _sessionRecorded = false;
  bool _syncedToBackend = false;
  String? _fetchedSvg;
  bool _svgFromBackend = false;
  bool _loadingSvg = false;

  @override
  void initState() {
    super.initState();
    _painVasAfter = widget.sessionSummary?.painVasAfter ?? 2;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prefetchDoctorCardSvg();
    });
  }

  Future<void> _prefetchDoctorCardSvg() async {
    if (!mounted) return;
    setState(() => _loadingSvg = true);
    final api = ref.read(apiClientProvider);
    final remoteSvg = await api.fetchDoctorCardSvg('pat_ramesh_01');
    if (!mounted) return;
    setState(() {
      if (remoteSvg != null && remoteSvg.trim().startsWith('<svg')) {
        _fetchedSvg = remoteSvg;
        _svgFromBackend = true;
      }
      _loadingSvg = false;
    });
  }

  Future<void> _saveComfortAndLogSession() async {
    final base = widget.sessionSummary;
    if (base == null || _savingSession) return;

    setState(() => _savingSession = true);
    final updated = base.copyWith(painVasAfter: _painVasAfter);
    ref.read(latestSessionSummaryProvider.notifier).state = updated;

    var uploaded = _syncedToBackend;
    if (!_sessionRecorded) {
      uploaded = await ref
          .read(patientProgressProvider.notifier)
          .recordCompletedSession(updated);
      _sessionRecorded = true;
    }

    if (!mounted) return;
    setState(() {
      _savingSession = false;
      _syncedToBackend = uploaded;
    });

    await _prefetchDoctorCardSvg();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: PhysioColors.spruce,
        behavior: SnackBarBehavior.floating,
        content: Text(
          uploaded
              ? 'Session & Pain VAS ($_painVasAfter/10) synced · Metrics only (0 B video).'
              : 'Session & Pain VAS ($_painVasAfter/10) saved offline on device.',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  String _activeSvg(
    PatientProgressData progress,
    ClinicalSummaryData? summary,
  ) {
    if (_fetchedSvg != null && _fetchedSvg!.isNotEmpty) {
      return _fetchedSvg!;
    }
    return DoctorCardWidget.buildOfflineDoctorCardSvg(
      progress,
      summary: summary,
    );
  }

  Future<void> _shareToWhatsApp(
    PatientProgressData progress,
    ClinicalSummaryData? summary,
  ) async {
    if (widget.sessionSummary != null && !_sessionRecorded) {
      await _saveComfortAndLogSession();
    }
    final freshProgress = ref.read(patientProgressProvider);
    final shareText = DoctorCardWidget.buildWhatsAppShareText(
      freshProgress,
      summary: summary,
      latestSession: widget.sessionSummary?.copyWith(
        painVasAfter: _painVasAfter,
      ),
    );
    final waUri = Uri.parse(
      'https://wa.me/?text=${Uri.encodeComponent(shareText)}',
    );

    bool launched = false;
    try {
      launched = await launchUrl(
        waUri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      launched = false;
    }

    if (!launched) {
      await Clipboard.setData(ClipboardData(text: shareText));
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: PhysioColors.spruce,
        behavior: SnackBarBehavior.floating,
        content: Text(
          launched
              ? 'Opening WhatsApp with your 12 KB clinical Doctor Card summary.'
              : 'WhatsApp clinical summary copied — paste directly into your doctor chat.',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Future<void> _copySummary(
    PatientProgressData progress,
    ClinicalSummaryData? summary,
  ) async {
    final shareText = DoctorCardWidget.buildWhatsAppShareText(
      progress,
      summary: summary,
      latestSession: widget.sessionSummary?.copyWith(
        painVasAfter: _painVasAfter,
      ),
    );
    await Clipboard.setData(ClipboardData(text: shareText));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: PhysioColors.spruce,
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Clinician summary copied to clipboard (zero video).',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Future<void> _showSvgPreviewSheet(
    PatientProgressData progress,
    ClinicalSummaryData? summary,
  ) async {
    setState(() => _loadingSvg = true);
    final api = ref.read(apiClientProvider);
    final remoteSvg = await api.fetchDoctorCardSvg(progress.patientId);
    if (!mounted) return;
    if (remoteSvg != null && remoteSvg.trim().startsWith('<svg')) {
      _fetchedSvg = remoteSvg;
      _svgFromBackend = true;
    }
    setState(() => _loadingSvg = false);

    final svg = _activeSvg(progress, summary);
    final bytes = utf8.encode(svg).length;
    final kb = (bytes / 1024).toStringAsFixed(2);
    final underLimit = bytes <= 12288;

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: PhysioColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: PhysioColors.borderStrong,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '12 KB Vector Doctor Card (SVG)',
                          style: Theme.of(ctx).textTheme.titleLarge,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: underLimit
                              ? PhysioColors.sageWash
                              : PhysioColors.clayWash,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: underLimit
                                ? PhysioColors.sageBorder
                                : PhysioColors.clayBorder,
                          ),
                        ),
                        child: Text(
                          '$kb KB · ${underLimit ? "≤12 KB OK" : "OVER"}',
                          style: PhysioTheme.telemetry(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: underLimit
                                ? PhysioColors.spruce
                                : PhysioColors.terracotta,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _svgFromBackend
                        ? 'Generated live by FastAPI (/doctor-card.svg) · $bytes bytes · Zero video or patient photos.'
                        : 'Generated 100% offline on device · $bytes bytes · Zero video or patient photos.',
                    style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                          fontSize: 14.5,
                        ),
                  ),
                  const SizedBox(height: 14),
                  DoctorCardWidget(
                    progress: progress,
                    summary: summary,
                    compact: true,
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 160),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: PhysioColors.hudObsidian,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        svg,
                        style: PhysioTheme.telemetry(
                          fontSize: 11,
                          color: PhysioColors.hudMint,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: svg));
                            if (ctx.mounted) {
                              Navigator.of(ctx).pop();
                            }
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: PhysioColors.spruce,
                                  behavior: SnackBarBehavior.floating,
                                  content: Text(
                                    'SVG Doctor Card copied ($kb KB · zero video).',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.code_rounded),
                          label: const Text('Copy SVG Card'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _shareToWhatsApp(progress, summary);
                          },
                          icon: const Icon(Icons.share_rounded),
                          label: const Text('WhatsApp'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _vasComfortLabel(int vas) {
    if (vas <= 2) return 'Comfortable · Gentle recovery feel';
    if (vas <= 4) return 'Mild stiffness · Within expected rehab range';
    if (vas <= 6) return 'Moderate discomfort · Rest and inform physio';
    return 'High pain · Pause exercises and contact your physiotherapist';
  }

  Color _vasColor(int vas) {
    if (vas <= 3) return PhysioColors.spruce;
    if (vas <= 5) return const Color(0xFF9C5B14);
    return PhysioColors.terracotta;
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(patientProgressProvider);
    final language = ref.watch(languageProvider);
    final s = AppStrings.of(language);
    final summaryAsync = ref.watch(clinicalSummaryProvider(language));
    final summary = summaryAsync.valueOrNull;
    final svgMarkup = _activeSvg(progress, summary);
    final svgKb = (DoctorCardWidget.svgByteSize(svgMarkup) / 1024)
        .toStringAsFixed(1);

    final activeSession = widget.sessionSummary;

    return Scaffold(
      backgroundColor: PhysioColors.paper,
      appBar: AppBar(
        backgroundColor: PhysioColors.paper,
        leading: IconButton(
          tooltip: s.returnHome,
          onPressed: widget.onReturnHome,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(s.sessionSummaryHeader),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: PhysioColors.sageWash,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: PhysioColors.sageBorder),
                ),
                child: Text(
                  'SVG CARD: ~$svgKb KB · ZERO VIDEO',
                  style: PhysioTheme.telemetry(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: PhysioColors.spruce,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Language switcher & summary status row
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const LanguagePillBar(compact: true),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: PhysioColors.stone,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: PhysioColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _syncedToBackend || _svgFromBackend
                                  ? Icons.cloud_done_outlined
                                  : Icons.offline_pin_outlined,
                              size: 17,
                              color: PhysioColors.spruce,
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                _syncedToBackend || _svgFromBackend
                                    ? 'Synced · Metrics Only'
                                    : 'Offline Ready · 0 B Video Uploaded',
                                overflow: TextOverflow.ellipsis,
                                style: PhysioTheme.telemetry(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: PhysioColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // Post-session Pain Comfort Check-In (VAS 0-10)
                  if (activeSession != null) ...[
                    _buildPainCheckInCard(context, activeSession),
                    const SizedBox(height: 20),
                  ],

                  // Crisp Slide 6 Doctor Card Preview
                  DoctorCardWidget(
                    progress: progress,
                    summary: summary,
                  ),

                  const SizedBox(height: 20),

                  // Primary 1-Tap Share to WhatsApp CTA (60 dp elder target)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 62),
                      ),
                      onPressed: () => _shareToWhatsApp(progress, summary),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.send_rounded, size: 22),
                            const SizedBox(width: 8),
                            Text(s.shareOnWhatsApp),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Secondary Export & Navigation Controls
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 600;
                      final copyBtn = OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(56, 56),
                        ),
                        onPressed: () => _copySummary(progress, summary),
                        icon: const Icon(Icons.copy_rounded, size: 20),
                        label: Text(s.copySummary),
                      );
                      final svgBtn = OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(56, 56),
                        ),
                        onPressed: _loadingSvg
                            ? null
                            : () => _showSvgPreviewSheet(progress, summary),
                        icon: const Icon(Icons.article_outlined, size: 20),
                        label: Text('Preview ≤12 KB SVG ($svgKb KB)'),
                      );

                      if (wide) {
                        return Row(
                          children: [
                            Expanded(child: copyBtn),
                            const SizedBox(width: 12),
                            Expanded(child: svgBtn),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          copyBtn,
                          const SizedBox(height: 10),
                          svgBtn,
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(56, 54),
                            foregroundColor: PhysioColors.spruce,
                          ),
                          onPressed: widget.onOpenClinician,
                          icon: const Icon(Icons.medical_information_outlined),
                          label: const Text('Open Physician Console'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(56, 54),
                            foregroundColor: PhysioColors.slate,
                          ),
                          onPressed: widget.onReturnHome,
                          icon: const Icon(Icons.home_outlined),
                          label: const Text('Back to Today\'s Plan'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPainCheckInCard(
    BuildContext context,
    SessionTelemetrySummary session,
  ) {
    final protocol = ExerciseProtocol.byId(session.protocolId);
    final accent = _vasColor(_painVasAfter);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PhysioColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: session.aborted
              ? PhysioColors.clayBorder
              : PhysioColors.border,
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (session.aborted) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: PhysioColors.clayWash,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: PhysioColors.clayBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.health_and_safety_outlined,
                    color: PhysioColors.terracotta,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Session stopped safely (${session.abortReason ?? "Emergency Stop"}). '
                      'Take a calm breath and log your comfort level below.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: PhysioColors.ink,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quick Pain Comfort Check-In (VAS 0–10)',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${protocol.shortName} · ${session.cleanReps} clean reps, '
                      '${session.compensatedReps} compensated · Peak ${session.peakRomDeg.toStringAsFixed(1)}°',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 15,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _painVasAfter <= 3
                      ? PhysioColors.sageWash
                      : PhysioColors.clayWash,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _painVasAfter <= 3
                        ? PhysioColors.sageBorder
                        : PhysioColors.clayBorder,
                  ),
                ),
                child: Text(
                  '$_painVasAfter/10',
                  style: PhysioTheme.telemetry(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            _vasComfortLabel(_painVasAfter),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w600,
                  fontSize: 15.5,
                ),
          ),
          const SizedBox(height: 12),
          // Tactile elder-friendly 0..10 buttons
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var score = 0; score <= 10; score++)
                SizedBox(
                  width: 52,
                  height: 52,
                  child: Material(
                    color: _painVasAfter == score
                        ? _vasColor(score)
                        : PhysioColors.stone,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => _painVasAfter = score),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _painVasAfter == score
                                ? _vasColor(score)
                                : PhysioColors.border,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$score',
                          style: PhysioTheme.telemetry(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: _painVasAfter == score
                                ? Colors.white
                                : PhysioColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: accent,
              thumbColor: accent,
              inactiveTrackColor: PhysioColors.border,
              trackHeight: 6,
            ),
            child: Slider(
              value: _painVasAfter.toDouble(),
              min: 0,
              max: 10,
              divisions: 10,
              label: '$_painVasAfter / 10',
              onChanged: (v) => setState(() => _painVasAfter = v.round()),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _sessionRecorded
                    ? PhysioColors.spruceDark
                    : PhysioColors.spruce,
                minimumSize: const Size(double.infinity, 58),
              ),
              onPressed: _savingSession ? null : _saveComfortAndLogSession,
              icon: Icon(
                _sessionRecorded
                    ? Icons.check_circle_outline_rounded
                    : Icons.save_alt_rounded,
              ),
              label: Text(
                _savingSession
                    ? 'Saving telemetry...'
                    : _sessionRecorded
                        ? 'Comfort Rating Logged ($_painVasAfter/10) · Tap to Update'
                        : 'Save Pain Score & Update Doctor Card',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
