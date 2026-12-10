import 'package:flutter/material.dart';

import '../../../core/components/app_painted_button.dart';
import '../../../core/components/app_painted_panel.dart';
import '../../../core/components/app_text.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/admin_portal_service.dart';
import '../widgets/audit_export_tab.dart';
import '../widgets/curriculum_deepl_tab.dart';
import '../widgets/overview_tab.dart';
import '../widgets/player_logs_tab.dart';
import '../widgets/staff_management_tab.dart';

class AdminDashboardScreen extends StatefulWidget {
  final AdminPortalService service;

  const AdminDashboardScreen({super.key, required this.service});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;

  List<_NavItem> _buildNavItems(AdminPortalService service) {
    final pendingCount = service.pendingStaffAccounts.length;
    return [
      const _NavItem(
        id: 'overview',
        label: 'Overview',
        icon: Icons.dashboard_rounded,
      ),
      const _NavItem(
        id: 'curriculum',
        label: 'Words & DeepL',
        icon: Icons.translate_rounded,
      ),
      if (service.isAdmin)
        _NavItem(
          id: 'staff',
          label: pendingCount > 0 ? 'Staff ($pendingCount)' : 'Staff & Roles',
          icon: Icons.badge_rounded,
        ),
      if (service.isAdmin)
        const _NavItem(
          id: 'players',
          label: 'Player Logs',
          icon: Icons.devices_rounded,
        ),
      const _NavItem(
        id: 'audit',
        label: 'Audit & Export',
        icon: Icons.receipt_long_rounded,
      ),
    ];
  }

  Widget _buildTabBody(_NavItem active, AdminPortalService service) {
    switch (active.id) {
      case 'overview':
        return OverviewTab(
          service: service,
          onNavigateTab: (idx) {
            service.recordActivity();
            setState(() => _selectedIndex = idx);
          },
        );
      case 'curriculum':
        return CurriculumDeepLTab(service: service);
      case 'staff':
        return StaffManagementTab(service: service);
      case 'players':
        return PlayerLogsTab(service: service);
      case 'audit':
        return AuditExportTab(service: service);
      default:
        return OverviewTab(
          service: service,
          onNavigateTab: (idx) => setState(() => _selectedIndex = idx),
        );
    }
  }

  String _formatIdle(Duration d) {
    final mins = d.inMinutes.clamp(0, 15).toString().padLeft(2, '0');
    final secs = (d.inSeconds % 60).clamp(0, 59).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final staff = service.currentStaff;
    final items = _buildNavItems(service);
    final safeIndex = _selectedIndex.clamp(0, items.length - 1);
    final activeItem = items[safeIndex];

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => service.recordActivity(),
      onPointerHover: (_) => service.recordActivity(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 900;
          return Scaffold(
            drawer: isDesktop
                ? null
                : Drawer(
                    backgroundColor: AppColors.backgroundDark,
                    child: _SidebarContent(
                      items: items,
                      selectedIndex: safeIndex,
                      service: service,
                      onSelect: (idx) {
                        service.recordActivity();
                        setState(() => _selectedIndex = idx);
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
            body: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.1, -0.4),
                  radius: 1.3,
                  colors: [
                    AppColors.backgroundMid,
                    AppColors.backgroundDark,
                  ],
                ),
              ),
              child: Column(
                children: [
                  _TopHeaderBar(
                    showMenuButton: !isDesktop,
                    activeLabel: activeItem.label,
                    roleLabel: (staff?.role ?? 'staff').toUpperCase(),
                    email: staff?.email ?? '',
                    idleCountdown: _formatIdle(service.remainingIdleDuration),
                    onSignOut: () => service.signOut(),
                  ),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isDesktop)
                          SizedBox(
                            width: 240,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
                              child: _SidebarContent(
                                items: items,
                                selectedIndex: safeIndex,
                                service: service,
                                onSelect: (idx) {
                                  service.recordActivity();
                                  setState(() => _selectedIndex = idx);
                                },
                              ),
                            ),
                          ),
                        Expanded(child: _buildTabBody(activeItem, service)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TopHeaderBar extends StatelessWidget {
  final bool showMenuButton;
  final String activeLabel;
  final String roleLabel;
  final String email;
  final String idleCountdown;
  final VoidCallback onSignOut;

  const _TopHeaderBar({
    required this.showMenuButton,
    required this.activeLabel,
    required this.roleLabel,
    required this.email,
    required this.idleCountdown,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.backgroundDark.withValues(alpha: 0.9),
        border: Border(
          bottom: BorderSide(
            color: AppColors.accentGold.withValues(alpha: 0.45),
            width: 1.5,
          ),
        ),
      ),
      child: Row(
        children: [
          if (showMenuButton)
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.menu_rounded, color: AppColors.accentGold),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
          const Icon(Icons.shield_rounded, color: AppColors.accentGold, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: 'BattleLingual Portal • $activeLabel',
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.accentGold,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                AppText(
                  text: email,
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: roleLabel == 'ADMIN'
                    ? AppColors.accentGold
                    : AppColors.highlightCyan,
              ),
            ),
            child: AppText(
              text: roleLabel,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: roleLabel == 'ADMIN'
                  ? AppColors.accentGold
                  : AppColors.highlightCyan,
            ),
          ),
          const SizedBox(width: 10),
          Tooltip(
            message: 'Automatic idle logout countdown (15 min max)',
            child: AppText(
              text: 'Idle $idleCountdown',
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          AppPaintedButton(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            onPressed: onSignOut,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.logout_rounded, size: 16, color: AppColors.textPrimary),
                SizedBox(width: 6),
                AppText(
                  text: 'Sign Out',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarContent extends StatelessWidget {
  final List<_NavItem> items;
  final int selectedIndex;
  final AdminPortalService service;
  final ValueChanged<int> onSelect;

  const _SidebarContent({
    required this.items,
    required this.selectedIndex,
    required this.service,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return AppPaintedPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: AppText(
              text: 'NAVIGATION',
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.textSecondary,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          ...List.generate(items.length, (i) {
            final item = items[i];
            final active = i == selectedIndex;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: () => onSelect(i),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.primaryBlue.withValues(alpha: 0.65)
                        : AppColors.backgroundDark.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: active
                          ? AppColors.accentGold
                          : Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        item.icon,
                        size: 20,
                        color: active
                            ? AppColors.accentGold
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppText(
                          text: item.label,
                          fontSize: 13.5,
                          fontWeight:
                              active ? FontWeight.w800 : FontWeight.w600,
                          color: active
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.backgroundDark.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.highlightCyan.withValues(alpha: 0.25),
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: 'Live Mobile Sync',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.highlightCyan,
                ),
                SizedBox(height: 4),
                AppText(
                  text:
                      'Published topics push directly to online BattleLingual players.',
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem {
  final String id;
  final String label;
  final IconData icon;

  const _NavItem({
    required this.id,
    required this.label,
    required this.icon,
  });
}
