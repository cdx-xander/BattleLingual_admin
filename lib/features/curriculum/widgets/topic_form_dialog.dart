import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/models/admin_models.dart';
import '../../../core/utils/topic_image_picker.dart';
import '../../../core/widgets/admin_widgets.dart';

class TopicFormResult {
  final String id;
  final String label;
  final String spanishTitle;
  final String iconImage;

  const TopicFormResult({
    required this.id,
    required this.label,
    required this.spanishTitle,
    required this.iconImage,
  });
}

/// Shared dialog for creating a new topic or adding/updating a topic's title & small icon image.
Future<TopicFormResult?> showTopicFormDialog(
  BuildContext context, {
  TopicPack? existingTopic,
}) {
  return showDialog<TopicFormResult>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    builder: (ctx) => _TopicFormDialog(existingTopic: existingTopic),
  );
}

class _TopicFormDialog extends StatefulWidget {
  final TopicPack? existingTopic;

  const _TopicFormDialog({this.existingTopic});

  @override
  State<_TopicFormDialog> createState() => _TopicFormDialogState();
}

class _TopicFormDialogState extends State<_TopicFormDialog> {
  late final TextEditingController _idCtrl;
  late final TextEditingController _labelCtrl;
  late final TextEditingController _spanishCtrl;
  late final TextEditingController _urlCtrl;
  String _iconImage = '';

  bool get _isEditing => widget.existingTopic != null;
  bool get _hasUploadedDataUri =>
      _iconImage.trim().toLowerCase().startsWith('data:image/');

  @override
  void initState() {
    super.initState();
    final t = widget.existingTopic;
    _idCtrl = TextEditingController(text: t?.id ?? '');
    _labelCtrl = TextEditingController(text: t?.label ?? '');
    _spanishCtrl = TextEditingController(text: t?.spanishTitle ?? '');
    _iconImage = t?.iconImage ?? '';
    _urlCtrl = TextEditingController(
      text: _hasUploadedDataUri ? '' : _iconImage,
    );
  }

  @override
  void dispose() {
    _idCtrl.dispose();
    _labelCtrl.dispose();
    _spanishCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await pickTopicIconImage();
    if (!mounted || picked == null) return;
    setState(() {
      _iconImage = picked;
      _urlCtrl.clear();
    });
  }

  void _clearImage() {
    setState(() {
      _iconImage = '';
      _urlCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.adminSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.adminBorder, width: 1),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEditing ? 'Edit Topic & Icon Image' : 'Create New Topic Pack',
                style: const TextStyle(
                  color: AppColors.adminTextPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _isEditing
                    ? 'Update the topic title or attach a small icon image for the mobile app.'
                    : 'Topics start as drafts until at least 4 approved words are ready. Icon image is optional.',
                style: const TextStyle(
                  color: AppColors.adminTextSecondary,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 16),
              if (!_isEditing) ...[
                TextField(
                  controller: _idCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Topic ID (e.g. food_drinks)',
                  ),
                ),
                const SizedBox(height: 12),
              ] else ...[
                Text(
                  'Topic ID: ${widget.existingTopic!.id}',
                  style: const TextStyle(
                    color: AppColors.adminTextMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _labelCtrl,
                decoration: const InputDecoration(
                  labelText: 'English Title (e.g. Food & Drinks)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _spanishCtrl,
                decoration: const InputDecoration(
                  labelText: 'Spanish Title (e.g. Comida y Bebidas)',
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.adminSurfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.adminBorder, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        TopicIconAvatar(iconImage: _iconImage, size: 48),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Topic Icon Image (Optional)',
                                style: TextStyle(
                                  color: AppColors.adminTextPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _iconImage.trim().isEmpty
                                    ? 'No image set yet — uses default icon in mobile app.'
                                    : _hasUploadedDataUri
                                        ? 'Custom icon image uploaded (resized for fast sync).'
                                        : 'Using image URL for mobile app icon.',
                                style: const TextStyle(
                                  color: AppColors.adminTextSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        AdminButton(
                          key: const ValueKey('topic_upload_image_btn'),
                          label: 'Upload Image',
                          icon: Icons.upload_rounded,
                          compact: true,
                          variant: AdminButtonVariant.secondary,
                          onPressed: _pickImage,
                        ),
                        if (_iconImage.trim().isNotEmpty)
                          AdminButton(
                            key: const ValueKey('topic_clear_image_btn'),
                            label: 'Use Default Icon',
                            compact: true,
                            variant: AdminButtonVariant.outline,
                            onPressed: _clearImage,
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const ValueKey('topic_image_url_input'),
                      controller: _urlCtrl,
                      onChanged: (v) => setState(() => _iconImage = v.trim()),
                      decoration: const InputDecoration(
                        labelText: 'Or paste Image URL (https://...)',
                        hintText: 'Leave blank to use uploaded image or default icon',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.end,
                children: [
                  AdminButton(
                    label: 'Cancel',
                    variant: AdminButtonVariant.outline,
                    onPressed: () => Navigator.pop(context),
                  ),
                  AdminButton(
                    key: const ValueKey('topic_form_submit_btn'),
                    label: _isEditing ? 'Save Topic Changes' : 'Create Draft Topic',
                    variant: AdminButtonVariant.primary,
                    onPressed: () => Navigator.pop(
                      context,
                      TopicFormResult(
                        id: _idCtrl.text,
                        label: _labelCtrl.text,
                        spanishTitle: _spanishCtrl.text,
                        iconImage: _iconImage,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
