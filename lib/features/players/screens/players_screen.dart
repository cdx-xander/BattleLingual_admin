import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/models/admin_models.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_widgets.dart';

class PlayersScreen extends StatefulWidget {
  final AdminPortalService service;
  final ValueChanged<String> onSelectPlayer;

  const PlayersScreen({
    super.key,
    required this.service,
    required this.onSelectPlayer,
  });

  @override
  State<PlayersScreen> createState() => _PlayersScreenState();
}

class _PlayersScreenState extends State<PlayersScreen> {
  String _search = '';
  String _eventFilter = 'all';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allPlayers = widget.service.players;
    final players = allPlayers.where((p) {
      if (_search.trim().isNotEmpty) {
        final q = _search.trim().toLowerCase();
        final match = p.username.toLowerCase().contains(q) ||
            p.email.toLowerCase().contains(q) ||
            (p.activeDeviceName?.toLowerCase().contains(q) ?? false);
        if (!match) return false;
      }
      if (_eventFilter == 'online') return p.hasActiveDeviceRecently;
      if (_eventFilter == 'backup') return p.lastBackupAt != null;
      if (_eventFilter == 'restore') return p.lastRestoreAt != null;
      if (_eventFilter == 'device_transfer') {
        return p.recentLogs.any((l) => l.eventType == 'device_transfer');
      }
      return true;
    }).toList();

    return AdminPageContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminPageHeader(
            title: 'Players & Sync Monitor',
            subtitle:
                'Select a player to view device history, cloud backups, restores, and transfer logs.',
            actions: [
              AdminStatusPill(
                label: '${allPlayers.length} Total Players',
                color: AppColors.highlightCyan,
              ),
            ],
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
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AdminFilterChips<String>(
                        selected: _eventFilter,
                        onSelected: (v) => setState(() => _eventFilter = v),
                        options: const [
                          AdminFilterOption(value: 'all', label: 'All'),
                          AdminFilterOption(
                            value: 'online',
                            label: 'Active Session',
                          ),
                          AdminFilterOption(value: 'backup', label: 'Backed Up'),
                          AdminFilterOption(value: 'restore', label: 'Restored'),
                          AdminFilterOption(
                            value: 'device_transfer',
                            label: 'Transfers',
                          ),
                        ],
                      ),
                      SizedBox(
                        width: 280,
                        child: AdminSearchField(
                          controller: _searchCtrl,
                          onChanged: (v) => setState(() => _search = v),
                          hasText: _search.isNotEmpty,
                          onClear: () {
                            _searchCtrl.clear();
                            setState(() => _search = '');
                          },
                          hintText: 'Search username, email, or device...',
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                if (players.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(36),
                    child: Text(
                      'No player sync records match this filter.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.adminTextSecondary,
                        fontSize: 13.5,
                      ),
                    ),
                  )
                else
                  for (int i = 0; i < players.length; i++) ...[
                    if (i > 0) const Divider(),
                    _PlayerDirectoryRow(
                      player: players[i],
                      onTap: () => widget.onSelectPlayer(players[i].uid),
                    ),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerDirectoryRow extends StatelessWidget {
  final PlayerMonitorRecord player;
  final VoidCallback onTap;

  const _PlayerDirectoryRow({required this.player, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final online = player.hasActiveDeviceRecently;
    return InkWell(
      onTap: onTap,
      hoverColor: AppColors.adminSurfaceHover.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Wrap(
          spacing: 16,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 230, maxWidth: 420),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: online
                            ? AppColors.success
                            : AppColors.adminTextMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              player.username,
                              style: const TextStyle(
                                color: AppColors.adminTextPrimary,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            AdminStatusPill(
                              label: 'Lv.${player.level}',
                              color: AppColors.accentGold,
                            ),
                            if (online)
                              const AdminStatusPill(
                                label: 'ACTIVE',
                                color: AppColors.success,
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          player.email.isEmpty ? player.uid : player.email,
                          style: const TextStyle(
                            color: AppColors.adminTextSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: 18,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Device: ${player.activeDeviceName ?? 'Not linked'}',
                      style: const TextStyle(
                        color: AppColors.adminTextPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      'Last Backup: ${formatAdminDateTime(player.lastBackupAt)}',
                      style: const TextStyle(
                        color: AppColors.adminTextMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset('assets/coin.png', width: 14, height: 14),
                    const SizedBox(width: 4),
                    Text(
                      '${player.coins}',
                      style: const TextStyle(
                        color: AppColors.accentGold,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Image.asset('assets/gem.png', width: 14, height: 14),
                    const SizedBox(width: 4),
                    Text(
                      '${player.gems}',
                      style: const TextStyle(
                        color: AppColors.highlightCyan,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${player.recentLogs.length} logs',
                      style: const TextStyle(
                        color: AppColors.adminTextSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.adminTextMuted,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
