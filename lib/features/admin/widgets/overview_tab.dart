import 'package:flutter/material.dart';

import '../../../core/components/app_painted_button.dart';
import '../../../core/components/app_painted_panel.dart';
import '../../../core/components/app_text.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/admin_portal_service.dart';

class OverviewTab extends StatefulWidget {
  final AdminPortalService service;
  final ValueChanged<int> onNavigateTab;

  const OverviewTab({
    super.key,
    required this.service,
    required this.onNavigateTab,
  });

  @override
  State<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab> {
  bool _seeding = false;

  Future<void> _seedStarterTopics() async {
    setState(() => _seeding = true);
    final res = await widget.service.seedStarterSpanishCurriculum();
    if (!mounted) return;
    setState(() => _seeding = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? AppColors.primaryBlue : AppColors.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final topics = service.topics;
    final publishedTopics = topics.where((t) => t.isPublished).length;
    final allWords = topics.expand((t) => t.words).toList();
    final approvedWords = allWords.where((w) => w.isApproved).length;
    final deeplVerified = allWords.where((w) => w.deeplVerified).length;
    final pendingStaff = service.pendingStaffAccounts.length;
    final players = service.players;
    final recentAudit = service.auditLogs.take(6).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              _StatCard(
                icon: Icons.menu_book_rounded,
                accent: AppColors.highlightCyan,
                label: 'Published Topics',
                value: '$publishedTopics / ${topics.length}',
                subtitle: 'Live in BattleLingual Mobile',
                onTap: () => widget.onNavigateTab(1),
              ),
              _StatCard(
                icon: Icons.translate_rounded,
                accent: AppColors.accentGold,
                label: 'Approved Vocabulary',
                value: '$approvedWords / ${allWords.length}',
                subtitle: '$deeplVerified DeepL-verified',
                onTap: () => widget.onNavigateTab(1),
              ),
              if (service.isAdmin) ...[
                _StatCard(
                  icon: Icons.badge_rounded,
                  accent: pendingStaff > 0
                      ? AppColors.accentAmber
                      : AppColors.success,
                  label: 'Staff Roster',
                  value: '${service.staffAccounts.length}',
                  subtitle: '$pendingStaff pending approval',
                  onTap: () => widget.onNavigateTab(2),
                ),
                _StatCard(
                  icon: Icons.devices_rounded,
                  accent: AppColors.highlightMagenta,
                  label: 'Mobile Players',
                  value: '${players.length}',
                  subtitle:
                      '${players.where((p) => p.lastBackupAt != null).length} backed up to cloud',
                  onTap: () => widget.onNavigateTab(3),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          AppPaintedPanel(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppText(
                  text: 'Quick Actions & Curriculum Sync',
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.accentGold,
                ),
                const SizedBox(height: 6),
                const AppText(
                  text:
                      'Topics published here stream in real time into the BattleLingual mobile Library and Arena. Populate starter Spanish topics (Greetings, Numbers, Colors, Family, Animals, Fruits, Vegetables) to initialize Firebase with mobile-ready vocabulary.',
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    AppPaintedButton(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      backgroundColors: AppColors.paintedGoldBackgroundColor,
                      onPressed: _seeding ? null : _seedStarterTopics,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _seeding
                                ? Icons.sync_rounded
                                : Icons.auto_fix_high_rounded,
                            color: AppColors.accentGold,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          AppText(
                            text: _seeding
                                ? 'Seeding...'
                                : 'Seed Starter Spanish Topics',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ],
                      ),
                    ),
                    AppPaintedButton(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      onPressed: () => widget.onNavigateTab(1),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_circle_outline_rounded,
                            color: AppColors.highlightCyan,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          AppText(
                            text: 'Curate Words with DeepL',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ],
                      ),
                    ),
                    if (service.isAdmin && pendingStaff > 0)
                      AppPaintedButton(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        onPressed: () => widget.onNavigateTab(2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.how_to_reg_rounded,
                              color: AppColors.accentAmber,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            AppText(
                              text: 'Review $pendingStaff Pending Staff',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          AppPaintedPanel(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.history_rounded,
                      color: AppColors.highlightCyan,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: AppText(
                        text: 'Recent Portal Audit Trail',
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          widget.onNavigateTab(service.isAdmin ? 4 : 2),
                      child: const Text('View Full Log'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (recentAudit.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: AppText(
                      text: 'No portal actions recorded yet.',
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  )
                else
                  ...recentAudit.map(
                    (log) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundDark.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: AppText(
                              text: log.action,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.highlightCyan,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  text: log.details,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                                AppText(
                                  text:
                                      '${log.actorEmail} (${log.actorRole}) • ${_fmtTime(log.createdAt)}',
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String label;
  final String value;
  final String subtitle;
  final VoidCallback onTap;

  const _StatCard({
    required this.icon,
    required this.accent,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 245,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AppPaintedPanel(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: accent, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppText(
                      text: label,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AppText(
                text: value,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
              const SizedBox(height: 4),
              AppText(
                text: subtitle,
                fontSize: 12,
                color: accent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _fmtTime(DateTime dt) {
  final local = dt.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
}
