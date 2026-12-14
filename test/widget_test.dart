import 'dart:async';
import 'dart:convert';

import 'package:battlelingual_admin/core/models/admin_models.dart';
import 'package:battlelingual_admin/core/services/admin_portal_service.dart';
import 'package:battlelingual_admin/core/services/deepl_service.dart';
import 'package:battlelingual_admin/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class _FakeAdminBackend implements AdminBackend {
  AdminAuthUser? authUser;
  bool adminMarker = false;
  final Map<String, StaffAccount> staff = {};
  final Map<String, LanguageOption> languages = {};
  final Map<String, TopicPack> topics = {};
  final Map<String, PlayerMonitorRecord> players = {};
  final List<AdminAuditLog> audits = [];

  final StreamController<AdminAuthUser?> authCtrl =
      StreamController<AdminAuthUser?>.broadcast();
  final Map<String, StreamController<StaffAccount?>> staffWatchers = {};
  final StreamController<List<StaffAccount>> allStaffCtrl =
      StreamController<List<StaffAccount>>.broadcast();
  final StreamController<List<LanguageOption>> langCtrl =
      StreamController<List<LanguageOption>>.broadcast();
  final StreamController<List<TopicPack>> topicCtrl =
      StreamController<List<TopicPack>>.broadcast();
  final StreamController<List<PlayerMonitorRecord>> playerCtrl =
      StreamController<List<PlayerMonitorRecord>>.broadcast();
  final StreamController<List<AdminAuditLog>> auditCtrl =
      StreamController<List<AdminAuditLog>>.broadcast();

  void emitAll() {
    if (!allStaffCtrl.isClosed) {
      allStaffCtrl.add(staff.values.toList());
    }
    if (!langCtrl.isClosed) {
      langCtrl.add(languages.values.toList());
    }
    if (!topicCtrl.isClosed) {
      topicCtrl.add(topics.values.toList());
    }
    if (!playerCtrl.isClosed) {
      playerCtrl.add(players.values.toList());
    }
    if (!auditCtrl.isClosed) {
      auditCtrl.add(List<AdminAuditLog>.from(audits));
    }
    for (final entry in staffWatchers.entries) {
      if (!entry.value.isClosed) {
        entry.value.add(staff[entry.key]);
      }
    }
  }

  @override
  AdminAuthUser? get currentAuthUser => authUser;

  @override
  Stream<AdminAuthUser?> authStateChanges() => authCtrl.stream;

  @override
  Future<AdminAuthUser> signInWithGooglePopup() async {
    authUser ??= const AdminAuthUser(
      uid: 'uid_admin',
      email: 'admin@battlelingual.app',
      displayName: 'Lead Admin',
    );
    return authUser!;
  }

  @override
  Future<void> signOut() async {
    authUser = null;
    authCtrl.add(null);
  }

  @override
  Future<bool> isAdminInitialized() async => adminMarker;

  @override
  Future<void> initializeFirstAdmin(StaffAccount admin) async {
    if (adminMarker) throw StateError('Already initialized');
    adminMarker = true;
    staff[admin.uid] = admin;
    emitAll();
  }

  @override
  Future<void> ensureAdminMarker(String uid, String email) async {
    adminMarker = true;
  }

  @override
  Future<StaffAccount?> fetchStaffAccount(String uid) async => staff[uid];

  @override
  Stream<StaffAccount?> watchStaffAccount(String uid) {
    staffWatchers.putIfAbsent(
      uid,
      () => StreamController<StaffAccount?>.broadcast(),
    );
    scheduleMicrotask(() => staffWatchers[uid]?.add(staff[uid]));
    return staffWatchers[uid]!.stream;
  }

  @override
  Future<void> upsertStaffAccount(StaffAccount account) async {
    staff[account.uid] = account;
    emitAll();
  }

  @override
  Future<void> deleteStaffAccount(String uid) async {
    staff.remove(uid);
    emitAll();
  }

  @override
  Stream<List<StaffAccount>> watchAllStaffAccounts() {
    scheduleMicrotask(() => allStaffCtrl.add(staff.values.toList()));
    return allStaffCtrl.stream;
  }

  @override
  Stream<List<LanguageOption>> watchLanguages() {
    scheduleMicrotask(() => langCtrl.add(languages.values.toList()));
    return langCtrl.stream;
  }

  @override
  Future<void> upsertLanguage(LanguageOption lang) async {
    languages[lang.code] = lang;
    emitAll();
  }

  @override
  Stream<List<TopicPack>> watchTopics() {
    scheduleMicrotask(() => topicCtrl.add(topics.values.toList()));
    return topicCtrl.stream;
  }

  @override
  Future<void> upsertTopic(TopicPack topic) async {
    topics[topic.id] = topic;
    emitAll();
  }

  @override
  Future<void> deleteTopic(String topicId) async {
    topics.remove(topicId);
    emitAll();
  }

  @override
  Stream<List<PlayerMonitorRecord>> watchPlayers() {
    scheduleMicrotask(() => playerCtrl.add(players.values.toList()));
    return playerCtrl.stream;
  }

  @override
  Stream<List<AdminAuditLog>> watchAuditLogs() {
    scheduleMicrotask(() => auditCtrl.add(List<AdminAuditLog>.from(audits)));
    return auditCtrl.stream;
  }

  @override
  Future<void> appendAuditLog(AdminAuditLog log) async {
    audits.insert(0, log);
    emitAll();
  }
}

void main() {
  test('Admin bootstrap, staff approval & role editing, DeepL validation, and publish lifecycle', () async {
    final backend = _FakeAdminBackend();
    final deepl = DeepLService(
      customPost: (uri, {headers, body}) async {
        return http.Response(
          jsonEncode({
            'translations': [
              {'text': 'Mariposa', 'detected_source_language': 'EN'},
              {
                'text': 'Una mariposa azul voló cerca del campamento.',
                'detected_source_language': 'EN',
              },
            ],
          }),
          200,
        );
      },
    );

    final service = AdminPortalService.forTesting(backend: backend, deepl: deepl);
    addTearDown(service.dispose);
    await service.initialize();

    // 1. First admin bootstraps when none is registered yet.
    await service.signInWithGoogle();
    expect(service.adminInitialized, isFalse);
    final bootRes = await service.claimFirstAdmin();
    expect(bootRes.success, isTrue);
    expect(service.isAdmin, isTrue);

    // 2. Pending staff user requests access and waits until accepted.
    await backend.upsertStaffAccount(
      StaffAccount(
        uid: 'uid_staff_1',
        email: 'staff1@battlelingual.app',
        displayName: 'Maria',
        role: 'staff',
        status: 'pending',
        requestedAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(service.pendingStaffAccounts.length, 1);

    final acceptRes = await service.acceptStaffMember('uid_staff_1', role: 'staff');
    expect(acceptRes.success, isTrue);
    expect(backend.staff['uid_staff_1']!.isActive, isTrue);

    // Admin can edit role from staff to admin.
    final roleRes = await service.updateStaffRoleAndStatus(
      uid: 'uid_staff_1',
      role: 'admin',
      status: 'active',
    );
    expect(roleRes.success, isTrue);
    expect(backend.staff['uid_staff_1']!.role, 'admin');

    // 3. Create topic, test DeepL word + sentence translation & 4-word publish rule.
    final topicRes = await service.createTopic(
      id: 'nature',
      label: 'Nature',
      spanishTitle: 'Naturaleza',
    );
    expect(topicRes.success, isTrue);

    final tr = await service.translateWithDeepL(
      englishWord: 'Butterfly',
      exampleEnglish: 'A blue butterfly flew near camp.',
    );
    expect(tr.spanishWord, 'Mariposa');
    expect(tr.exampleSpanish, contains('mariposa'));

    // Reject incomplete word (missing phonetic).
    final badWord = await service.saveWordInTopic(
      topicId: 'nature',
      word: CuratedWord(
        id: 'w1',
        english: 'Butterfly',
        exampleEnglish: 'A blue butterfly flew near camp.',
        spanish: tr.spanishWord,
        exampleSpanish: tr.exampleSpanish,
        phonetic: '',
        partOfSpeech: 'Noun',
        deeplVerified: true,
        status: 'approved',
      ),
    );
    expect(badWord.success, isFalse);

    // Add 4 valid approved words then publish.
    for (int i = 1; i <= 4; i++) {
      final res = await service.saveWordInTopic(
        topicId: 'nature',
        word: CuratedWord(
          id: 'w$i',
          english: 'Word$i',
          exampleEnglish: 'English sample sentence $i.',
          spanish: 'Palabra$i',
          exampleSpanish: 'Oración de ejemplo $i.',
          phonetic: 'pah-LAH-$i',
          partOfSpeech: 'Noun',
          deeplVerified: true,
          status: i < 4 ? 'approved' : 'draft',
        ),
      );
      expect(res.success, isTrue);
    }

    // Only 3 approved so publishing must fail.
    final failPub = await service.publishTopic('nature');
    expect(failPub.success, isFalse);

    // Approve 4th word and publish -> version bumps to 2 & logs audit.
    await service.approveWord(topicId: 'nature', wordId: 'w4');
    final okPub = await service.publishTopic('nature');
    expect(okPub.success, isTrue);
    expect(backend.topics['nature']!.status, 'published');
    expect(backend.topics['nature']!.version, 2);
    expect(backend.audits.any((a) => a.action == 'TOPIC_PUBLISHED'), isTrue);

    // 4. Bulk JSON import validates missing fields, skips duplicates, fills DeepL, and bumps live version.
    final badJsonRes = await service.importWordsJsonToTopic(
      topicId: 'nature',
      rawJson: '{"broken": ',
    );
    expect(badJsonRes.success, isFalse);

    final incompleteApproveRes = await service.importWordsJsonToTopic(
      topicId: 'nature',
      rawJson: jsonEncode([
        {
          'english': 'Forest',
          'exampleEnglish': 'The forest glows at dawn.',
          'phonetic': 'BOHS-keh',
          'partOfSpeech': 'Noun',
        },
      ]),
      approveAll: true,
    );
    expect(incompleteApproveRes.success, isFalse);

    final batchDeepL = await service.translateMissingJsonWordsWithDeepL(
      topicId: 'nature',
      rawJson: jsonEncode([
        {
          'english': 'Forest',
          'exampleEnglish': 'The forest glows at dawn.',
          'phonetic': 'BOHS-keh',
          'partOfSpeech': 'Noun',
        },
        // Duplicate English word already present in nature should be skipped cleanly.
        {
          'english': 'Word1',
          'exampleEnglish': 'English sample sentence 1.',
          'spanish': 'Palabra1',
          'exampleSpanish': 'Oración de ejemplo 1.',
          'phonetic': 'pah-LAH-1',
          'partOfSpeech': 'Noun',
        },
      ]),
    );
    expect(batchDeepL.success, isTrue);

    final importOk = await service.importWordsJsonToTopic(
      topicId: 'nature',
      rawJson: batchDeepL.formattedJson,
      approveAll: true,
    );
    expect(importOk.success, isTrue, reason: importOk.message);
    expect(backend.topics['nature']!.words.any((w) => w.english == 'Forest'), isTrue);
    expect(backend.topics['nature']!.version, 3);
    expect(
      backend.audits.any((a) => a.action == 'WORDS_JSON_IMPORTED'),
      isTrue,
    );

    // 5. Topic iconImage validation and updateTopicDetails bumps live version.
    final badImgRes = await service.updateTopicDetails(
      topicId: 'nature',
      label: 'Nature',
      spanishTitle: 'Naturaleza',
      iconImage: 'not-a-valid-image',
    );
    expect(badImgRes.success, isFalse);

    const tinyPngDataUri =
        'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';
    final okImgRes = await service.updateTopicDetails(
      topicId: 'nature',
      label: 'Nature',
      spanishTitle: 'Naturaleza',
      iconImage: tinyPngDataUri,
    );
    expect(okImgRes.success, isTrue, reason: okImgRes.message);
    expect(backend.topics['nature']!.iconImage, tinyPngDataUri);
    expect(backend.topics['nature']!.version, 4);
    expect(
      backend.audits.any((a) => a.action == 'TOPIC_UPDATED'),
      isTrue,
    );
  });

  testWidgets('Admin dashboard renders BattleLingual UI and player backup/restore/device logs', (tester) async {
    tester.view.physicalSize = const Size(1366, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final now = DateTime.now().toUtc();
    final backend = _FakeAdminBackend()
      ..adminMarker = true
      ..authUser = const AdminAuthUser(
        uid: 'uid_admin',
        email: 'admin@battlelingual.app',
        displayName: 'Lead Admin',
      );
    backend.staff['uid_admin'] = StaffAccount(
      uid: 'uid_admin',
      email: 'admin@battlelingual.app',
      displayName: 'Lead Admin',
      role: 'admin',
      status: 'active',
      requestedAt: now,
      approvedBy: 'admin@battlelingual.app',
      updatedAt: now,
    );
    backend.staff['uid_pending'] = StaffAccount(
      uid: 'uid_pending',
      email: 'newstaff@battlelingual.app',
      displayName: 'Elena',
      role: 'staff',
      status: 'pending',
      requestedAt: now,
      updatedAt: now,
    );
    backend.players['player_1'] = PlayerMonitorRecord(
      uid: 'player_1',
      email: 'xander@example.com',
      username: 'Xander',
      coins: 900,
      gems: 250,
      exp: 120,
      level: 3,
      activeDeviceId: 'dev-pova-7',
      activeDeviceName: 'Tecno Pova 7',
      lastBackupAt: now,
      lastRestoreAt: now,
      sessionHeartbeatAt: now,
      updatedAt: now,
      recentLogs: [
        PlayerActivityEntry(
          eventType: 'device_transfer',
          title: 'Resumed Play on This Device',
          details: 'Transferred active play back from Pixel 8 to Tecno Pova 7.',
          deviceId: 'dev-pova-7',
          createdAt: now,
        ),
        PlayerActivityEntry(
          eventType: 'backup',
          title: 'Cloud Backup Completed',
          details: 'Backed up 900 coins, 250 gems.',
          deviceId: 'dev-pova-7',
          createdAt: now,
        ),
      ],
    );

    // Seed starter topics on auth vs dashboard -> verify game_logo.png & game backdrops render.
    final unauthService = AdminPortalService.forTesting(
      backend: _FakeAdminBackend(),
      deepl: const DeepLService(),
    );
    addTearDown(unauthService.dispose);
    await unauthService.initialize();
    await tester.pumpWidget(BattleLingualAdminApp(service: unauthService));
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == 'assets/game_logo.png',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == 'assets/splash.png',
      ),
      findsOneWidget,
    );

    final service = AdminPortalService.forTesting(
      backend: backend,
      deepl: const DeepLService(),
    );
    addTearDown(service.dispose);
    await service.initialize();
    await tester.pumpWidget(BattleLingualAdminApp(service: service));
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == 'assets/game_logo.png',
      ),
      findsOneWidget,
    );
    expect(find.text('BattleLingual'), findsOneWidget);
    expect(find.text('Seed Starter Spanish Topics'), findsOneWidget);

    // Navigate to Staff & Roles screen (shows pending badge & Elena request)
    await tester.tap(find.text('Staff & Roles'));
    await tester.pumpAndSettle();
    expect(find.text('Elena'), findsNWidgets(2));
    expect(find.text('Accept as Staff'), findsOneWidget);
    await tester.tap(find.text('Accept as Staff'));
    await tester.pumpAndSettle();
    expect(backend.staff['uid_pending']!.isActive, isTrue);

    // Navigate to Player Logs directory screen, then drill down into Xander's PlayerDetailScreen
    await tester.tap(find.text('Player Logs'));
    await tester.pumpAndSettle();
    expect(find.text('Players & Sync Monitor'), findsOneWidget);
    await tester.tap(find.text('Xander'));
    await tester.pumpAndSettle();
    expect(find.text('Xander — Account Logs'), findsOneWidget);
    expect(find.text('Resumed Play on This Device'), findsOneWidget);
    expect(find.text('Cloud Backup Completed'), findsOneWidget);

    // Navigate to Topics & Words screen, seed starter topics, open Animals topic -> TopicWordsScreen
    await tester.tap(find.text('Topics & Words'));
    await tester.pumpAndSettle();
    expect(find.text('Seed 7 Spanish Topics'), findsOneWidget);
    await tester.tap(find.text('Seed 7 Spanish Topics'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Animals'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Animals (Animales)'), findsOneWidget);

    // Open Topic Icon / Title dialog and attach a small icon image
    await tester.tap(find.byKey(const ValueKey('edit_topic_details_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Edit Topic & Icon Image'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('topic_image_url_input')),
      'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
    );
    await tester.tap(find.byKey(const ValueKey('topic_form_submit_btn')));
    await tester.pumpAndSettle();
    expect(backend.topics['animals']!.iconImage, startsWith('data:image/png;base64,'));

    // Open Add Word screen, test DeepL Settings sub-route preserves state, and navigate back
    await tester.tap(find.byKey(const ValueKey('add_word_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Add Word to Animals'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'English Word *'),
      'Butterfly',
    );
    await tester.tap(find.byKey(const ValueKey('word_editor_deepl_settings_btn')));
    await tester.pumpAndSettle();
    expect(find.text('DeepL Relay Settings'), findsOneWidget);
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Add Word to Animals'), findsOneWidget);
    expect(find.text('Butterfly'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // Open dedicated JSON Import screen & import sample JSON
    await tester.tap(find.byKey(const ValueKey('import_json_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Bulk Import JSON — Animals'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('load_sample_json_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('json_import_approve_btn')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.textContaining('Montaña'),
      220,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('curriculum_word_list')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.textContaining('Montaña'), findsOneWidget);

    // Verify tablet & mobile narrow responsive layouts have zero RenderFlex overflows across separate screens.
    tester.view.physicalSize = const Size(760, 780);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Audit Trail'));
    await tester.pumpAndSettle();
    expect(find.text('Immutable history of Administrator and Staff actions across the portal.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('JSON Export'));
    await tester.pumpAndSettle();
    expect(find.text('Copy JSON'), findsOneWidget);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DeepL Settings'));
    await tester.pumpAndSettle();
    expect(find.text('DeepL Relay Endpoint URL'), findsOneWidget);
  });
}
