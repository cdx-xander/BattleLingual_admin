import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../core/utils/date_formatters.dart';
import '../../curriculum/screens/json_import_screen.dart';
import '../../curriculum/screens/topic_words_screen.dart';
import '../../curriculum/screens/topics_screen.dart';
import '../../curriculum/screens/word_editor_screen.dart';
import '../../overview/screens/overview_screen.dart';
import '../../players/screens/player_detail_screen.dart';
import '../../players/screens/players_screen.dart';
import '../../staff/screens/staff_management_screen.dart';
import '../../system/screens/audit_logs_screen.dart';
import '../../system/screens/deepl_settings_screen.dart';
import '../../system/screens/json_export_screen.dart';
import '../widgets/portal_sidebar.dart';
import '../widgets/portal_top_bar.dart';

enum _CurriculumSubPage {
  wordEditor,
  jsonImport,
}

class AdminDashboardScreen extends StatefulWidget {
  final AdminPortalService service;

  const AdminDashboardScreen({super.key, required this.service});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  String _sectionId = 'overview';
  String? _selectedTopicId;
  _CurriculumSubPage? _curriculumSubPage;
  String? _editingWordId;
  String? _selectedPlayerUid;
  bool _deeplOverlayFromCurriculum = false;

  List<PortalNavGroup> _buildNavGroups(AdminPortalService service) {
    final pendingCount = service.pendingStaffAccounts.length;
    return [
      const PortalNavGroup(
        heading: 'WORKSPACE',
        items: [
          PortalNavItem(
            id: 'overview',
            label: 'Overview',
            icon: Icons.dashboard_outlined,
          ),
          PortalNavItem(
            id: 'curriculum',
            label: 'Topics & Words',
            icon: Icons.menu_book_outlined,
          ),
        ],
      ),
      if (service.isAdmin)
        PortalNavGroup(
          heading: 'ADMINISTRATION',
          items: [
            PortalNavItem(
              id: 'staff',
              label: 'Staff & Roles',
              icon: Icons.badge_outlined,
              badgeCount: pendingCount,
            ),
            const PortalNavItem(
              id: 'players',
              label: 'Player Logs',
              icon: Icons.devices_outlined,
            ),
          ],
        ),
      const PortalNavGroup(
        heading: 'SYSTEM & DATA',
        items: [
          PortalNavItem(
            id: 'audit',
            label: 'Audit Trail',
            icon: Icons.receipt_long_outlined,
          ),
          PortalNavItem(
            id: 'export',
            label: 'JSON Export',
            icon: Icons.data_object_rounded,
          ),
          PortalNavItem(
            id: 'deepl_settings',
            label: 'DeepL Settings',
            icon: Icons.tune_rounded,
          ),
        ],
      ),
    ];
  }

  void _selectSection(String sectionId) {
    widget.service.recordActivity();
    setState(() {
      _sectionId = sectionId;
      _selectedTopicId = null;
      _curriculumSubPage = null;
      _editingWordId = null;
      _selectedPlayerUid = null;
      _deeplOverlayFromCurriculum = false;
    });
  }

  void _openTopic(String topicId) {
    widget.service.recordActivity();
    setState(() {
      _sectionId = 'curriculum';
      _selectedTopicId = topicId;
      _curriculumSubPage = null;
      _editingWordId = null;
      _deeplOverlayFromCurriculum = false;
    });
  }

  void _openWordEditor(String topicId, {String? wordId}) {
    widget.service.recordActivity();
    setState(() {
      _sectionId = 'curriculum';
      _selectedTopicId = topicId;
      _curriculumSubPage = _CurriculumSubPage.wordEditor;
      _editingWordId = wordId;
      _deeplOverlayFromCurriculum = false;
    });
  }

  void _openJsonImport(String topicId) {
    widget.service.recordActivity();
    setState(() {
      _sectionId = 'curriculum';
      _selectedTopicId = topicId;
      _curriculumSubPage = _CurriculumSubPage.jsonImport;
      _editingWordId = null;
      _deeplOverlayFromCurriculum = false;
    });
  }

  void _openDeepLOverlayFromCurriculum() {
    widget.service.recordActivity();
    setState(() => _deeplOverlayFromCurriculum = true);
  }

  void _openPlayer(String uid) {
    widget.service.recordActivity();
    setState(() {
      _sectionId = 'players';
      _selectedPlayerUid = uid;
      _deeplOverlayFromCurriculum = false;
    });
  }

  void _popSubScreen() {
    widget.service.recordActivity();
    setState(() {
      if (_sectionId == 'curriculum') {
        if (_deeplOverlayFromCurriculum) {
          _deeplOverlayFromCurriculum = false;
        } else if (_curriculumSubPage != null) {
          _curriculumSubPage = null;
          _editingWordId = null;
        } else {
          _selectedTopicId = null;
        }
      } else if (_sectionId == 'players') {
        _selectedPlayerUid = null;
      }
    });
  }

  String _effectiveSectionId(List<PortalNavGroup> groups) {
    final ids = groups.expand((g) => g.items).map((i) => i.id).toSet();
    return ids.contains(_sectionId) ? _sectionId : 'overview';
  }

  List<PortalBreadcrumb> _buildBreadcrumbs(
    String activeSection,
    AdminPortalService service,
  ) {
    switch (activeSection) {
      case 'overview':
        return [const PortalBreadcrumb(label: 'Overview')];
      case 'curriculum':
        final crumbs = <PortalBreadcrumb>[
          PortalBreadcrumb(
            label: 'Topics & Words',
            onTap: (_selectedTopicId == null && !_deeplOverlayFromCurriculum)
                ? null
                : () => _selectSection('curriculum'),
          ),
        ];
        if (_selectedTopicId != null) {
          final topic = service.topics
              .where((t) => t.id == _selectedTopicId)
              .firstOrNull;
          crumbs.add(
            PortalBreadcrumb(
              label: topic?.label ?? _selectedTopicId!,
              onTap: (_curriculumSubPage == null && !_deeplOverlayFromCurriculum)
                  ? null
                  : () => _openTopic(_selectedTopicId!),
            ),
          );
          if (_curriculumSubPage == _CurriculumSubPage.wordEditor) {
            crumbs.add(
              PortalBreadcrumb(
                label: _editingWordId == null ? 'Add Word' : 'Edit Word',
                onTap: _deeplOverlayFromCurriculum
                    ? () => setState(() => _deeplOverlayFromCurriculum = false)
                    : null,
              ),
            );
          } else if (_curriculumSubPage == _CurriculumSubPage.jsonImport) {
            crumbs.add(const PortalBreadcrumb(label: 'Import JSON'));
          }
        }
        if (_deeplOverlayFromCurriculum) {
          crumbs.add(const PortalBreadcrumb(label: 'DeepL Settings'));
        }
        return crumbs;
      case 'staff':
        return [const PortalBreadcrumb(label: 'Staff & Roles')];
      case 'players':
        final crumbs = <PortalBreadcrumb>[
          PortalBreadcrumb(
            label: 'Player Logs',
            onTap: _selectedPlayerUid == null
                ? null
                : () => _selectSection('players'),
          ),
        ];
        if (_selectedPlayerUid != null) {
          final player = service.players
              .where((p) => p.uid == _selectedPlayerUid)
              .firstOrNull;
          crumbs.add(
            PortalBreadcrumb(
              label: player?.username ?? _selectedPlayerUid!,
            ),
          );
        }
        return crumbs;
      case 'audit':
        return [const PortalBreadcrumb(label: 'Audit Trail')];
      case 'export':
        return [const PortalBreadcrumb(label: 'JSON Export')];
      case 'deepl_settings':
        return [const PortalBreadcrumb(label: 'DeepL Settings')];
      default:
        return [const PortalBreadcrumb(label: 'Overview')];
    }
  }

  List<Page<void>> _buildPages(
    String activeSection,
    AdminPortalService service,
  ) {
    final Widget rootScreen = switch (activeSection) {
      'overview' => OverviewScreen(
          service: service,
          onOpenSection: _selectSection,
          onOpenTopic: _openTopic,
        ),
      'curriculum' => TopicsScreen(
          service: service,
          onSelectTopic: _openTopic,
          onOpenDeepLSettings: _openDeepLOverlayFromCurriculum,
        ),
      'staff' => StaffManagementScreen(service: service),
      'players' => PlayersScreen(
          service: service,
          onSelectPlayer: _openPlayer,
        ),
      'audit' => AuditLogsScreen(service: service),
      'export' => JsonExportScreen(service: service),
      'deepl_settings' => DeepLSettingsScreen(service: service),
      _ => OverviewScreen(
          service: service,
          onOpenSection: _selectSection,
          onOpenTopic: _openTopic,
        ),
    };

    final pages = <Page<void>>[
      MaterialPage<void>(
        key: ValueKey('section_$activeSection'),
        child: rootScreen,
      ),
    ];

    if (activeSection == 'curriculum' && _selectedTopicId != null) {
      final topicId = _selectedTopicId!;
      pages.add(
        MaterialPage<void>(
          key: ValueKey('topic_words_$topicId'),
          child: TopicWordsScreen(
            service: service,
            topicId: topicId,
            onBack: () => _selectSection('curriculum'),
            onAddWord: () => _openWordEditor(topicId),
            onEditWord: (wordId) => _openWordEditor(topicId, wordId: wordId),
            onImportJson: () => _openJsonImport(topicId),
          ),
        ),
      );

      if (_curriculumSubPage == _CurriculumSubPage.wordEditor) {
        pages.add(
          MaterialPage<void>(
            key: ValueKey('word_editor_${topicId}_${_editingWordId ?? "new"}'),
            child: WordEditorScreen(
              service: service,
              topicId: topicId,
              editingWordId: _editingWordId,
              onBack: () => _openTopic(topicId),
              onOpenDeepLSettings: _openDeepLOverlayFromCurriculum,
            ),
          ),
        );
      } else if (_curriculumSubPage == _CurriculumSubPage.jsonImport) {
        pages.add(
          MaterialPage<void>(
            key: ValueKey('json_import_$topicId'),
            child: JsonImportScreen(
              service: service,
              topicId: topicId,
              onBack: () => _openTopic(topicId),
            ),
          ),
        );
      }
    }

    if (activeSection == 'curriculum' && _deeplOverlayFromCurriculum) {
      pages.add(
        MaterialPage<void>(
          key: const ValueKey('curriculum_deepl_settings'),
          child: DeepLSettingsScreen(
            service: service,
            onBack: () => setState(() => _deeplOverlayFromCurriculum = false),
          ),
        ),
      );
    }

    if (activeSection == 'players' && _selectedPlayerUid != null) {
      final uid = _selectedPlayerUid!;
      pages.add(
        MaterialPage<void>(
          key: ValueKey('player_detail_$uid'),
          child: PlayerDetailScreen(
            service: service,
            playerUid: uid,
            onBack: () => _selectSection('players'),
          ),
        ),
      );
    }

    return pages;
  }

  void _handlePageRemoved(Page<Object?> page) {
    final key = page.key;
    if (key is! ValueKey<String>) return;
    final val = key.value;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (val == 'curriculum_deepl_settings') {
        if (_deeplOverlayFromCurriculum) {
          setState(() => _deeplOverlayFromCurriculum = false);
        }
      } else if (val.startsWith('word_editor_') ||
          val.startsWith('json_import_')) {
        if (_curriculumSubPage != null) {
          setState(() {
            _curriculumSubPage = null;
            _editingWordId = null;
          });
        }
      } else if (val.startsWith('topic_words_')) {
        if (_selectedTopicId != null) {
          setState(() {
            _selectedTopicId = null;
            _curriculumSubPage = null;
            _editingWordId = null;
          });
        }
      } else if (val.startsWith('player_detail_')) {
        if (_selectedPlayerUid != null) {
          setState(() => _selectedPlayerUid = null);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final staff = service.currentStaff;
    final navGroups = _buildNavGroups(service);
    final activeSection = _effectiveSectionId(navGroups);
    final breadcrumbs = _buildBreadcrumbs(activeSection, service);
    final pages = _buildPages(activeSection, service);
    final canPopSubScreen = pages.length > 1;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => service.recordActivity(),
      onPointerHover: (_) => service.recordActivity(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 960;
          return Scaffold(
            backgroundColor: AppColors.adminBg,
            drawer: isDesktop
                ? null
                : Drawer(
                    backgroundColor: AppColors.adminSidebar,
                    width: 256,
                    child: PortalSidebar(
                      groups: navGroups,
                      activeSection: activeSection,
                      onSelect: (id) {
                        _selectSection(id);
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
            body: SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isDesktop)
                    SizedBox(
                      width: 236,
                      child: PortalSidebar(
                        groups: navGroups,
                        activeSection: activeSection,
                        onSelect: _selectSection,
                      ),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PortalTopBar(
                          showMenuButton: !isDesktop,
                          canGoBack: canPopSubScreen,
                          onBack: _popSubScreen,
                          breadcrumbs: breadcrumbs,
                          roleLabel: (staff?.role ?? 'staff').toUpperCase(),
                          displayName: staff?.displayName ?? 'Operator',
                          idleCountdown:
                              formatIdleCountdown(service.remainingIdleDuration),
                          onSignOut: () => service.signOut(),
                        ),
                        Expanded(
                          child: Navigator(
                            pages: pages,
                            onDidRemovePage: _handlePageRemoved,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
