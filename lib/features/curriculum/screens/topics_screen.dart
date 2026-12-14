import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/models/admin_models.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../core/widgets/admin_widgets.dart';
import '../widgets/topic_form_dialog.dart';

class TopicsScreen extends StatefulWidget {
  final AdminPortalService service;
  final ValueChanged<String> onSelectTopic;
  final VoidCallback onOpenDeepLSettings;

  const TopicsScreen({
    super.key,
    required this.service,
    required this.onSelectTopic,
    required this.onOpenDeepLSettings,
  });

  @override
  State<TopicsScreen> createState() => _TopicsScreenState();
}

class _TopicsScreenState extends State<TopicsScreen> {
  String _query = '';
  String _statusFilter = 'all';
  bool _seeding = false;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    showPortalNotice(context, message: msg, isError: isError);
  }

  Future<void> _seedStarterTopics() async {
    setState(() => _seeding = true);
    final res = await widget.service.seedStarterSpanishCurriculum();
    if (!mounted) return;
    setState(() => _seeding = false);
    _showSnack(res.message, isError: !res.success);
  }

  Future<void> _showCreateTopicDialog() async {
    final result = await showTopicFormDialog(context);
    if (result == null) return;
    final res = await widget.service.createTopic(
      id: result.id,
      label: result.label,
      spanishTitle: result.spanishTitle,
      iconImage: result.iconImage,
    );
    _showSnack(res.message, isError: !res.success);
    if (res.success && mounted) {
      final slug = result.id
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9_]+'), '_')
          .replaceAll(RegExp(r'^_+|_+$'), '');
      if (slug.isNotEmpty) {
        widget.onSelectTopic(slug);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final allTopics = widget.service.topics;
    final publishedCount = allTopics.where((t) => t.isPublished).length;
    final draftCount = allTopics.where((t) => !t.isPublished).length;

    final filtered = allTopics.where((t) {
      if (_statusFilter == 'published' && !t.isPublished) return false;
      if (_statusFilter == 'draft' && t.isPublished) return false;
      if (_query.trim().isNotEmpty) {
        final q = _query.trim().toLowerCase();
        return t.label.toLowerCase().contains(q) ||
            t.spanishTitle.toLowerCase().contains(q) ||
            t.id.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return AdminPageContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminPageHeader(
            title: 'Topics & Curriculum',
            subtitle:
                'Select a topic pack to manage words, run DeepL translations, or publish updates.',
            actions: [
              AdminButton(
                label: 'DeepL Settings',
                icon: Icons.tune_rounded,
                variant: AdminButtonVariant.outline,
                onPressed: widget.onOpenDeepLSettings,
              ),
              AdminButton(
                label: _seeding ? 'Seeding...' : 'Seed Starter Topics',
                icon: Icons.auto_fix_high_outlined,
                variant: AdminButtonVariant.secondary,
                loading: _seeding,
                onPressed: _seeding ? null : _seedStarterTopics,
              ),
              AdminButton(
                label: 'New Topic',
                icon: Icons.add_rounded,
                variant: AdminButtonVariant.primary,
                onPressed: _showCreateTopicDialog,
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (allTopics.isEmpty)
            AdminEmptyState(
              icon: Icons.menu_book_outlined,
              title: 'No Spanish Topics Yet',
              subtitle:
                  'Seed the 7 starter Spanish categories or create a custom topic pack to start adding words.',
              actions: [
                AdminButton(
                  label: 'Seed 7 Spanish Topics',
                  icon: Icons.auto_fix_high_outlined,
                  variant: AdminButtonVariant.primary,
                  loading: _seeding,
                  onPressed: _seeding ? null : _seedStarterTopics,
                ),
                AdminButton(
                  label: 'Create New Topic',
                  icon: Icons.add_rounded,
                  variant: AdminButtonVariant.secondary,
                  onPressed: _showCreateTopicDialog,
                ),
              ],
            )
          else ...[
            AdminCard(
              padding: const EdgeInsets.all(14),
              child: Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AdminFilterChips<String>(
                    selected: _statusFilter,
                    onSelected: (v) => setState(() => _statusFilter = v),
                    options: [
                      AdminFilterOption(
                        value: 'all',
                        label: 'All Topics',
                        count: allTopics.length,
                      ),
                      AdminFilterOption(
                        value: 'published',
                        label: 'Published',
                        count: publishedCount,
                      ),
                      AdminFilterOption(
                        value: 'draft',
                        label: 'Drafts',
                        count: draftCount,
                      ),
                    ],
                  ),
                  SizedBox(
                    width: 280,
                    child: AdminSearchField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _query = v),
                      hasText: _query.isNotEmpty,
                      onClear: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                      hintText: 'Filter topics by title or ID...',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (filtered.isEmpty)
              const AdminEmptyState(
                icon: Icons.search_off_rounded,
                title: 'No Matching Topics',
                subtitle: 'Try clearing the search box or switching status filters.',
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 980
                      ? 3
                      : constraints.maxWidth >= 620
                          ? 2
                          : 1;
                  final cardWidth =
                      ((constraints.maxWidth - (cols - 1) * 14) / cols)
                          .clamp(240.0, 600.0);
                  return Wrap(
                    key: const ValueKey('curriculum_topic_list'),
                    spacing: 14,
                    runSpacing: 14,
                    children: [
                      for (final topic in filtered)
                        SizedBox(
                          width: cardWidth,
                          child: _TopicCard(
                            topic: topic,
                            onTap: () => widget.onSelectTopic(topic.id),
                          ),
                        ),
                    ],
                  );
                },
              ),
          ],
        ],
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  final TopicPack topic;
  final VoidCallback onTap;

  const _TopicCard({required this.topic, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final total = topic.words.length;
    final approved = topic.approvedCount;
    final target = total < 4 ? 4 : total;
    final progress = (approved / target).clamp(0.0, 1.0);

    return AdminCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TopicIconAvatar(iconImage: topic.iconImage, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.adminTextPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      topic.spanishTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.highlightCyan,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AdminStatusPill(
                label: topic.isPublished ? 'LIVE v${topic.version}' : 'DRAFT',
                color: topic.isPublished
                    ? AppColors.success
                    : AppColors.accentAmber,
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: AppColors.adminSurfaceAlt,
              valueColor: AlwaysStoppedAnimation<Color>(
                approved >= 4 ? AppColors.success : AppColors.accentGold,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$approved approved • ${topic.draftCount} drafts • ID: ${topic.id}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.adminTextSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: AppColors.adminTextMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
