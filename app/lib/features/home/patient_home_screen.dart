import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/i18n/clinical_cues.dart';
import '../../core/models/protocol_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/physio_theme.dart';
import '../../core/widgets/cartoon_coach_card.dart';

enum _PlanFilter {
  all,
  hipAndKnee,
  upperAndBack,
  balance;

  String label(AppStrings s) => switch (this) {
        _PlanFilter.all => s.filterAll,
        _PlanFilter.hipAndKnee => s.filterKneeLeg,
        _PlanFilter.upperAndBack => s.filterShoulderBack,
        _PlanFilter.balance => s.filterBalance,
      };

  bool matches(ExerciseProtocol p) {
    return switch (this) {
      _PlanFilter.all => true,
      _PlanFilter.hipAndKnee => p.protocolId == 'standing_hip_abduction' ||
          p.protocolId == 'mini_box_squat' ||
          p.protocolId == 'terminal_knee_extension',
      _PlanFilter.upperAndBack => p.protocolId == 'shoulder_abduction' ||
          p.protocolId == 'glute_bridge',
      _PlanFilter.balance => p.protocolId == 'single_leg_stance',
    };
  }
}

/// Calm, elder-friendly Today Planning screen fully localized across all 5
/// supported Indian languages, featuring Standing Hip Abduction by default.
class PatientHomeScreen extends ConsumerStatefulWidget {
  const PatientHomeScreen({
    super.key,
    required this.onStartProtocol,
    required this.onOpenDoctorCard,
    required this.onOpenAssistant,
  });

  final void Function(String protocolId) onStartProtocol;
  final VoidCallback onOpenDoctorCard;
  final VoidCallback onOpenAssistant;

  @override
  ConsumerState<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends ConsumerState<PatientHomeScreen> {
  _PlanFilter _activeFilter = _PlanFilter.all;

  /// Order Standing Hip Abduction first so the featured default exercise sits
  /// naturally at the top of the routine grid.
  List<ExerciseProtocol> _orderedProtocols() {
    final all = List<ExerciseProtocol>.from(ExerciseProtocol.allProtocols);
    all.sort((a, b) {
      if (a.protocolId == 'standing_hip_abduction') return -1;
      if (b.protocolId == 'standing_hip_abduction') return 1;
      return 0;
    });
    return all;
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final s = AppStrings.of(lang);
    final progress = ref.watch(patientProgressProvider);
    final activeProtocolId = ref.watch(activeProtocolIdProvider);
    final activeProtocol = ExerciseProtocol.byId(activeProtocolId);
    final activeRx = progress.prescriptionFor(activeProtocol.protocolId);
    final filteredProtocols = _orderedProtocols()
        .where((p) => _activeFilter.matches(p))
        .toList();

    return ColoredBox(
      color: PhysioColors.paper,
      child: LayoutBuilder(
        builder: (context, viewport) {
          final isWide = viewport.maxWidth >= 840;
          final horizontalPad = isWide ? 36.0 : 18.0;

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              isWide ? 28 : 18,
              horizontalPad,
              36,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Calm Context Subline (Greeting & Language Dropdown now sit cleanly in the Top App Bar)
                    Text(
                      s.weeklyDaySubtitle(
                        progress.adherenceDays,
                        progress.adherenceTotalDays,
                        activeRx.rehabPhaseLabel,
                        progress.clinicianName,
                      ),
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w500,
                        color: PhysioColors.slate,
                        height: 1.4,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 2. Focused Hero Card: Standing Hip Abduction default + Animated Mira
                    _FocusedTodayHero(
                      protocol: activeProtocol,
                      prescription: activeRx,
                      clinicianName: progress.clinicianName,
                      language: lang,
                      strings: s,
                      onStart: () =>
                          widget.onStartProtocol(activeProtocol.protocolId),
                      onOpenDoctorCard: widget.onOpenDoctorCard,
                    ),

                    const SizedBox(height: 26),

                    // 3. Organized Prescribed Routine Selector with Localized Category Filters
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
                              s.prescribedRoutineTitle,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              s.prescribedRoutineHint,
                              style: const TextStyle(
                                fontSize: 15,
                                color: PhysioColors.slate,
                              ),
                            ),
                          ],
                        ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final filter in _PlanFilter.values) ...[
                                _FilterChipPill(
                                  label: filter.label(s),
                                  selected: _activeFilter == filter,
                                  onTap: () =>
                                      setState(() => _activeFilter = filter),
                                ),
                                const SizedBox(width: 6),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    LayoutBuilder(
                      builder: (context, gridConstraints) {
                        final w = gridConstraints.maxWidth;
                        final columns = w >= 920 ? 3 : (w >= 580 ? 2 : 1);
                        const gap = 12.0;
                        final tileWidth = (w - gap * (columns - 1)) / columns;

                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final protocol in filteredProtocols)
                              SizedBox(
                                width: tileWidth,
                                child: _CalmProtocolTile(
                                  protocol: protocol,
                                  prescription: progress
                                      .prescriptionFor(protocol.protocolId),
                                  strings: s,
                                  isSelected:
                                      protocol.protocolId == activeProtocolId,
                                  onPreview: () {
                                    ref
                                        .read(activeProtocolIdProvider.notifier)
                                        .state = protocol.protocolId;
                                  },
                                  onStart: () {
                                    ref
                                        .read(activeProtocolIdProvider.notifier)
                                        .state = protocol.protocolId;
                                    widget.onStartProtocol(protocol.protocolId);
                                  },
                                ),
                              ),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 24),

                    // 4. Serene Weekly Rhythm & Progress Strip
                    _QuietWeeklyRhythm(
                      progress: progress,
                      strings: s,
                      onOpenDoctorCard: widget.onOpenDoctorCard,
                    ),

                    const SizedBox(height: 20),

                    // 5. Warm Ask Mira Companion Card
                    _AskMiraCard(
                      strings: s,
                      onOpenAssistant: widget.onOpenAssistant,
                    ),

                    const SizedBox(height: 18),

                    // 6. Quiet Non-Diagnostic Safety Footer
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: PhysioColors.muted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              s.medicalDisclaimer,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.45,
                                color: PhysioColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FocusedTodayHero extends StatelessWidget {
  const _FocusedTodayHero({
    required this.protocol,
    required this.prescription,
    required this.clinicianName,
    required this.language,
    required this.strings,
    required this.onStart,
    required this.onOpenDoctorCard,
  });

  final ExerciseProtocol protocol;
  final ClinicianPrescription prescription;
  final String clinicianName;
  final SupportedLanguage language;
  final AppStrings strings;
  final VoidCallback onStart;
  final VoidCallback onOpenDoctorCard;

  @override
  Widget build(BuildContext context) {
    final noteText = language == SupportedLanguage.en &&
            prescription.clinicianNote.isNotEmpty
        ? prescription.clinicianNote
        : strings.clinicianDefaultNote;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: PhysioColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: PhysioColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final split = constraints.maxWidth >= 680;

          final leftCopy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: PhysioColors.sageWash,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: PhysioColors.sageBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.spa_outlined,
                      size: 15,
                      color: PhysioColors.spruce,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        strings.upNextInPlan,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: PhysioColors.spruceDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                strings.protocolDisplayName(protocol),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                strings.protocolIndication(protocol),
                style: const TextStyle(
                  fontSize: 16,
                  color: PhysioColors.slate,
                  height: 1.42,
                ),
              ),
              const SizedBox(height: 16),

              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _InlinePillStat(
                    icon: Icons.repeat_rounded,
                    label: strings.repsSetsLabel(
                      prescription.targetReps,
                      prescription.targetSets,
                    ),
                  ),
                  _InlinePillStat(
                    icon: Icons.timer_outlined,
                    label: strings.holdLabel(prescription.holdDurationSec),
                  ),
                  _InlinePillStat(
                    icon: Icons.shield_outlined,
                    label:
                        strings.safeLimitLabel(prescription.safeRomCeilingDeg),
                    highlightTerracotta: true,
                  ),
                ],
              ),

              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.only(left: 2),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 3,
                        decoration: BoxDecoration(
                          color: PhysioColors.spruce,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.fromClinician(clinicianName),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: PhysioColors.spruceDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              noteText,
                              style: const TextStyle(
                                fontSize: 15,
                                color: PhysioColors.ink,
                                height: 1.42,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 22),

              LayoutBuilder(
                builder: (context, btnConstraints) {
                  final stack = btnConstraints.maxWidth < 450;
                  final primaryBtn = SizedBox(
                    width: stack ? double.infinity : null,
                    height: 60,
                    child: FilledButton(
                      onPressed: onStart,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 14,
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.play_arrow_rounded, size: 26),
                            const SizedBox(width: 8),
                            Text(ClinicalCues.startExerciseLabel(language)),
                          ],
                        ),
                      ),
                    ),
                  );

                  final doctorCardBtn = SizedBox(
                    width: stack ? double.infinity : null,
                    height: 58,
                    child: OutlinedButton(
                      onPressed: onOpenDoctorCard,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.description_outlined,
                              size: 20,
                              color: PhysioColors.spruce,
                            ),
                            const SizedBox(width: 8),
                            Text(strings.doctorCardButton),
                          ],
                        ),
                      ),
                    ),
                  );

                  if (stack) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        primaryBtn,
                        const SizedBox(height: 10),
                        doctorCardBtn,
                      ],
                    );
                  }
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [primaryBtn, doctorCardBtn],
                  );
                },
              ),
            ],
          );

          final coachStage = CartoonCoachCard(
            protocol: protocol,
            prescription: prescription,
            showCadencePulse: true,
            showFooterBadges: false,
          );

          if (split) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 6, child: leftCopy),
                const SizedBox(width: 24),
                Expanded(flex: 5, child: coachStage),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              coachStage,
              const SizedBox(height: 18),
              leftCopy,
            ],
          );
        },
      ),
    );
  }
}

class _InlinePillStat extends StatelessWidget {
  const _InlinePillStat({
    required this.icon,
    required this.label,
    this.highlightTerracotta = false,
  });

  final IconData icon;
  final String label;
  final bool highlightTerracotta;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: highlightTerracotta ? PhysioColors.clayWash : PhysioColors.paper,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: highlightTerracotta
              ? PhysioColors.clayBorder
              : PhysioColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: highlightTerracotta
                ? PhysioColors.terracotta
                : PhysioColors.spruce,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: PhysioTheme.telemetry(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: highlightTerracotta
                    ? PhysioColors.terracotta
                    : PhysioColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? PhysioColors.spruce : PhysioColors.white,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: selected ? PhysioColors.spruceDark : PhysioColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : PhysioColors.slate,
            ),
          ),
        ),
      ),
    );
  }
}

class _CalmProtocolTile extends StatelessWidget {
  const _CalmProtocolTile({
    required this.protocol,
    required this.prescription,
    required this.strings,
    required this.isSelected,
    required this.onPreview,
    required this.onStart,
  });

  final ExerciseProtocol protocol;
  final ClinicianPrescription prescription;
  final AppStrings strings;
  final bool isSelected;
  final VoidCallback onPreview;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected
          ? PhysioColors.sageWash.withValues(alpha: 0.45)
          : PhysioColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onPreview,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? PhysioColors.spruce : PhysioColors.border,
              width: isSelected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 72,
                height: 72,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: PhysioColors.paper,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: PhysioColors.border),
                ),
                child: Image.asset(
                  protocol.characterAssetPath,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.accessibility_new_rounded,
                    size: 32,
                    color: PhysioColors.spruce,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.protocolShortName(protocol),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: PhysioColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${prescription.targetReps} · ${strings.holdLabel(prescription.holdDurationSec)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PhysioTheme.telemetry(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: PhysioColors.spruceDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      strings.protocolFaultLabel(protocol),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: PhysioColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 46,
                height: 46,
                child: IconButton(
                  tooltip: strings.protocolShortName(protocol),
                  onPressed: onStart,
                  style: IconButton.styleFrom(
                    backgroundColor:
                        isSelected ? PhysioColors.spruce : PhysioColors.stone,
                    foregroundColor:
                        isSelected ? Colors.white : PhysioColors.spruceDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 24),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuietWeeklyRhythm extends StatelessWidget {
  const _QuietWeeklyRhythm({
    required this.progress,
    required this.strings,
    required this.onOpenDoctorCard,
  });

  final PatientProgressData progress;
  final AppStrings strings;
  final VoidCallback onOpenDoctorCard;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PhysioColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PhysioColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      strings.weeklyRhythmTitle,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: PhysioColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: PhysioColors.sageWash,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      strings.daysFraction(
                        progress.adherenceDays,
                        progress.adherenceTotalDays,
                      ),
                      style: PhysioTheme.telemetry(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: PhysioColors.spruceDark,
                      ),
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: onOpenDoctorCard,
                style: TextButton.styleFrom(
                  foregroundColor: PhysioColors.spruce,
                  textStyle: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                iconAlignment: IconAlignment.end,
                label: Text(strings.doctorReportLink),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final point in progress.sevenDayTrend)
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: point.completed
                              ? PhysioColors.spruce
                              : PhysioColors.stone,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: point.completed
                            ? const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: Colors.white,
                              )
                            : const Icon(
                                Icons.remove_rounded,
                                size: 15,
                                color: PhysioColors.muted,
                              ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        point.dayLabel,
                        style: PhysioTheme.telemetry(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: point.completed
                              ? PhysioColors.ink
                              : PhysioColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Wrap(
            spacing: 24,
            runSpacing: 10,
            alignment: WrapAlignment.spaceAround,
            children: [
              _SimpleProgressHighlight(
                value: '${progress.totalCleanReps}',
                label: strings.cleanRepsThisWeek,
              ),
              _SimpleProgressHighlight(
                value: '${progress.peakFlexionDeg.toStringAsFixed(1)}°',
                label: strings.peakBendLabel(progress.peakFlexionDeltaDeg),
              ),
              _SimpleProgressHighlight(
                value: '${progress.painVasStart} → ${progress.painVasCurrent}',
                label: strings.painEasingLabel,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SimpleProgressHighlight extends StatelessWidget {
  const _SimpleProgressHighlight({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: PhysioTheme.telemetry(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: PhysioColors.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            color: PhysioColors.slate,
          ),
        ),
      ],
    );
  }
}

class _AskMiraCard extends StatelessWidget {
  const _AskMiraCard({
    required this.strings,
    required this.onOpenAssistant,
  });

  final AppStrings strings;
  final VoidCallback onOpenAssistant;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PhysioColors.stone.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PhysioColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: PhysioColors.sageWash,
              border: Border.all(color: PhysioColors.spruce, width: 1.4),
            ),
            child: ClipOval(
              child: Transform.scale(
                scale: 1.18,
                child: Image.asset(
                  'assets/characters/coach_avatar.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.support_agent_rounded,
                    size: 26,
                    color: PhysioColors.spruce,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.askMiraBannerTitle,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: PhysioColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  strings.askMiraBannerSub,
                  style: const TextStyle(
                    fontSize: 14,
                    color: PhysioColors.slate,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 48,
            child: OutlinedButton(
              onPressed: onOpenAssistant,
              style: OutlinedButton.styleFrom(
                backgroundColor: PhysioColors.white,
                foregroundColor: PhysioColors.spruceDark,
                minimumSize: const Size(84, 48),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              child: Text(strings.askShort),
            ),
          ),
        ],
      ),
    );
  }
}
