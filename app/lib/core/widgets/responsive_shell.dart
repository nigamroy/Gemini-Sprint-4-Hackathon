import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../i18n/app_strings.dart';
import '../i18n/clinical_cues.dart';
import '../providers/app_providers.dart';
import '../theme/physio_theme.dart';
import 'language_pill_bar.dart';

/// Responsive Warm Clinical Atelier shell with a clean Top App Bar
/// ("Hi, Sunita" + compact Language Dropdown), adaptive Desktop Sidebar /
/// Mobile Bottom Navigation Bar (with neutral circular Chat icon — no "Mira AI"
/// clutter in bottom nav), and a gentle circular floating chatbot launcher.
class ResponsiveShell extends ConsumerWidget {
  const ResponsiveShell({
    super.key,
    required this.currentIndex,
    required this.onSelectTab,
    required this.child,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final Widget child;

  static const double _desktopBreakpoint = 840.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= _desktopBreakpoint;
    final lang = ref.watch(languageProvider);
    final progress = ref.watch(patientProgressProvider);
    final s = AppStrings.of(lang);
    final greeting = ClinicalCues.greetingFor(lang, progress.patientName);

    final showFloatingChat = currentIndex != 2;

    if (isDesktop) {
      return Scaffold(
        backgroundColor: PhysioColors.paper,
        body: Row(
          children: [
            _DesktopSidebarRail(
              currentIndex: currentIndex,
              onSelectTab: onSelectTab,
              strings: s,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PhysioTopAppBar(
                    greeting: greeting,
                    phaseLabel: progress.rehabPhaseLabel.split('·').first.trim(),
                    offlineLabel: s.offlineBadgeShort,
                    showBrandEmblem: false,
                    compact: false,
                  ),
                  Expanded(child: child),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: showFloatingChat
            ? _CircularChatFab(
                tooltip: s.navAskMira,
                onPressed: () => onSelectTab(2),
              )
            : null,
      );
    }

    return Scaffold(
      backgroundColor: PhysioColors.paper,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: SafeArea(
          bottom: false,
          child: _PhysioTopAppBar(
            greeting: greeting,
            phaseLabel: progress.rehabPhaseLabel.split('·').first.trim(),
            offlineLabel: s.offlineBadgeShort,
            showBrandEmblem: true,
            compact: true,
          ),
        ),
      ),
      body: child,
      floatingActionButton: showFloatingChat
          ? _CircularChatFab(
              tooltip: s.navAskMira,
              onPressed: () => onSelectTab(2),
            )
          : null,
      bottomNavigationBar: _WarmBottomNavigationBar(
        currentIndex: currentIndex,
        onSelectTab: onSelectTab,
        strings: s,
      ),
    );
  }
}

/// Clean Top App Bar holding personal greeting ("Hi, Sunita") + compact
/// Language Dropdown menu so the rest of the screen stays airy and calm.
class _PhysioTopAppBar extends StatelessWidget {
  const _PhysioTopAppBar({
    required this.greeting,
    required this.phaseLabel,
    required this.offlineLabel,
    required this.showBrandEmblem,
    required this.compact,
  });

  final String greeting;
  final String phaseLabel;
  final String offlineLabel;
  final bool showBrandEmblem;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 28),
      decoration: const BoxDecoration(
        color: PhysioColors.white,
        border: Border(
          bottom: BorderSide(color: PhysioColors.border, width: 1),
        ),
      ),
      child: Row(
        children: [
          if (showBrandEmblem) ...[
            const _PhysioMirrorEmblem(size: 34),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 17.5 : 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: PhysioColors.ink,
                    height: 1.15,
                  ),
                ),
                if (!compact)
                  Text(
                    phaseLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: PhysioColors.slate,
                      height: 1.2,
                    ),
                  ),
              ],
            ),
          ),
          if (!compact) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: PhysioColors.sageWash,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: PhysioColors.sageBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 14,
                    color: PhysioColors.spruce,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    offlineLabel,
                    style: PhysioTheme.telemetry(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: PhysioColors.spruceDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
          ],
          LanguagePillBar(compact: compact),
        ],
      ),
    );
  }
}

/// Circular floating chatbot launcher button (warm clinical spruce circle with
/// clean AI chat icon and subtle active dot).
class _CircularChatFab extends StatelessWidget {
  const _CircularChatFab({
    required this.tooltip,
    required this.onPressed,
  });

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: PhysioColors.spruce,
        shape: const CircleBorder(),
        elevation: 3,
        shadowColor: PhysioColors.spruceDark.withValues(alpha: 0.3),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 58,
            height: 58,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.chat_bubble_rounded,
                  color: Colors.white,
                  size: 25,
                ),
                Positioned(
                  right: 12,
                  top: 12,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: PhysioColors.hudMint,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: PhysioColors.spruce,
                        width: 1.8,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItemSpec {
  const _NavItemSpec({
    required this.label,
    required this.bottomLabel,
    required this.subtitle,
    this.icon,
    this.activeIcon,
    this.useChatCircleIcon = false,
  });

  final String label;
  final String bottomLabel;
  final String subtitle;
  final IconData? icon;
  final IconData? activeIcon;
  final bool useChatCircleIcon;
}

List<_NavItemSpec> _buildNavDestinations(AppStrings s) => [
      _NavItemSpec(
        label: s.navToday,
        bottomLabel: s.navToday,
        subtitle: s.navTodaySub,
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
      ),
      _NavItemSpec(
        label: s.navSetup,
        bottomLabel: s.navSetupShort,
        subtitle: s.navSetupSub,
        icon: Icons.accessibility_new_outlined,
        activeIcon: Icons.accessibility_new_rounded,
      ),
      _NavItemSpec(
        label: s.navAskMira,
        bottomLabel: s.navChatShort,
        subtitle: s.navAskMiraSub,
        useChatCircleIcon: true,
      ),
      _NavItemSpec(
        label: s.navDoctor,
        bottomLabel: s.navDoctorShort,
        subtitle: s.navDoctorSub,
        icon: Icons.medical_information_outlined,
        activeIcon: Icons.medical_information_rounded,
      ),
    ];

class _WarmBottomNavigationBar extends StatelessWidget {
  const _WarmBottomNavigationBar({
    required this.currentIndex,
    required this.onSelectTab,
    required this.strings,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final destinations = _buildNavDestinations(strings);
    return Container(
      decoration: const BoxDecoration(
        color: PhysioColors.white,
        border: Border(
          top: BorderSide(color: PhysioColors.border, width: 1),
        ),
      ),
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: PhysioColors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          height: 72,
          indicatorColor: PhysioColors.sageWash,
          indicatorShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: PhysioColors.sageBorder, width: 1),
          ),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? PhysioColors.spruceDark : PhysioColors.slate,
              height: 1.15,
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return IconThemeData(
              size: 24,
              color: selected ? PhysioColors.spruce : PhysioColors.slate,
            );
          }),
        ),
        child: NavigationBar(
          selectedIndex: currentIndex.clamp(0, destinations.length - 1),
          onDestinationSelected: onSelectTab,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            for (int i = 0; i < destinations.length; i++)
              NavigationDestination(
                icon: destinations[i].useChatCircleIcon
                    ? const _CircularChatbotNavIcon(isActive: false)
                    : Icon(destinations[i].icon),
                selectedIcon: destinations[i].useChatCircleIcon
                    ? const _CircularChatbotNavIcon(isActive: true)
                    : Icon(destinations[i].activeIcon),
                label: destinations[i].bottomLabel,
              ),
          ],
        ),
      ),
    );
  }
}

class _DesktopSidebarRail extends ConsumerWidget {
  const _DesktopSidebarRail({
    required this.currentIndex,
    required this.onSelectTab,
    required this.strings,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final AppStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(patientProgressProvider);
    final destinations = _buildNavDestinations(strings);

    return Container(
      width: 244,
      decoration: const BoxDecoration(
        color: PhysioColors.white,
        border: Border(
          right: BorderSide(color: PhysioColors.border, width: 1),
        ),
      ),
      child: SafeArea(
        right: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      (constraints.maxHeight - 32).clamp(0.0, double.infinity),
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Brand Mark
                      Row(
                        children: [
                          const _PhysioMirrorEmblem(size: 40),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'PhysioMirror',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.4,
                                    color: PhysioColors.ink,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  strings.brandSubtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: PhysioColors.slate,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      // 4 Navigation Destinations
                      for (int i = 0; i < destinations.length; i++) ...[
                        _SidebarNavTile(
                          spec: destinations[i],
                          selected: i == currentIndex,
                          onTap: () => onSelectTab(i),
                        ),
                        const SizedBox(height: 6),
                      ],

                      const Spacer(),
                      const SizedBox(height: 16),

                      // Active Patient Card (Female profile: Sunita Sharma)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: PhysioColors.paper,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: PhysioColors.border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: PhysioColors.sageWash,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: PhysioColors.sageBorder),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                progress.patientName.isNotEmpty
                                    ? progress.patientName[0].toUpperCase()
                                    : 'S',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: PhysioColors.spruceDark,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${progress.patientName} · ${progress.patientAge}y',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: PhysioColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    progress.clinicianName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: PhysioColors.slate,
                                    ),
                                  ),
                                ],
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
      ),
    );
  }
}

class _SidebarNavTile extends StatelessWidget {
  const _SidebarNavTile({
    required this.spec,
    required this.selected,
    required this.onTap,
  });

  final _NavItemSpec spec;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: spec.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? PhysioColors.sageWash : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? PhysioColors.sageBorder : Colors.transparent,
                width: 1,
              ),
            ),
            child: Row(
              children: [
                if (spec.useChatCircleIcon)
                  _CircularChatbotNavIcon(isActive: selected)
                else
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    child: Icon(
                      selected ? spec.activeIcon : spec.icon,
                      size: 23,
                      color:
                          selected ? PhysioColors.spruce : PhysioColors.slate,
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        spec.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected
                              ? PhysioColors.spruceDark
                              : PhysioColors.ink,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        spec.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: selected
                              ? PhysioColors.spruce
                              : PhysioColors.muted,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Container(
                    width: 6,
                    height: 22,
                    decoration: BoxDecoration(
                      color: PhysioColors.spruce,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Clean circular chatbot icon for navigation tabs (neutral & recognizable).
class _CircularChatbotNavIcon extends StatelessWidget {
  const _CircularChatbotNavIcon({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isActive ? PhysioColors.spruce : PhysioColors.stone,
        border: Border.all(
          color: isActive ? PhysioColors.spruceDark : PhysioColors.borderStrong,
          width: 1.2,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.chat_bubble_rounded,
        size: 14,
        color: isActive ? Colors.white : PhysioColors.spruce,
      ),
    );
  }
}

class _PhysioMirrorEmblem extends StatelessWidget {
  const _PhysioMirrorEmblem({this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: PhysioColors.spruce,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: CustomPaint(
        painter: _EmblemPainter(),
      ),
    );
  }
}

class _EmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final fill = Paint()
      ..color = PhysioColors.hudMint
      ..style = PaintingStyle.fill;

    final cx = size.width / 2;
    final cy = size.height / 2;

    canvas.drawLine(Offset(cx, size.height * 0.22), Offset(cx, size.height * 0.78), stroke);
    canvas.drawLine(Offset(size.width * 0.25, cy), Offset(size.width * 0.75, cy), stroke);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, cy), width: size.width * 0.45, height: size.height * 0.45),
      -0.9,
      1.8,
      false,
      stroke,
    );
    canvas.drawCircle(Offset(cx, cy), 2.8, fill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
