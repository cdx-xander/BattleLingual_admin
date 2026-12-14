import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/admin_widgets.dart';

class PortalBreadcrumb {
  final String label;
  final VoidCallback? onTap;

  const PortalBreadcrumb({required this.label, this.onTap});
}

/// Top header bar displaying back navigation, breadcrumbs, role chip, and sign-out.
class PortalTopBar extends StatelessWidget {
  final bool showMenuButton;
  final bool canGoBack;
  final VoidCallback onBack;
  final List<PortalBreadcrumb> breadcrumbs;
  final String roleLabel;
  final String displayName;
  final String idleCountdown;
  final VoidCallback onSignOut;

  const PortalTopBar({
    super.key,
    required this.showMenuButton,
    required this.canGoBack,
    required this.onBack,
    required this.breadcrumbs,
    required this.roleLabel,
    required this.displayName,
    required this.idleCountdown,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final isAdmin = roleLabel == 'ADMIN';
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AppColors.adminSidebar,
        border: Border(
          bottom: BorderSide(color: AppColors.adminBorder, width: 1),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 700;
          return Row(
            children: [
              if (showMenuButton) ...[
                Builder(
                  builder: (ctx) => IconButton(
                    tooltip: 'Menu',
                    onPressed: () => Scaffold.of(ctx).openDrawer(),
                    icon: const Icon(
                      Icons.menu_rounded,
                      color: AppColors.adminTextPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              if (canGoBack) ...[
                AdminIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Back',
                  onPressed: onBack,
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: _BreadcrumbTrail(segments: breadcrumbs),
              ),
              if (!compact) ...[
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.adminSurfaceAlt,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.adminBorder, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        displayName,
                        style: const TextStyle(
                          color: AppColors.adminTextPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      AdminStatusPill(
                        label: roleLabel,
                        color: isAdmin
                            ? AppColors.accentGold
                            : AppColors.highlightCyan,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Idle $idleCountdown',
                        style: const TextStyle(
                          color: AppColors.adminTextMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(width: 10),
              if (compact)
                AdminIconButton(
                  icon: Icons.logout_rounded,
                  tooltip: 'Sign Out',
                  onPressed: onSignOut,
                )
              else
                AdminButton(
                  label: 'Sign Out',
                  icon: Icons.logout_rounded,
                  variant: AdminButtonVariant.outline,
                  compact: true,
                  onPressed: onSignOut,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _BreadcrumbTrail extends StatelessWidget {
  final List<PortalBreadcrumb> segments;

  const _BreadcrumbTrail({required this.segments});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < segments.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: AppColors.adminTextMuted,
                ),
              ),
            if (segments[i].onTap != null)
              InkWell(
                onTap: segments[i].onTap,
                borderRadius: BorderRadius.circular(5),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 3,
                  ),
                  child: Text(
                    segments[i].label,
                    style: const TextStyle(
                      color: AppColors.adminTextSecondary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                child: Text(
                  segments[i].label,
                  style: const TextStyle(
                    color: AppColors.adminTextPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
