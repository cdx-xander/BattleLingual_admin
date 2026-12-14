import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../core/widgets/admin_widgets.dart';

class JsonImportScreen extends StatefulWidget {
  final AdminPortalService service;
  final String topicId;
  final VoidCallback onBack;

  const JsonImportScreen({
    super.key,
    required this.service,
    required this.topicId,
    required this.onBack,
  });

  @override
  State<JsonImportScreen> createState() => _JsonImportScreenState();
}

class _JsonImportScreenState extends State<JsonImportScreen> {
  static const String _sampleTemplate = '''[
  {
    "english": "Mountain",
    "exampleEnglish": "The mountain trail leads to the ancient castle.",
    "spanish": "Montaña",
    "exampleSpanish": "El sendero de la montaña lleva al castillo antiguo.",
    "phonetic": "mohn-TAH-nyah",
    "partOfSpeech": "Noun"
  },
  {
    "english": "River",
    "exampleEnglish": "Fresh water flows through the silver river.",
    "spanish": "Río",
    "exampleSpanish": "El agua fresca fluye por el río plateado.",
    "phonetic": "REE-oh",
    "partOfSpeech": "Noun"
  }
]''';

  final TextEditingController _jsonCtrl = TextEditingController();
  bool _translating = false;
  bool _importing = false;
  String? _statusMessage;
  bool _statusIsError = false;

  @override
  void dispose() {
    _jsonCtrl.dispose();
    super.dispose();
  }

  void _loadSample() {
    setState(() {
      _jsonCtrl.text = _sampleTemplate;
      _statusMessage = 'Sample JSON loaded. Review or add your own words.';
      _statusIsError = false;
    });
  }

  Future<void> _translateMissingWithDeepL() async {
    setState(() {
      _translating = true;
      _statusMessage = null;
    });
    final res = await widget.service.translateMissingJsonWordsWithDeepL(
      topicId: widget.topicId,
      rawJson: _jsonCtrl.text,
    );
    if (!mounted) return;
    setState(() {
      _translating = false;
      if (res.success) {
        _jsonCtrl.text = res.formattedJson;
      }
      _statusMessage = res.message;
      _statusIsError = !res.success;
    });
  }

  Future<void> _submitImport({required bool approveAll}) async {
    setState(() => _importing = true);
    final res = await widget.service.importWordsJsonToTopic(
      topicId: widget.topicId,
      rawJson: _jsonCtrl.text,
      approveAll: approveAll,
    );
    if (!mounted) return;
    setState(() => _importing = false);
    if (res.success) {
      showPortalNotice(context, message: res.message);
      widget.onBack();
    } else {
      setState(() {
        _statusMessage = res.message;
        _statusIsError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final topic = widget.service.topics
        .where((t) => t.id == widget.topicId)
        .firstOrNull;

    if (topic == null) {
      return AdminPageContainer(
        child: AdminEmptyState(
          icon: Icons.folder_off_outlined,
          title: 'Topic Not Found',
          subtitle: 'Return to Topics to select an active topic.',
          actions: [
            AdminButton(
              label: 'Back',
              icon: Icons.arrow_back_rounded,
              variant: AdminButtonVariant.primary,
              onPressed: widget.onBack,
            ),
          ],
        ),
      );
    }

    final preview = widget.service.previewWordsJsonImport(
      topicId: topic.id,
      rawJson: _jsonCtrl.text,
      approveAll: true,
    );
    final draftPreview = widget.service.previewWordsJsonImport(
      topicId: topic.id,
      rawJson: _jsonCtrl.text,
      approveAll: false,
    );

    return AdminPageContainer(
      scrollable: false,
      maxWidth: 980,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminPageHeader(
            title: 'Bulk Import JSON — ${topic.label}',
            subtitle:
                'Paste a JSON array of words (or a topic JSON object with "words": [...]). Fill missing Spanish entries with DeepL before approving.',
            actions: [
              AdminButton(
                key: const ValueKey('load_sample_json_btn'),
                label: 'Load Sample JSON',
                icon: Icons.description_outlined,
                variant: AdminButtonVariant.outline,
                onPressed: _loadSample,
              ),
              AdminButton(
                label: 'Back to Topic',
                icon: Icons.arrow_back_rounded,
                variant: AdminButtonVariant.secondary,
                onPressed: widget.onBack,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: AdminCard(
              backgroundColor: AppColors.adminSurfaceAlt,
              padding: const EdgeInsets.all(14),
              child: TextField(
                key: const ValueKey('json_import_input'),
                controller: _jsonCtrl,
                onChanged: (_) => setState(() => _statusMessage = null),
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12.5,
                  height: 1.45,
                  color: AppColors.adminTextPrimary,
                ),
                decoration: const InputDecoration(
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  hintText:
                      '[\n  {\n    "english": "Mountain",\n    "exampleEnglish": "Climb the mountain.",\n    "spanish": "Montaña",\n    "exampleSpanish": "Sube la montaña.",\n    "phonetic": "mohn-TAH-nyah",\n    "partOfSpeech": "Noun"\n  }\n]',
                  contentPadding: EdgeInsets.all(6),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _ValidationSummary(
            rawText: _jsonCtrl.text,
            approvePreview: preview,
            draftPreview: draftPreview,
          ),
          if (_statusMessage != null) ...[
            const SizedBox(height: 10),
            AdminNoticeBanner(
              icon: _statusIsError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: _statusIsError ? AppColors.error : AppColors.success,
              message: _statusMessage!,
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.end,
            children: [
              AdminButton(
                key: const ValueKey('deepl_batch_json_btn'),
                label: _translating
                    ? 'Translating...'
                    : 'Fill Missing ES (DeepL)',
                icon: Icons.auto_awesome_rounded,
                variant: AdminButtonVariant.secondary,
                loading: _translating,
                onPressed: (_translating || _importing)
                    ? null
                    : _translateMissingWithDeepL,
              ),
              AdminButton(
                key: const ValueKey('json_import_draft_btn'),
                label: 'Import as Drafts',
                variant: AdminButtonVariant.outline,
                onPressed: (_importing || !draftPreview.canImport)
                    ? null
                    : () => _submitImport(approveAll: false),
              ),
              AdminButton(
                key: const ValueKey('json_import_approve_btn'),
                label: 'Import & Approve (${preview.validWords.length})',
                icon: Icons.check_rounded,
                variant: AdminButtonVariant.primary,
                loading: _importing,
                onPressed: (_importing || !preview.canImport)
                    ? null
                    : () => _submitImport(approveAll: true),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ValidationSummary extends StatelessWidget {
  final String rawText;
  final JsonWordImportPreview approvePreview;
  final JsonWordImportPreview draftPreview;

  const _ValidationSummary({
    required this.rawText,
    required this.approvePreview,
    required this.draftPreview,
  });

  @override
  Widget build(BuildContext context) {
    if (rawText.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    final String summary;
    final Color color;
    final IconData icon;
    if (draftPreview.parseError != null) {
      summary = draftPreview.parseError!;
      color = AppColors.error;
      icon = Icons.error_outline_rounded;
    } else if (approvePreview.hasErrors) {
      summary =
          'Draft ready: ${draftPreview.validWords.length} • Approval issues: ${approvePreview.errors.first}';
      color = AppColors.accentAmber;
      icon = Icons.warning_amber_rounded;
    } else {
      final skipped = approvePreview.skippedDuplicates.length;
      summary =
          'Ready to import ${approvePreview.validWords.length} complete word(s)${skipped > 0 ? ' • $skipped duplicate(s) skipped' : ''}';
      color = AppColors.success;
      icon = Icons.check_circle_outline_rounded;
    }

    return AdminNoticeBanner(
      icon: icon,
      color: color,
      message: summary,
    );
  }
}
