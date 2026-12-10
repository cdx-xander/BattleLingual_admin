import 'package:flutter/material.dart';

import '../../../core/components/app_painted_panel.dart';
import '../../../core/components/app_text.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/admin_models.dart';
import '../../../core/services/admin_portal_service.dart';

class PlayerLogsTab extends StatefulWidget {
  final AdminPortalService service;

  const PlayerLogsTab({super.key, required this.service});

  @override
  State<PlayerLogsTab> createState() => _PlayerLogsTabState();
}

class _PlayerLogsTabState extends State<PlayerLogsTab> {
  String _search = '';
  String _eventFilter = 'all';
  String? _selectedUid;

  @override
  Widget build(BuildContext context) {
    final players = widget.service.players.where((p) {
      if (_search.trim().isNotEmpty) {
        final q = _search.trim().toLowerCase();
        final matchPlayer = p.username.toLowerCase().contains(q) ||
            p.email.toLowerCase().contains(q) ||
            (p.activeDeviceName?.toLowerCase().contains(q) ?? false);
        if (!matchPlayer) return false;
      }
      if (_eventFilter == 'online') return p.hasActiveDeviceRecently;
      if (_eventFilter == 'backup') return p.lastBackupAt != null;
      if (_eventFilter == 'restore') return p.lastRestoreAt != null;
      if (_eventFilter == 'device_transfer') {
        return p.recentLogs.any((l) => l.eventType == 'device_transfer');
      }
      return true;
    }).toList();

    final selected = players.where((p) => p.uid == _selectedUid).firstOrNull ??
        players.firstOrNull;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 960;
          final listPane = AppPaintedPanel(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppText(
                  text: 'Player Sync, Restore & Device Activity Monitor',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.accentGold,
                ),
                const SizedBox(height: 10),
                TextField(
                  onChanged: (v) => setState(() => _search = v),
                  decoration: const InputDecoration(
                    isDense: true,
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                    hintText: 'Search username, email, or device...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final entry in const [
                      ('all', 'All Players'),
                      ('online', 'Active Session'),
                      ('backup', 'Backed Up'),
                      ('restore', 'Restored'),
                      ('device_transfer', 'Device Transfers'),
                    ])
                      ChoiceChip(
                        label: Text(entry.$2),
                        selected: _eventFilter == entry.$1,
                        onSelected: (_) =>
                            setState(() => _eventFilter = entry.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: players.isEmpty
                      ? const Center(
                          child: AppText(
                            text: 'No player sync records match this filter.',
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        )
                      : ListView.builder(
                          itemCount: players.length,
                          itemBuilder: (_, idx) {
                            final p = players[idx];
                            final isSel = selected?.uid == p.uid;
                            return InkWell(
                              onTap: () => setState(() => _selectedUid = p.uid),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isSel
                                      ? AppColors.primaryBlue
                                          .withValues(alpha: 0.45)
                                      : AppColors.backgroundDark
                                          .withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSel
                                        ? AppColors.accentGold
                                        : Colors.white.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          p.hasActiveDeviceRecently
                                              ? Icons.circle
                                              : Icons.circle_outlined,
                                          size: 10,
                                          color: p.hasActiveDeviceRecently
                                              ? AppColors.success
                                              : AppColors.textSecondary,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: AppText(
                                            text:
                                                '${p.username} (Lv.${p.level})',
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        AppText(
                                          text:
                                              '${p.coins}c • ${p.gems}g',
                                          fontSize: 12,
                                          color: AppColors.accentGold,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    AppText(
                                      text: p.email.isEmpty ? p.uid : p.email,
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(height: 4),
                                    AppText(
                                      text:
                                          'Device: ${p.activeDeviceName ?? 'Not linked'} • Backup: ${_fmtNullable(p.lastBackupAt)}',
                                      fontSize: 11.5,
                                      color: AppColors.highlightCyan,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );

          final detailPane = _PlayerDetailPane(player: selected);

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 410, child: listPane),
                const SizedBox(width: 16),
                Expanded(child: detailPane),
              ],
            );
          }

          return Column(
            children: [
              SizedBox(height: 300, child: listPane),
              const SizedBox(height: 14),
              Expanded(child: detailPane),
            ],
          );
        },
      ),
    );
  }
}

class _PlayerDetailPane extends StatefulWidget {
  final PlayerMonitorRecord? player;

  const _PlayerDetailPane({required this.player});

  @override
  State<_PlayerDetailPane> createState() => _PlayerDetailPaneState();
}

class _PlayerDetailPaneState extends State<_PlayerDetailPane> {
  String _logType = 'all';

  @override
  Widget build(BuildContext context) {
    final p = widget.player;
    if (p == null) {
      return const AppPaintedPanel(
        padding: EdgeInsets.all(24),
        child: Center(
          child: AppText(
            text: 'Select a player on the left to inspect backups, restores, and device transfers.',
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    final filteredLogs = p.recentLogs.where((log) {
      if (_logType == 'all') return true;
      return log.eventType == _logType;
    }).toList();

    return AppPaintedPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: '${p.username} — Account Logs',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentGold,
                  ),
                  AppText(
                    text: '${p.email} • UID: ${p.uid}',
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _MiniInfo(
                    label: 'Active Device',
                    value: p.activeDeviceName ?? 'None',
                  ),
                  _MiniInfo(
                    label: 'Last Backup',
                    value: _fmtNullable(p.lastBackupAt),
                  ),
                  _MiniInfo(
                    label: 'Last Restore',
                    value: _fmtNullable(p.lastRestoreAt),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final entry in const [
                ('all', 'All Events'),
                ('backup', 'Backups'),
                ('restore', 'Restores'),
                ('device_transfer', 'Device Transfers'),
                ('achievement', 'Achievements'),
                ('security', 'Security'),
              ])
                ChoiceChip(
                  label: Text(entry.$2),
                  selected: _logType == entry.$1,
                  onSelected: (_) => setState(() => _logType = entry.$1),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: filteredLogs.isEmpty
                ? const Center(
                    child: AppText(
                      text:
                          'No synced activity logs of this type yet for this player.',
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  )
                : ListView.builder(
                    itemCount: filteredLogs.length,
                    itemBuilder: (_, idx) {
                      final log = filteredLogs[idx];
                      final badgeColor = switch (log.eventType) {
                        'backup' => AppColors.highlightCyan,
                        'restore' => AppColors.accentGold,
                        'device_transfer' => AppColors.accentAmber,
                        'security' => AppColors.error,
                        _ => AppColors.success,
                      };
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundDark.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: badgeColor.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: AppText(
                                text: log.eventType.toUpperCase(),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: badgeColor,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    text: log.title,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  const SizedBox(height: 2),
                                  AppText(
                                    text: log.details,
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(height: 3),
                                  AppText(
                                    text:
                                        '${_fmtNullable(log.createdAt)}${log.deviceId != null ? ' • Device ID: ${log.deviceId}' : ''}',
                                    fontSize: 11,
                                    color: Colors.white54,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _MiniInfo extends StatelessWidget {
  final String label;
  final String value;

  const _MiniInfo({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.backgroundDark.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: label,
            fontSize: 10.5,
            color: AppColors.textSecondary,
          ),
          AppText(
            text: value,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ],
      ),
    );
  }
}

String _fmtNullable(DateTime? dt) {
  if (dt == null) return 'Never';
  final local = dt.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
}
