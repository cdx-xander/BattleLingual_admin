import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/models/admin_models.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_widgets.dart';

class PlayerDetailScreen extends StatefulWidget {
  final AdminPortalService service;
  final String playerUid;
  final VoidCallback onBack;

  const PlayerDetailScreen({
    super.key,
    required this.service,
    required this.playerUid,
    required this.onBack,
  });

  @override
  State<PlayerDetailScreen> createState() => _PlayerDetailScreenState();
}

class _PlayerDetailScreenState extends State<PlayerDetailScreen> {
  String _logType = 'all';

  @override
  Widget build(BuildContext context) {
    final player = widget.service.players
        .where((p) => p.uid == widget.playerUid)
        .firstOrNull;

    if (player == null) {
      return AdminPageContainer(
        child: AdminEmptyState(
          icon: Icons.person_off_outlined,
          title: 'Player Record Not Found',
          subtitle: 'This player record may no longer be available.',
          actions: [
            AdminButton(
              label: 'Back to Players',
              icon: Icons.arrow_back_rounded,
              variant: AdminButtonVariant.primary,
              onPressed: widget.onBack,
            ),
          ],
        ),
      );
    }

    final filteredLogs = player.recentLogs.where((log) {
      if (_logType == 'all') return true;
      return log.eventType == _logType;
    }).toList();

    return AdminPageContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminPageHeader(
            title: '${player.username} — Account Logs',
            subtitle: '${player.email} • UID: ${player.uid}',
            actions: [
              AdminStatusPill(
                label: player.hasActiveDeviceRecently
                    ? 'Active Session'
                    : 'Offline',
                color: player.hasActiveDeviceRecently
                    ? AppColors.success
                    : AppColors.adminTextMuted,
                showDot: true,
              ),
              AdminButton(
                label: 'Back to Players',
                icon: Icons.arrow_back_rounded,
                variant: AdminButtonVariant.outline,
                onPressed: widget.onBack,
              ),
            ],
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 820
                  ? 4
                  : constraints.maxWidth >= 480
                      ? 2
                      : 1;
              final width = ((constraints.maxWidth - (cols - 1) * 12) / cols)
                  .clamp(190.0, 500.0);
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: width,
                    child: _DetailMetric(
                      label: 'Active Device',
                      value: player.activeDeviceName ?? 'None',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _DetailMetric(
                      label: 'Last Cloud Backup',
                      value: formatAdminDateTime(player.lastBackupAt),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _DetailMetric(
                      label: 'Last Restore',
                      value: formatAdminDateTime(player.lastRestoreAt),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _DetailMetric(
                      label: 'Progress & Wallet',
                      value:
                          'Lv.${player.level} • ${player.coins}c • ${player.gems}g',
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          AdminCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Synced Activity Logs',
                        style: TextStyle(
                          color: AppColors.adminTextPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      AdminFilterChips<String>(
                        selected: _logType,
                        onSelected: (v) => setState(() => _logType = v),
                        options: const [
                          AdminFilterOption(value: 'all', label: 'All Events'),
                          AdminFilterOption(value: 'backup', label: 'Backups'),
                          AdminFilterOption(
                            value: 'restore',
                            label: 'Restores',
                          ),
                          AdminFilterOption(
                            value: 'device_transfer',
                            label: 'Device Transfers',
                          ),
                          AdminFilterOption(
                            value: 'achievement',
                            label: 'Achievements',
                          ),
                          AdminFilterOption(
                            value: 'security',
                            label: 'Security',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(),
                if (filteredLogs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'No synced activity logs of this type yet for this player.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.adminTextSecondary,
                        fontSize: 13.5,
                      ),
                    ),
                  )
                else
                  for (int i = 0; i < filteredLogs.length; i++) ...[
                    if (i > 0) const Divider(),
                    _LogEntryRow(entry: filteredLogs[i]),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailMetric extends StatelessWidget {
  final String label;
  final String value;

  const _DetailMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.adminTextMuted,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.adminTextPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _LogEntryRow extends StatelessWidget {
  final PlayerActivityEntry entry;

  const _LogEntryRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final badgeColor = switch (entry.eventType) {
      'backup' => AppColors.highlightCyan,
      'restore' => AppColors.accentGold,
      'device_transfer' => AppColors.accentAmber,
      'security' => AppColors.error,
      _ => AppColors.success,
    };

    return AdminLogRow(
      badgeLabel: entry.eventType.toUpperCase(),
      badgeColor: badgeColor,
      title: entry.title,
      details: entry.details,
      meta:
          '${formatAdminDateTime(entry.createdAt)}${entry.deviceId != null ? ' • Device ID: ${entry.deviceId}' : ''}',
    );
  }
}
