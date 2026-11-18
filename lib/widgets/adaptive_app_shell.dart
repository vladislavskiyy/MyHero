import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'responsive_layout.dart';

const _destinations = [
  (label: 'Сегодня', icon: Icons.today_outlined, selected: Icons.today_rounded),
  (
    label: 'Календарь',
    icon: Icons.calendar_month_outlined,
    selected: Icons.calendar_month_rounded,
  ),
  (
    label: 'Инструменты',
    icon: Icons.apps_outlined,
    selected: Icons.apps_rounded,
  ),
  (
    label: 'AI',
    icon: Icons.auto_awesome_outlined,
    selected: Icons.auto_awesome_rounded,
  ),
  (
    label: 'Профиль',
    icon: Icons.person_outline_rounded,
    selected: Icons.person_rounded,
  ),
];

class AdaptiveAppShell extends StatelessWidget {
  const AdaptiveAppShell({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.child,
    this.showBottomNavigation = true,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Widget child;
  final bool showBottomNavigation;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= AppLayout.navigationBreakpoint;
      final extended =
          constraints.maxWidth >= AppLayout.expandedNavigationBreakpoint;
      return Scaffold(
        body: Row(
          children: [
            if (wide)
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(right: BorderSide(color: AppColors.border)),
                ),
                child: SafeArea(
                  child: SizedBox(
                    width: extended ? 232 : 88,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            extended ? 24 : 20,
                            28,
                            16,
                            28,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.accent,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: Colors.white,
                                  size: 23,
                                ),
                              ),
                              if (extended) ...[
                                const SizedBox(width: 12),
                                const Text(
                                  'MyHero',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) =>
                                SingleChildScrollView(
                                  child: SizedBox(
                                    height: constraints.maxHeight < 480
                                        ? 480
                                        : constraints.maxHeight,
                                    child: NavigationRail(
                                      extended: extended,
                                      minWidth: 88,
                                      minExtendedWidth: 232,
                                      backgroundColor: Colors.transparent,
                                      labelType: extended
                                          ? NavigationRailLabelType.none
                                          : NavigationRailLabelType.all,
                                      selectedIndex: selectedIndex,
                                      onDestinationSelected: onSelected,
                                      indicatorColor: AppColors.accent
                                          .withValues(alpha: 0.12),
                                      selectedIconTheme: const IconThemeData(
                                        color: AppColors.accent,
                                      ),
                                      unselectedIconTheme: const IconThemeData(
                                        color: AppColors.textMuted,
                                      ),
                                      selectedLabelTextStyle: TextStyle(
                                        color: AppColors.accent,
                                        fontWeight: FontWeight.w800,
                                        fontSize: extended ? 14 : 11,
                                      ),
                                      unselectedLabelTextStyle: TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: extended ? 14 : 11,
                                      ),
                                      destinations: [
                                        for (final destination in _destinations)
                                          NavigationRailDestination(
                                            icon: Icon(destination.icon),
                                            selectedIcon: Icon(
                                              destination.selected,
                                            ),
                                            label: Text(destination.label),
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 5,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppLayout.maxWorkspaceWidth,
                  ),
                  child: Padding(
                    padding: wide
                        ? EdgeInsets.all(extended ? 24 : 16)
                        : EdgeInsets.zero,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(wide ? 24 : 0),
                      // Keep nested route barriers inside the workspace's
                      // semantics boundary, so the sidebar stays accessible.
                      child: Semantics(
                        container: true,
                        explicitChildNodes: true,
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: wide || !showBottomNavigation
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.xl),
                    child: NavigationBar(
                      height: 64,
                      backgroundColor: Colors.white,
                      elevation: 0,
                      selectedIndex: selectedIndex,
                      onDestinationSelected: onSelected,
                      indicatorColor: AppColors.accent.withValues(alpha: 0.14),
                      destinations: [
                        for (final destination in _destinations)
                          NavigationDestination(
                            icon: Icon(destination.icon),
                            selectedIcon: Icon(destination.selected),
                            label: destination.label,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
      );
    },
  );
}
