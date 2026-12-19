import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/protocol_models.dart';
import '../providers/app_providers.dart';
import '../theme/physio_theme.dart';

/// Compact, elder-accessible 5-language dropdown menu (`English`, `हिन्दी`,
/// `தமிழ்`, `తెలుగు`, `ಕನ್ನಡ`). Keeps the screen uncluttered until clicked.
class LanguagePillBar extends ConsumerWidget {
  const LanguagePillBar({
    super.key,
    this.compact = false,
  });

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeLang = ref.watch(languageProvider);

    return PopupMenuButton<SupportedLanguage>(
      tooltip: 'Change language',
      initialValue: activeLang,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      elevation: 4,
      color: PhysioColors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: PhysioColors.borderStrong, width: 1),
      ),
      onSelected: (lang) {
        if (lang == activeLang) return;
        ref.read(languageProvider.notifier).state = lang;
        ref.read(assistantChatProvider.notifier).resetForLanguage(lang);
      },
      itemBuilder: (context) => [
        for (final lang in SupportedLanguage.values)
          PopupMenuItem<SupportedLanguage>(
            value: lang,
            height: 48,
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 28,
                  decoration: BoxDecoration(
                    color: lang == activeLang
                        ? PhysioColors.spruce
                        : PhysioColors.stone,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    lang.shortLabel,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: lang == activeLang
                          ? Colors.white
                          : PhysioColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    lang.fullName,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: lang == activeLang
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: lang == activeLang
                          ? PhysioColors.spruceDark
                          : PhysioColors.ink,
                    ),
                  ),
                ),
                if (lang == activeLang)
                  const Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: PhysioColors.spruce,
                  ),
              ],
            ),
          ),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 12,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: PhysioColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: PhysioColors.borderStrong, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.translate_rounded,
              size: 17,
              color: PhysioColors.spruce,
            ),
            const SizedBox(width: 6),
            Text(
              compact ? activeLang.shortLabel : activeLang.fullName,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: PhysioColors.ink,
              ),
            ),
            const SizedBox(width: 3),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: PhysioColors.slate,
            ),
          ],
        ),
      ),
    );
  }
}
