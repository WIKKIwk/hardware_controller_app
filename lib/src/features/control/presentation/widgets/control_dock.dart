import '../../../../app/app_router.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/logout_prompt.dart';
import 'package:flutter/material.dart';

enum ControlDockTab {
  home,
  profile,
}

class ControlDock extends StatelessWidget {
  const ControlDock({
    super.key,
    required this.activeTab,
    this.compact = true,
    this.tightToEdges = true,
  });

  final ControlDockTab activeTab;
  final bool compact;
  final bool tightToEdges;

  @override
  Widget build(BuildContext context) {
    return ActionDock(
      compact: compact,
      tightToEdges: tightToEdges,
      centered: true,
      liftCenter: false,
      leading: [
        DockButton(
          nativeId: 'control_home',
          nativeSymbol: 'dot.radiowaves.left.and.right',
          nativeSelectedSymbol: 'dot.radiowaves.left.and.right',
          nativeRouteName: AppRoutes.controlHome,
          nativeReplaceStack: true,
          icon: Icons.tune_rounded,
          selectedIcon: Icons.tune_rounded,
          active: activeTab == ControlDockTab.home,
          compact: compact,
          onTap: () {
            if (activeTab == ControlDockTab.home) {
              return;
            }
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.controlHome,
              (route) => false,
            );
          },
        ),
      ],
      center: DockButton(
        nativeId: 'control_profile',
        nativeSymbol: 'person.crop.circle',
        nativeSelectedSymbol: 'person.crop.circle.fill',
        nativeRouteName: AppRoutes.profile,
        nativeReplaceStack: true,
        icon: Icons.account_circle_outlined,
        selectedIcon: Icons.account_circle_rounded,
        active: activeTab == ControlDockTab.profile,
        compact: compact,
        onHoldComplete: activeTab == ControlDockTab.profile
            ? () => showLogoutPrompt(context)
            : null,
        onTap: () {
          if (activeTab == ControlDockTab.profile) {
            return;
          }
          Navigator.of(context).pushNamedAndRemoveUntil(
            AppRoutes.profile,
            (route) => false,
          );
        },
      ),
      trailing: const [],
    );
  }
}
