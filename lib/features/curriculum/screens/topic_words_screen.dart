import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/models/admin_models.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../core/widgets/admin_widgets.dart';
import '../widgets/topic_form_dialog.dart';

class TopicWordsScreen extends StatefulWidget {
  final AdminPortalService service;
  final String topicId;
  final VoidCallback onBack;
  final VoidCallback onAddWord;
  final ValueChanged<String> onEditWord;
  final VoidCallback onImportJson;

  const TopicWordsScreen({
    super.key,
    required this.service,
    required this.topicId,
    required this.onBack,
    required this.onAddWord,
    required this.onEditWord,
    required this.onImportJson,
  });

  @override
  State<TopicWordsScreen> createState() => _TopicWordsScreenState();
}

class _TopicWordsScreenState extends State<TopicWordsScreen> {
  String _wordQuery = '';
  String _wordStatusFilter = 'all';
  final TextEditingController _wordSearchCtrl = TextEditingController();

  @override
  void dispose() {
    _wordSearchCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    showPortalNotice(context, message: msg, isError: isError);
  }

  Future<void> _editTopicDetails(TopicPack topic) async {
    final result = await showTopicFormDialog(context, existingTopic: topic);
    if (result == null) return;
    final res = await widget.service.updateTopicDetails(
      topicId: topic.id,
      label: result.label,
      spanishTitle: result.spanishTitle,
      iconImage: result.iconImage,
    );
    _showSnack(res.message, isError: !res.success);
  }

  Future<void> _deleteWord(TopicPack topic, CuratedWord word) async {
    final ok = await showAdminConfirmDialog(
      context,
      title: 'Delete "${word.english}"?',
      message:
          'Remove "${word.spanish} = ${word.english}" from ${topic.label}?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    final res = await widget.service.deleteWord(
      topicId: topic.id,
      wordId: word.id,
    );
    _showSnack(res.message, isError: !res.success);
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
          subtitle: 'This topic pack is no longer available.',
          actions: [
            AdminButton(
              label: 'Back to Topics',
              icon: Icons.arrow_back_rounded,
              variant: AdminButtonVariant.primary,
              onPressed: widget.onBack,
            ),
          ],
        ),
      );
    }

    final publishError = topic.publishValidationError;
    final filteredWords = topic.words.where((w) {
      if (_wordStatusFilter == 'approved' && !w.isApproved) return false;
      if (_wordStatusFilter == 'draft' && w.isApproved) return false;
      if (_wordQuery.trim().isNotEmpty) {
        final q = _wordQuery.trim().toLowerCase();
        return w.spanish.toLowerCase().contains(q) ||
            w.english.toLowerCase().contains(q) ||
            w.phonetic.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return AdminPageContainer(
      scrollable: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminPageHeader(
            leading: TopicIconAvatar(iconImage: topic.iconImage, size: 46),
            title: '${topic.label} (${topic.spanishTitle})',
            subtitle:
                'ID: ${topic.id} • ${topic.approvedCount} approved • ${topic.draftCount} drafts • ${topic.words.length} total',
            actions: [
              AdminStatusPill(
                label: topic.isPublished ? 'LIVE v${topic.version}' : 'DRAFT',
                color: topic.isPublished
                    ? AppColors.success
                    : AppColors.accentAmber,
              ),
              AdminButton(
                key: const ValueKey('edit_topic_details_btn'),
                label: 'Topic Icon / Title',
                icon: Icons.image_rounded,
                variant: AdminButtonVariant.outline,
                onPressed: () => _editTopicDetails(topic),
              ),
              AdminButton(
                key: const ValueKey('import_json_btn'),
                label: 'Import JSON',
                icon: Icons.data_object_rounded,
                variant: AdminButtonVariant.outline,
                onPressed: widget.onImportJson,
              ),
              if (topic.isPublished)
                AdminButton(
                  label: 'Move to Draft',
                  variant: AdminButtonVariant.outline,
                  onPressed: () async {
                    final res = await widget.service.unpublishTopic(topic.id);
                    _showSnack(res.message, isError: !res.success);
                  },
                ),
              AdminButton(
                label: topic.isPublished
                    ? 'Push Update (v${topic.version + 1})'
                    : 'Publish Live',
                icon: Icons.cloud_upload_outlined,
                variant: publishError == null
                    ? AdminButtonVariant.success
                    : AdminButtonVariant.secondary,
                onPressed: () async {
                  final res = await widget.service.publishTopic(topic.id);
                  _showSnack(res.message, isError: !res.success);
                },
              ),
              AdminButton(
                key: const ValueKey('add_word_btn'),
                label: 'Add Word',
                icon: Icons.add_rounded,
                variant: AdminButtonVariant.primary,
                onPressed: widget.onAddWord,
              ),
            ],
          ),
          if (publishError != null) ...[
            const SizedBox(height: 14),
            AdminNoticeBanner(
              icon: Icons.info_outline_rounded,
              color: AppColors.accentAmber,
              message: publishError,
            ),
          ],
          const SizedBox(height: 16),
          Expanded(
            child: AdminCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AdminFilterChips<String>(
                          selected: _wordStatusFilter,
                          onSelected: (v) =>
                              setState(() => _wordStatusFilter = v),
                          options: [
                            AdminFilterOption(
                              value: 'all',
                              label: 'All Words',
                              count: topic.words.length,
                            ),
                            AdminFilterOption(
                              value: 'approved',
                              label: 'Approved',
                              count: topic.approvedCount,
                            ),
                            AdminFilterOption(
                              value: 'draft',
                              label: 'Drafts',
                              count: topic.draftCount,
                            ),
                          ],
                        ),
                        SizedBox(
                          width: 280,
                          child: AdminSearchField(
                            controller: _wordSearchCtrl,
                            onChanged: (v) => setState(() => _wordQuery = v),
                            hasText: _wordQuery.isNotEmpty,
                            onClear: () {
                              _wordSearchCtrl.clear();
                              setState(() => _wordQuery = '');
                            },
                            hintText: 'Search ${topic.label} (ES, EN, phonetic)...',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    child: filteredWords.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                topic.words.isEmpty
                                    ? 'No words added yet. Click "Add Word" or "Import JSON" above.'
                                    : 'No matching words in this filter.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.adminTextSecondary,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          )
                        : ListView.separated(
                            key: const ValueKey('curriculum_word_list'),
                            padding: EdgeInsets.zero,
                            itemCount: filteredWords.length,
                            separatorBuilder: (_, _) => const Divider(),
                            itemBuilder: (_, idx) {
                              final w = filteredWords[idx];
                              return _WordRow(
                                word: w,
                                onApprove: w.isApproved
                                    ? null
                                    : () async {
                                        final res = await widget.service
                                            .approveWord(
                                          topicId: topic.id,
                                          wordId: w.id,
                                        );
                                        _showSnack(
                                          res.message,
                                          isError: !res.success,
                                        );
                                      },
                                onEdit: () => widget.onEditWord(w.id),
                                onDelete: () => _deleteWord(topic, w),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WordRow extends StatelessWidget {
  final CuratedWord word;
  final VoidCallback? onApprove;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _WordRow({
    required this.word,
    required this.onApprove,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${word.spanish} = ${word.english}',
              style: const TextStyle(
                color: AppColors.adminTextPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '[${word.phonetic}] • ${word.partOfSpeech}',
              style: const TextStyle(
                color: AppColors.highlightCyan,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (word.deeplVerified)
              const AdminStatusPill(
                label: 'DeepL',
                icon: Icons.verified_rounded,
                color: AppColors.highlightCyan,
              ),
            AdminStatusPill(
              label: word.isApproved ? 'APPROVED' : 'DRAFT',
              color: word.isApproved ? AppColors.success : AppColors.accentAmber,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'ES: ${word.exampleSpanish}',
          style: const TextStyle(
            color: AppColors.adminTextPrimary,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'EN: ${word.exampleEnglish}',
          style: const TextStyle(
            color: AppColors.adminTextSecondary,
            fontSize: 12.5,
          ),
        ),
      ],
    );

    final actions = Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        if (onApprove != null)
          AdminButton(
            label: 'Approve',
            compact: true,
            variant: AdminButtonVariant.success,
            onPressed: onApprove,
          ),
        AdminIconButton(
          icon: Icons.edit_outlined,
          tooltip: 'Edit word',
          color: AppColors.highlightCyan,
          onPressed: onEdit,
        ),
        AdminIconButton(
          icon: Icons.delete_outline_rounded,
          tooltip: 'Delete word',
          danger: true,
          onPressed: onDelete,
        ),
      ],
    );

    return InkWell(
      onTap: onEdit,
      hoverColor: AppColors.adminSurfaceHover.withValues(alpha: 0.4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 540) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  details,
                  const SizedBox(height: 10),
                  actions,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: details),
                const SizedBox(width: 12),
                actions,
              ],
            );
          },
        ),
      ),
    );
  }
}
