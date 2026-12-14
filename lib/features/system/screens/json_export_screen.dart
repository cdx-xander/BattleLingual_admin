import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../core/widgets/admin_widgets.dart';

class JsonExportScreen extends StatelessWidget {
  final AdminPortalService service;

  const JsonExportScreen({super.key, required this.service});

  Future<void> _copyTopicsJson(BuildContext context) async {
    final jsonText = service.exportTopicsJson();
    await Clipboard.setData(ClipboardData(text: jsonText));
    if (!context.mounted) return;
    showPortalNotice(
      context,
      message: 'Copied Topics & Vocabulary JSON to clipboard.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final jsonPreview = service.exportTopicsJson();
    final totalWords =
        service.topics.fold<int>(0, (sum, t) => sum + t.words.length);

    return AdminPageContainer(
      scrollable: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminPageHeader(
            title: 'JSON Export',
            subtitle:
                'Full export bundle of configured languages, topics, and vocabulary entries.',
            actions: [
              AdminStatusPill(
                label: '${service.topics.length} Topics • $totalWords Words',
                color: AppColors.highlightCyan,
              ),
              AdminButton(
                label: 'Copy JSON',
                icon: Icons.copy_rounded,
                variant: AdminButtonVariant.primary,
                onPressed: () => _copyTopicsJson(context),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: AdminCard(
              backgroundColor: AppColors.adminSurfaceAlt,
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: SelectableText(
                  jsonPreview,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12.5,
                    height: 1.5,
                    color: AppColors.adminTextSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
