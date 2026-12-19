import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../i18n/app_strings.dart';
import '../models/protocol_models.dart';
import '../providers/app_providers.dart';
import '../theme/physio_theme.dart';
import 'animated_mira_coach.dart';

/// Bespoke Warm Clinical Atelier coach stage featuring Coach Mira actively
/// performing each prescribed exercise in 60 FPS cartoon motion, localized in
/// all 5 Indian languages with Play/Pause and Still artwork toggle.
class CartoonCoachCard extends ConsumerStatefulWidget {
  const CartoonCoachCard({
    super.key,
    required this.protocol,
    this.prescription,
    this.compact = false,
    this.showCadencePulse = true,
    this.showFooterBadges = true,
  });

  final ExerciseProtocol protocol;
  final ClinicianPrescription? prescription;
  final bool compact;
  final bool showCadencePulse;
  final bool showFooterBadges;

  @override
  ConsumerState<CartoonCoachCard> createState() => _CartoonCoachCardState();
}

class _CartoonCoachCardState extends ConsumerState<CartoonCoachCard> {
  late bool _playing;
  bool _showStillArtwork = false;

  @override
  void initState() {
    super.initState();
    _playing = widget.showCadencePulse;
  }

  @override
  void didUpdateWidget(covariant CartoonCoachCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.protocol.protocolId != widget.protocol.protocolId) {
      _playing = widget.showCadencePulse;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final s = AppStrings.of(lang);

    final minRom =
        widget.prescription?.targetRomMinDeg ?? widget.protocol.targetRomMinDeg;
    final maxRom =
        widget.prescription?.targetRomMaxDeg ?? widget.protocol.targetRomMaxDeg;
    final ceiling = widget.prescription?.safeRomCeilingDeg ??
        widget.protocol.defaultSafeRomCeilingDeg;
    final holdSec =
        widget.prescription?.holdDurationSec ?? widget.protocol.holdDurationSec;

    final romBandLabel =
        '${minRom.toStringAsFixed(0)}°–${maxRom.toStringAsFixed(0)}°';
    final holdLabel = s.holdLabel(holdSec);
    final ceilingLabel = s.safeLimitLabel(ceiling);

    return Container(
      decoration: BoxDecoration(
        color: PhysioColors.paper,
        borderRadius: BorderRadius.circular(widget.compact ? 16 : 20),
        border: Border.all(color: PhysioColors.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              widget.compact ? 12 : 14,
              widget.compact ? 8 : 10,
              widget.compact ? 10 : 12,
              0,
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _playing && !_showStillArtwork
                        ? PhysioColors.spruce
                        : PhysioColors.muted,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    _showStillArtwork ? s.miraFormPose : s.miraLiveDemo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: widget.compact ? 13 : 14,
                      fontWeight: FontWeight.w600,
                      color: PhysioColors.spruceDark,
                    ),
                  ),
                ),
                if (!_showStillArtwork)
                  IconButton(
                    tooltip: _playing ? 'Pause' : 'Play',
                    onPressed: () => setState(() => _playing = !_playing),
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      _playing
                          ? Icons.pause_circle_outline_rounded
                          : Icons.play_circle_outline_rounded,
                      size: 21,
                      color: PhysioColors.spruce,
                    ),
                  ),
                TextButton(
                  onPressed: () =>
                      setState(() => _showStillArtwork = !_showStillArtwork),
                  style: TextButton.styleFrom(
                    foregroundColor: PhysioColors.slate,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Text(
                      _showStillArtwork ? s.animateToggle : s.stillToggle),
                ),
              ],
            ),
          ),

          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 8 : 12,
              vertical: widget.compact ? 4 : 6,
            ),
            child: SizedBox(
              height: widget.compact ? 168 : 254,
              child: _showStillArtwork
                  ? Image.asset(
                      widget.protocol.characterAssetPath,
                      fit: BoxFit.contain,
                      semanticLabel: s.protocolDisplayName(widget.protocol),
                      errorBuilder: (_, __, ___) => AnimatedMiraCoach(
                        protocol: widget.protocol,
                        playing: false,
                        compact: widget.compact,
                        holdSecondsOverride: holdSec,
                        language: lang,
                      ),
                    )
                  : AnimatedMiraCoach(
                      protocol: widget.protocol,
                      playing: _playing,
                      compact: widget.compact,
                      holdSecondsOverride: holdSec,
                      language: lang,
                    ),
            ),
          ),

          if (widget.showFooterBadges)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 12 : 14,
                vertical: widget.compact ? 8 : 10,
              ),
              decoration: const BoxDecoration(
                color: PhysioColors.white,
                border: Border(
                  top: BorderSide(color: PhysioColors.border, width: 1),
                ),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _ClinicalBadge(
                    icon: Icons.track_changes_rounded,
                    label: romBandLabel,
                    background: PhysioColors.sageWash,
                    borderColor: PhysioColors.sageBorder,
                    foreground: PhysioColors.spruceDark,
                    compact: widget.compact,
                  ),
                  _ClinicalBadge(
                    icon: Icons.timer_outlined,
                    label: holdLabel,
                    background: PhysioColors.stone,
                    borderColor: PhysioColors.border,
                    foreground: PhysioColors.ink,
                    compact: widget.compact,
                  ),
                  _ClinicalBadge(
                    icon: Icons.shield_outlined,
                    label: ceilingLabel,
                    background: PhysioColors.clayWash,
                    borderColor: PhysioColors.clayBorder,
                    foreground: PhysioColors.terracotta,
                    compact: widget.compact,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ClinicalBadge extends StatelessWidget {
  const _ClinicalBadge({
    required this.icon,
    required this.label,
    required this.background,
    required this.borderColor,
    required this.foreground,
    required this.compact,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color borderColor;
  final Color foreground;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 5 : 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 14 : 15, color: foreground),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: PhysioTheme.telemetry(
                fontSize: compact ? 12 : 12.5,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
