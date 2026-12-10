import 'package:flutter/material.dart';

import '../../../core/components/app_painted_button.dart';
import '../../../core/components/app_painted_panel.dart';
import '../../../core/components/app_text.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/admin_models.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../core/services/deepl_service.dart';

class CurriculumDeepLTab extends StatefulWidget {
  final AdminPortalService service;

  const CurriculumDeepLTab({super.key, required this.service});

  @override
  State<CurriculumDeepLTab> createState() => _CurriculumDeepLTabState();
}

class _CurriculumDeepLTabState extends State<CurriculumDeepLTab> {
  String? _selectedTopicId;
  String? _editingWordId;

  final _englishCtrl = TextEditingController();
  final _exampleEnCtrl = TextEditingController();
  final _spanishCtrl = TextEditingController();
  final _exampleEsCtrl = TextEditingController();
  final _phoneticCtrl = TextEditingController();
  String _partOfSpeech = 'Noun';
  bool _deeplVerified = false;
  bool _translating = false;
  bool _savingWord = false;

  static const _partsOfSpeech = [
    'Noun',
    'Verb',
    'Adjective',
    'Greeting',
    'Number',
    'Phrase',
    'Interjection',
    'Adverb',
  ];

  @override
  void dispose() {
    _englishCtrl.dispose();
    _exampleEnCtrl.dispose();
    _spanishCtrl.dispose();
    _exampleEsCtrl.dispose();
    _phoneticCtrl.dispose();
    super.dispose();
  }

  void _clearWordForm() {
    setState(() {
      _editingWordId = null;
      _englishCtrl.clear();
      _exampleEnCtrl.clear();
      _spanishCtrl.clear();
      _exampleEsCtrl.clear();
      _phoneticCtrl.clear();
      _partOfSpeech = 'Noun';
      _deeplVerified = false;
    });
  }

  void _loadWordForEdit(CuratedWord w) {
    setState(() {
      _editingWordId = w.id;
      _englishCtrl.text = w.english;
      _exampleEnCtrl.text = w.exampleEnglish;
      _spanishCtrl.text = w.spanish;
      _exampleEsCtrl.text = w.exampleSpanish;
      _phoneticCtrl.text = w.phonetic;
      _partOfSpeech = _partsOfSpeech.contains(w.partOfSpeech)
          ? w.partOfSpeech
          : 'Noun';
      _deeplVerified = w.deeplVerified;
    });
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.error : AppColors.primaryBlue,
      ),
    );
  }

  Future<void> _translateWithDeepL() async {
    setState(() => _translating = true);
    try {
      final res = await widget.service.translateWithDeepL(
        englishWord: _englishCtrl.text,
        exampleEnglish: _exampleEnCtrl.text,
      );
      if (!mounted) return;
      setState(() {
        _spanishCtrl.text = res.spanishWord;
        if (res.exampleSpanish.isNotEmpty) {
          _exampleEsCtrl.text = res.exampleSpanish;
        }
        _deeplVerified = true;
      });
      _showSnack('Translated and verified via DeepL (${res.detectedSourceLang} -> ES).');
    } on DeepLException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (e) {
      _showSnack('DeepL translation failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _translating = false);
    }
  }

  Future<void> _saveWord(TopicPack topic, {required bool approve}) async {
    setState(() => _savingWord = true);
    final wordId = _editingWordId ??
        '${topic.id}_${DateTime.now().millisecondsSinceEpoch}';
    final word = CuratedWord(
      id: wordId,
      english: _englishCtrl.text.trim(),
      exampleEnglish: _exampleEnCtrl.text.trim(),
      spanish: _spanishCtrl.text.trim(),
      exampleSpanish: _exampleEsCtrl.text.trim(),
      phonetic: _phoneticCtrl.text.trim(),
      partOfSpeech: _partOfSpeech,
      deeplVerified: _deeplVerified,
      status: approve ? 'approved' : 'draft',
    );
    final res = await widget.service.saveWordInTopic(
      topicId: topic.id,
      word: word,
    );
    if (!mounted) return;
    setState(() => _savingWord = false);
    _showSnack(res.message, isError: !res.success);
    if (res.success) {
      _clearWordForm();
    }
  }

  Future<void> _showCreateTopicDialog() async {
    final idCtrl = TextEditingController();
    final labelCtrl = TextEditingController();
    final spanishCtrl = TextEditingController();
    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.backgroundDark,
        title: const AppText(
          text: 'Create New Topic Pack',
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: AppColors.accentGold,
        ),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: idCtrl,
                decoration: const InputDecoration(
                  labelText: 'Topic ID (e.g. food_drinks)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(
                  labelText: 'English Title (e.g. Food & Drinks)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: spanishCtrl,
                decoration: const InputDecoration(
                  labelText: 'Spanish Title (e.g. Comida y Bebidas)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Create Draft Topic'),
          ),
        ],
      ),
    );
    if (created == true) {
      final res = await widget.service.createTopic(
        id: idCtrl.text,
        label: labelCtrl.text,
        spanishTitle: spanishCtrl.text,
      );
      _showSnack(res.message, isError: !res.success);
      if (res.success) {
        setState(() {
          _selectedTopicId = idCtrl.text
              .trim()
              .toLowerCase()
              .replaceAll(RegExp(r'[^a-z0-9_]+'), '_');
        });
      }
    }
    idCtrl.dispose();
    labelCtrl.dispose();
    spanishCtrl.dispose();
  }

  Future<void> _showDeepLConfigDialog() async {
    final urlCtrl = TextEditingController(text: widget.service.deeplEndpoint);
    final keyCtrl =
        TextEditingController(text: widget.service.deeplApiKeyOverride);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.backgroundDark,
        title: const AppText(
          text: 'DeepL API Relay Settings',
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: AppColors.accentGold,
        ),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppText(
                text:
                    'For security, DeepL API keys live in the relay server (`dart run tool/deepl_relay.dart` on port 8787) rather than Firebase Hosting JS. Override the relay URL below if deployed to Cloud Functions / Cloud Run.',
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(
                  labelText: 'DeepL Relay Endpoint URL',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: keyCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Optional DeepL Auth Key Override (leave blank if set in relay env)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save Settings'),
          ),
        ],
      ),
    );
    if (saved == true) {
      widget.service.configureDeepL(
        endpoint: urlCtrl.text,
        apiKeyOverride: keyCtrl.text,
      );
      _showSnack('DeepL relay settings updated.');
    }
    urlCtrl.dispose();
    keyCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final topics = service.topics;
    final selectedTopic =
        topics.where((t) => t.id == _selectedTopicId).firstOrNull ??
            topics.firstOrNull;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 980;
          final topicListPane = AppPaintedPanel(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: AppText(
                        text: 'Curriculum Topics',
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.accentGold,
                      ),
                    ),
                    IconButton(
                      tooltip: 'DeepL Relay Settings',
                      onPressed: _showDeepLConfigDialog,
                      icon: const Icon(
                        Icons.settings_ethernet_rounded,
                        color: AppColors.highlightCyan,
                        size: 20,
                      ),
                    ),
                    IconButton(
                      tooltip: 'New Topic',
                      onPressed: _showCreateTopicDialog,
                      icon: const Icon(
                        Icons.add_box_rounded,
                        color: AppColors.accentGold,
                        size: 22,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: topics.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const AppText(
                                text: 'No topics yet.',
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(height: 10),
                              AppPaintedButton(
                                height: 42,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                backgroundColors:
                                    AppColors.paintedGoldBackgroundColor,
                                onPressed: () async {
                                  final res = await service
                                      .seedStarterSpanishCurriculum();
                                  _showSnack(
                                    res.message,
                                    isError: !res.success,
                                  );
                                },
                                child: const AppText(
                                  text: 'Seed 7 Spanish Topics',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: topics.length,
                          itemBuilder: (_, idx) {
                            final t = topics[idx];
                            final selected = selectedTopic?.id == t.id;
                            return InkWell(
                              onTap: () {
                                setState(() {
                                  _selectedTopicId = t.id;
                                  _editingWordId = null;
                                });
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.primaryBlue
                                          .withValues(alpha: 0.45)
                                      : AppColors.backgroundDark
                                          .withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.accentGold
                                        : Colors.white.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: AppText(
                                            text: t.label,
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: (t.isPublished
                                                    ? AppColors.success
                                                    : AppColors.accentAmber)
                                                .withValues(alpha: 0.2),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: AppText(
                                            text: t.isPublished
                                                ? 'LIVE v${t.version}'
                                                : 'DRAFT',
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: t.isPublished
                                                ? AppColors.success
                                                : AppColors.accentAmber,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    AppText(
                                      text:
                                          '${t.spanishTitle} • ${t.approvedCount} approved / ${t.words.length} total',
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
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

          final editorPane = selectedTopic == null
              ? const AppPaintedPanel(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: AppText(
                      text: 'Create or select a topic on the left to manage words.',
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildTopicHeader(selectedTopic),
                      const SizedBox(height: 14),
                      _buildWordComposer(selectedTopic),
                      const SizedBox(height: 14),
                      _buildWordList(selectedTopic),
                    ],
                  ),
                );

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 320, child: topicListPane),
                const SizedBox(width: 16),
                Expanded(child: editorPane),
              ],
            );
          }

          return Column(
            children: [
              SizedBox(height: 220, child: topicListPane),
              const SizedBox(height: 14),
              Expanded(child: editorPane),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTopicHeader(TopicPack topic) {
    final publishError = topic.publishValidationError;
    return AppPaintedPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: '${topic.label} (${topic.spanishTitle})',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentGold,
                  ),
                  AppText(
                    text:
                        'ID: ${topic.id} • Version ${topic.version} • ${topic.approvedCount} approved (${topic.draftCount} drafts)',
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (topic.isPublished)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: AppPaintedButton(
                        height: 42,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        onPressed: () async {
                          final res =
                              await widget.service.unpublishTopic(topic.id);
                          _showSnack(res.message, isError: !res.success);
                        },
                        child: const AppText(
                          text: 'Move to Draft',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accentAmber,
                        ),
                      ),
                    ),
                  AppPaintedButton(
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    backgroundColors: publishError == null
                        ? AppColors.paintedGoldBackgroundColor
                        : null,
                    onPressed: () async {
                      final res = await widget.service.publishTopic(topic.id);
                      _showSnack(res.message, isError: !res.success);
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_upload_rounded,
                          color: publishError == null
                              ? AppColors.accentGold
                              : AppColors.textSecondary,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        AppText(
                          text: topic.isPublished
                              ? 'Push Update (v${topic.version + 1})'
                              : 'Publish Live to App',
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (publishError != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.accentAmber.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.accentAmber.withValues(alpha: 0.55),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.accentAmber,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppText(
                      text: publishError,
                      fontSize: 12.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWordComposer(TopicPack topic) {
    final isEditing = _editingWordId != null;
    return AppPaintedPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.translate_rounded,
                color: AppColors.highlightCyan,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppText(
                  text: isEditing
                      ? 'Edit Word in ${topic.label}'
                      : 'Add New Word with DeepL (All Fields Required)',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (_deeplVerified)
                const Chip(
                  avatar: Icon(
                    Icons.verified_rounded,
                    size: 16,
                    color: AppColors.success,
                  ),
                  label: Text('DeepL Verified'),
                ),
              if (isEditing)
                TextButton(
                  onPressed: _clearWordForm,
                  child: const Text('Cancel Edit'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _englishCtrl,
                  onChanged: (_) => setState(() => _deeplVerified = false),
                  decoration: const InputDecoration(
                    labelText: 'English Word *',
                    hintText: 'e.g. Butterfly',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _exampleEnCtrl,
                  onChanged: (_) => setState(() => _deeplVerified = false),
                  decoration: const InputDecoration(
                    labelText: 'Sample English Sentence *',
                    hintText: 'e.g. A blue butterfly landed on the flower.',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppPaintedButton(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                backgroundColors: AppColors.paintedGoldBackgroundColor,
                onPressed: _translating ? null : _translateWithDeepL,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_translating)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.accentGold,
                        size: 18,
                      ),
                    const SizedBox(width: 8),
                    AppText(
                      text: _translating
                          ? 'Translating with DeepL...'
                          : 'Translate EN -> ES with DeepL',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ],
                ),
              ),
              AppText(
                text: 'Relay: ${widget.service.deeplEndpoint}',
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _spanishCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Spanish Word *',
                    hintText: 'e.g. Mariposa',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _exampleEsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Sample Spanish Sentence *',
                    hintText: 'e.g. Una mariposa azul se posó en la flor.',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _phoneticCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Pronunciation Guide *',
                    hintText: 'e.g. mah-ree-POH-sah',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _partOfSpeech,
                  dropdownColor: AppColors.backgroundDark,
                  decoration: const InputDecoration(
                    labelText: 'Part of Speech *',
                    border: OutlineInputBorder(),
                  ),
                  items: _partsOfSpeech
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _partOfSpeech = v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              AppPaintedButton(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                onPressed:
                    _savingWord ? null : () => _saveWord(topic, approve: false),
                child: const AppText(
                  text: 'Save as Draft',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              AppPaintedButton(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                backgroundColors: AppColors.paintedGoldBackgroundColor,
                onPressed:
                    _savingWord ? null : () => _saveWord(topic, approve: true),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.success,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    AppText(
                      text: isEditing ? 'Update & Approve Word' : 'Save & Approve Word',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWordList(TopicPack topic) {
    return AppPaintedPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: 'Vocabulary Entries (${topic.words.length})',
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.accentGold,
          ),
          const SizedBox(height: 10),
          if (topic.words.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: AppText(
                text: 'No words added to this topic yet.',
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            )
          else
            ...topic.words.map((w) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.backgroundDark.withValues(alpha: 0.52),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: (w.isApproved
                            ? AppColors.success
                            : AppColors.accentAmber)
                        .withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            AppText(
                              text: '${w.spanish}  =  ${w.english}',
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.accentGold,
                            ),
                            AppText(
                              text: '[${w.phonetic}] • ${w.partOfSpeech}',
                              fontSize: 12,
                              color: AppColors.highlightCyan,
                            ),
                            if (w.deeplVerified)
                              const Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text('DeepL'),
                              ),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text(
                                w.isApproved ? 'APPROVED' : 'DRAFT',
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!w.isApproved)
                              TextButton.icon(
                                onPressed: () async {
                                  final res = await widget.service.approveWord(
                                    topicId: topic.id,
                                    wordId: w.id,
                                  );
                                  _showSnack(
                                    res.message,
                                    isError: !res.success,
                                  );
                                },
                                icon: const Icon(
                                  Icons.check_rounded,
                                  color: AppColors.success,
                                  size: 18,
                                ),
                                label: const Text('Approve'),
                              ),
                            IconButton(
                              tooltip: 'Edit Word',
                              onPressed: () => _loadWordForEdit(w),
                              icon: const Icon(
                                Icons.edit_rounded,
                                color: AppColors.highlightCyan,
                                size: 19,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Delete Word',
                              onPressed: () async {
                                final res = await widget.service.deleteWord(
                                  topicId: topic.id,
                                  wordId: w.id,
                                );
                                _showSnack(res.message, isError: !res.success);
                              },
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.error,
                                size: 19,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    AppText(
                      text: 'ES: ${w.exampleSpanish}',
                      fontSize: 12.5,
                      color: AppColors.textPrimary,
                    ),
                    AppText(
                      text: 'EN: ${w.exampleEnglish}',
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
