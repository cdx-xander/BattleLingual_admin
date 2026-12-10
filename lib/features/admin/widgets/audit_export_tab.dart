import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/components/app_painted_button.dart';
import '../../../core/components/app_painted_panel.dart';
import '../../../core/components/app_text.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/admin_portal_service.dart';

class AuditExportTab extends StatefulWidget {
  final AdminPortalService service;

  const AuditExportTab({super.key, required this.service});

  @override
  State<AuditExportTab> createState() => _AuditExportTabState();
}

class _AuditExportTabState extends State<AuditExportTab> {
  String _search = '';

  Future<void> _copyTopicsJson() async {
    final jsonText = widget.service.exportTopicsJson();
    await Clipboard.setData(ClipboardData(text: jsonText));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied Topics & Vocabulary JSON to clipboard.'),
        backgroundColor: AppColors.primaryBlue,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final jsonPreview = service.exportTopicsJson();
    final logs = service.auditLogs.where((l) {
      if (_search.trim().isEmpty) return true;
      final q = _search.trim().toLowerCase();
      return l.action.toLowerCase().contains(q) ||
          l.actorEmail.toLowerCase().contains(q) ||
          l.details.toLowerCase().contains(q);
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 960;
          final auditPane = AppPaintedPanel(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const AppText(
                      text: 'Immutable Admin & Staff Audit Trail',
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.accentGold,
                    ),
                    SizedBox(
                      width: 260,
                      child: TextField(
                        onChanged: (v) => setState(() => _search = v),
                        decoration: const InputDecoration(
                          isDense: true,
                          prefixIcon: Icon(Icons.search_rounded, size: 18),
                          hintText: 'Filter action, actor, or details...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: logs.isEmpty
                      ? const Center(
                          child: AppText(
                            text: 'No matching audit records found.',
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        )
                      : ListView.builder(
                          itemCount: logs.length,
                          itemBuilder: (_, idx) {
                            final log = logs[idx];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.backgroundDark
                                    .withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.08),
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
                                      color: AppColors.primaryBlue
                                          .withValues(alpha: 0.4),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: AppText(
                                      text: log.action,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.highlightCyan,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        AppText(
                                          text: log.details,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        const SizedBox(height: 3),
                                        AppText(
                                          text:
                                              '${log.actorEmail} (${log.actorRole}) • ${_fmtAuditTime(log.createdAt)}',
                                          fontSize: 11.5,
                                          color: AppColors.textSecondary,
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

          final exportPane = AppPaintedPanel(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: AppText(
                        text: 'Topics JSON Export',
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.accentGold,
                      ),
                    ),
                    AppPaintedButton(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      backgroundColors: AppColors.paintedGoldBackgroundColor,
                      onPressed: _copyTopicsJson,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.copy_rounded,
                            color: AppColors.accentGold,
                            size: 16,
                          ),
                          SizedBox(width: 6),
                          AppText(
                            text: 'Copy JSON',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundDark.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        jsonPreview,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 3, child: auditPane),
                const SizedBox(width: 16),
                Expanded(flex: 2, child: exportPane),
              ],
            );
          }

          return Column(
            children: [
              Expanded(child: auditPane),
              const SizedBox(height: 14),
              SizedBox(height: 220, child: exportPane),
            ],
          );
        },
      ),
    );
  }
}

String _fmtAuditTime(DateTime dt) {
  final local = dt.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
}
