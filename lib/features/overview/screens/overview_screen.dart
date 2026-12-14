import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/models/admin_models.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_widgets.dart';

class OverviewScreen extends StatefulWidget {
  final AdminPortalService service;
  final ValueChanged<String> onOpenSection;
  final ValueChanged<String> onOpenTopic;

  const OverviewScreen({
    super.key,
    required this.service,
    required this.onOpenSection,
    required this.onOpenTopic,
  });

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  bool _seeding = false;

  Future<void> _seedStarterTopics() async {
    setState(() => _seeding = true);
    final res = await widget.service.seedStarterSpanishCurriculum();
    if (!mounted) return;
    setState(() => _seeding = false);
    showPortalNotice(
      context,
      message: res.message,
      isError: !res.success,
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
    final backedUpPlayers = players.where((p) => p.lastBackupAt != null).length;
    final recentAudit = service.auditLogs.take(6).toList();
    final topicPreview = topics.take(5).toList();

    return AdminPageContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminPageHeader(
            title: 'Overview',
            subtitle:
                'Summary of live Spanish curriculum, team approvals, and recent activity.',
            actions: [
              AdminButton(
                label: _seeding ? 'Seeding...' : 'Seed Starter Spanish Topics',
                icon: Icons.auto_fix_high_outlined,
                variant: AdminButtonVariant.secondary,
                loading: _seeding,
                onPressed: _seeding ? null : _seedStarterTopics,
              ),
              AdminButton(
                label: 'Open Topics & Words',
                icon: Icons.menu_book_outlined,
                variant: AdminButtonVariant.primary,
                onPressed: () => widget.onOpenSection('curriculum'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (service.isAdmin && pendingStaff > 0) ...[
            AdminNoticeBanner(
              icon: Icons.how_to_reg_outlined,
              color: AppColors.accentAmber,
              message:
                  '$pendingStaff staff access request(s) are awaiting Administrator approval.',
              trailing: AdminButton(
                label: 'Review Requests',
                compact: true,
                variant: AdminButtonVariant.primary,
                onPressed: () => widget.onOpenSection('staff'),
              ),
            ),
            const SizedBox(height: 16),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 960
                  ? 4
                  : constraints.maxWidth >= 560
                      ? 2
                      : 1;
              final cards = [
                AdminStatCard(
                  icon: Icons.menu_book_outlined,
                  accent: AppColors.highlightCyan,
                  label: 'Published Topics',
                  value: '$publishedTopics / ${topics.length}',
                  subtitle: 'Live in mobile app',
                  onTap: () => widget.onOpenSection('curriculum'),
                ),
                AdminStatCard(
                  icon: Icons.translate_rounded,
                  accent: AppColors.accentGold,
                  label: 'Approved Vocabulary',
                  value: '$approvedWords / ${allWords.length}',
                  subtitle: '$deeplVerified DeepL-verified',
                  onTap: () => widget.onOpenSection('curriculum'),
                ),
                if (service.isAdmin) ...[
                  AdminStatCard(
                    icon: Icons.badge_outlined,
                    accent: pendingStaff > 0
                        ? AppColors.accentAmber
                        : AppColors.success,
                    label: 'Staff Roster',
                    value: '${service.staffAccounts.length}',
                    subtitle: '$pendingStaff pending approval',
                    onTap: () => widget.onOpenSection('staff'),
                  ),
                  AdminStatCard(
                    icon: Icons.devices_outlined,
                    accent: AppColors.highlightMagenta,
                    label: 'Mobile Players',
                    value: '${players.length}',
                    subtitle: '$backedUpPlayers backed up to cloud',
                    onTap: () => widget.onOpenSection('players'),
                  ),
                ],
              ];
              final cardWidth =
                  ((constraints.maxWidth - (cols - 1) * 14) / cols)
                      .clamp(220.0, 600.0);
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final card in cards)
                    SizedBox(width: cardWidth, child: card),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 900;
              final topicsCard = _TopicsSnapshotCard(
                topics: topicPreview,
                totalTopics: topics.length,
                onOpenTopic: widget.onOpenTopic,
                onViewAll: () => widget.onOpenSection('curriculum'),
              );
              final auditCard = _RecentAuditCard(
                logs: recentAudit,
                onViewAll: () => widget.onOpenSection('audit'),
              );
              if (twoCols) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: topicsCard),
                    const SizedBox(width: 16),
                    Expanded(flex: 6, child: auditCard),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  topicsCard,
                  const SizedBox(height: 16),
                  auditCard,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TopicsSnapshotCard extends StatelessWidget {
  final List<TopicPack> topics;
  final int totalTopics;
  final ValueChanged<String> onOpenTopic;
  final VoidCallback onViewAll;

  const _TopicsSnapshotCard({
    required this.topics,
    required this.totalTopics,
    required this.onOpenTopic,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Curriculum Topics',
                    style: TextStyle(
                      color: AppColors.adminTextPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                AdminButton(
                  label: 'View All ($totalTopics)',
                  variant: AdminButtonVariant.outline,
                  compact: true,
                  onPressed: onViewAll,
                ),
              ],
            ),
          ),
          const Divider(),
          if (topics.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No topics yet. Seed starter Spanish topics or create a new topic.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.adminTextSecondary,
                  fontSize: 13,
                ),
              ),
            )
          else
            for (int i = 0; i < topics.length; i++) ...[
              if (i > 0) const Divider(),
              InkWell(
                onTap: () => onOpenTopic(topics[i].id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      TopicIconAvatar(iconImage: topics[i].iconImage, size: 34),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${topics[i].label} • ${topics[i].spanishTitle}',
                              style: const TextStyle(
                                color: AppColors.adminTextPrimary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${topics[i].approvedCount}/${topics[i].words.length} approved words',
                              style: const TextStyle(
                                color: AppColors.adminTextSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AdminStatusPill(
                        label: topics[i].isPublished
                            ? 'LIVE v${topics[i].version}'
                            : 'DRAFT',
                        color: topics[i].isPublished
                            ? AppColors.success
                            : AppColors.accentAmber,
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppColors.adminTextMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ],
        ],
      ),
    );
  }
}

class _RecentAuditCard extends StatelessWidget {
  final List<AdminAuditLog> logs;
  final VoidCallback onViewAll;

  const _RecentAuditCard({
    required this.logs,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Recent Activity',
                    style: TextStyle(
                      color: AppColors.adminTextPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                AdminButton(
                  label: 'Full Audit Trail',
                  variant: AdminButtonVariant.outline,
                  compact: true,
                  onPressed: onViewAll,
                ),
              ],
            ),
          ),
          const Divider(),
          if (logs.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No portal actions recorded yet.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.adminTextSecondary,
                  fontSize: 13,
                ),
              ),
            )
          else
            for (int i = 0; i < logs.length; i++) ...[
              if (i > 0) const Divider(),
              AdminLogRow(
                badgeLabel: logs[i].action,
                badgeColor: AppColors.highlightCyan,
                details: logs[i].details,
                meta:
                    '${logs[i].actorEmail} (${logs[i].actorRole}) • ${formatAdminDateTime(logs[i].createdAt)}',
              ),
            ],
        ],
      ),
    );
  }
}
