import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/models/admin_models.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../core/services/deepl_service.dart';
import '../../../core/widgets/admin_widgets.dart';

class WordEditorScreen extends StatefulWidget {
  final AdminPortalService service;
  final String topicId;
  final String? editingWordId;
  final VoidCallback onBack;
  final VoidCallback onOpenDeepLSettings;

  const WordEditorScreen({
    super.key,
    required this.service,
    required this.topicId,
    this.editingWordId,
    required this.onBack,
    required this.onOpenDeepLSettings,
  });

  @override
  State<WordEditorScreen> createState() => _WordEditorScreenState();
}

class _WordEditorScreenState extends State<WordEditorScreen> {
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

  final _englishCtrl = TextEditingController();
  final _exampleEnCtrl = TextEditingController();
  final _spanishCtrl = TextEditingController();
  final _exampleEsCtrl = TextEditingController();
  final _phoneticCtrl = TextEditingController();

  String _partOfSpeech = 'Noun';
  bool _deeplVerified = false;
  bool _translating = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final topic = widget.service.topics
        .where((t) => t.id == widget.topicId)
        .firstOrNull;
    final word = topic?.words
        .where((w) => w.id == widget.editingWordId)
        .firstOrNull;
    if (word != null) {
      _englishCtrl.text = word.english;
      _exampleEnCtrl.text = word.exampleEnglish;
      _spanishCtrl.text = word.spanish;
      _exampleEsCtrl.text = word.exampleSpanish;
      _phoneticCtrl.text = word.phonetic;
      _partOfSpeech = _partsOfSpeech.contains(word.partOfSpeech)
          ? word.partOfSpeech
          : 'Noun';
      _deeplVerified = word.deeplVerified;
    }
  }

  @override
  void dispose() {
    _englishCtrl.dispose();
    _exampleEnCtrl.dispose();
    _spanishCtrl.dispose();
    _exampleEsCtrl.dispose();
    _phoneticCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    showPortalNotice(context, message: msg, isError: isError);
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
      _showSnack(
        'Translated and verified via DeepL (${res.detectedSourceLang} -> ES).',
      );
    } on DeepLException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (e) {
      _showSnack('DeepL translation failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _translating = false);
    }
  }

  Future<void> _saveWord(TopicPack topic, {required bool approve}) async {
    setState(() => _saving = true);
    final wordId = widget.editingWordId ??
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
    setState(() => _saving = false);
    _showSnack(res.message, isError: !res.success);
    if (res.success) {
      widget.onBack();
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

    final isEditing = widget.editingWordId != null;

    return AdminPageContainer(
      maxWidth: 840,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminPageHeader(
            title: isEditing
                ? 'Edit Word in ${topic.label}'
                : 'Add Word to ${topic.label}',
            subtitle:
                'Enter the English word and sentence, translate with DeepL, and verify all fields before approving.',
            actions: [
              if (_deeplVerified)
                const AdminStatusPill(
                  label: 'DeepL Verified',
                  icon: Icons.verified_rounded,
                  color: AppColors.success,
                ),
              AdminButton(
                key: const ValueKey('word_editor_deepl_settings_btn'),
                label: 'DeepL Settings',
                icon: Icons.tune_rounded,
                variant: AdminButtonVariant.outline,
                compact: true,
                onPressed: widget.onOpenDeepLSettings,
              ),
              AdminButton(
                label: 'Back to Words',
                icon: Icons.arrow_back_rounded,
                variant: AdminButtonVariant.outline,
                compact: true,
                onPressed: widget.onBack,
              ),
            ],
          ),
          const SizedBox(height: 18),
          AdminCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '1. English Source',
                  style: TextStyle(
                    color: AppColors.adminTextPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _englishCtrl,
                  onChanged: (_) => setState(() => _deeplVerified = false),
                  decoration: const InputDecoration(
                    labelText: 'English Word *',
                    hintText: 'e.g. Butterfly',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _exampleEnCtrl,
                  onChanged: (_) => setState(() => _deeplVerified = false),
                  decoration: const InputDecoration(
                    labelText: 'Sample English Sentence *',
                    hintText: 'e.g. A blue butterfly landed on the flower.',
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AdminButton(
                      label: _translating
                          ? 'Translating...'
                          : 'Translate EN -> ES with DeepL',
                      icon: Icons.auto_awesome_rounded,
                      variant: AdminButtonVariant.secondary,
                      loading: _translating,
                      onPressed: _translating ? null : _translateWithDeepL,
                    ),
                    Text(
                      'Relay: ${widget.service.deeplEndpoint}',
                      style: const TextStyle(
                        color: AppColors.adminTextMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 18),
                const Text(
                  '2. Spanish Translation & Phonetics',
                  style: TextStyle(
                    color: AppColors.adminTextPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _spanishCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Spanish Word *',
                    hintText: 'e.g. Mariposa',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _exampleEsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Sample Spanish Sentence *',
                    hintText: 'e.g. Una mariposa azul se posó en la flor.',
                  ),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final phoneticField = TextField(
                      controller: _phoneticCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Pronunciation Guide *',
                        hintText: 'e.g. mah-ree-POH-sah',
                      ),
                    );
                    final posField = DropdownButtonFormField<String>(
                      initialValue: _partOfSpeech,
                      isExpanded: true,
                      dropdownColor: AppColors.adminSurface,
                      decoration: const InputDecoration(
                        labelText: 'Part of Speech *',
                      ),
                      items: _partsOfSpeech
                          .map(
                            (p) => DropdownMenuItem(value: p, child: Text(p)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _partOfSpeech = v);
                      },
                    );
                    if (constraints.maxWidth >= 500) {
                      return Row(
                        children: [
                          Expanded(flex: 3, child: phoneticField),
                          const SizedBox(width: 12),
                          Expanded(flex: 2, child: posField),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        phoneticField,
                        const SizedBox(height: 12),
                        posField,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),
                const Divider(),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.end,
                  children: [
                    AdminButton(
                      label: 'Cancel',
                      variant: AdminButtonVariant.outline,
                      onPressed: widget.onBack,
                    ),
                    AdminButton(
                      label: 'Save as Draft',
                      variant: AdminButtonVariant.secondary,
                      loading: _saving,
                      onPressed: _saving
                          ? null
                          : () => _saveWord(topic, approve: false),
                    ),
                    AdminButton(
                      label: isEditing
                          ? 'Update & Approve'
                          : 'Save & Approve Word',
                      icon: Icons.check_circle_outline_rounded,
                      variant: AdminButtonVariant.primary,
                      loading: _saving,
                      onPressed: _saving
                          ? null
                          : () => _saveWord(topic, approve: true),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
