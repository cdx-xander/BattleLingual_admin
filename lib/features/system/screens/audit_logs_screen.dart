import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_widgets.dart';

class AuditLogsScreen extends StatefulWidget {
  final AdminPortalService service;

  const AuditLogsScreen({super.key, required this.service});

  @override
  State<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends State<AuditLogsScreen> {
  String _search = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allLogs = widget.service.auditLogs;
    final logs = allLogs.where((l) {
      if (_search.trim().isEmpty) return true;
      final q = _search.trim().toLowerCase();
      return l.action.toLowerCase().contains(q) ||
          l.actorEmail.toLowerCase().contains(q) ||
          l.details.toLowerCase().contains(q);
    }).toList();

    return AdminPageContainer(
      scrollable: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminPageHeader(
            title: 'Audit Trail',
            subtitle:
                'Immutable history of Administrator and Staff actions across the portal.',
            actions: [
              AdminStatusPill(
                label: '${allLogs.length} Events',
                color: AppColors.highlightCyan,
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
                  hintText: 'Filter action, actor, or details...',
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: AdminCard(
              padding: EdgeInsets.zero,
              child: logs.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No matching audit records found.',
                          style: TextStyle(
                            color: AppColors.adminTextSecondary,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.zero,
                      itemCount: logs.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (_, idx) {
                        final log = logs[idx];
                        return AdminLogRow(
                          badgeLabel: log.action,
                          badgeColor: AppColors.highlightCyan,
                          details: log.details,
                          meta:
                              '${log.actorEmail} (${log.actorRole}) • ${formatAdminDateTime(log.createdAt, includeSeconds: true)}',
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
