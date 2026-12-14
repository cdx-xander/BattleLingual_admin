import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/admin_models.dart';
import 'deepl_service.dart';

class AdminAuthUser {
  final String uid;
  final String email;
  final String displayName;

  const AdminAuthUser({
    required this.uid,
    required this.email,
    required this.displayName,
  });
}

class AdminActionResult {
  final bool success;
  final String message;

  const AdminActionResult({
    required this.success,
    required this.message,
  });
}

class JsonWordImportPreview {
  final List<CuratedWord> validWords;
  final List<String> skippedDuplicates;
  final List<String> errors;
  final String? parseError;

  const JsonWordImportPreview({
    this.validWords = const [],
    this.skippedDuplicates = const [],
    this.errors = const [],
    this.parseError,
  });

  bool get hasErrors => parseError != null || errors.isNotEmpty;
  bool get canImport => !hasErrors && validWords.isNotEmpty;
}

abstract class AdminBackend {
  AdminAuthUser? get currentAuthUser;
  Stream<AdminAuthUser?> authStateChanges();
  Future<AdminAuthUser> signInWithGooglePopup();
  Future<void> signOut();

  Future<bool> isAdminInitialized();
  Future<void> initializeFirstAdmin(StaffAccount admin);
  Future<void> ensureAdminMarker(String uid, String email);

  Future<StaffAccount?> fetchStaffAccount(String uid);
  Stream<StaffAccount?> watchStaffAccount(String uid);
  Future<void> upsertStaffAccount(StaffAccount account);
  Future<void> deleteStaffAccount(String uid);
  Stream<List<StaffAccount>> watchAllStaffAccounts();

  Stream<List<LanguageOption>> watchLanguages();
  Future<void> upsertLanguage(LanguageOption lang);

  Stream<List<TopicPack>> watchTopics();
  Future<void> upsertTopic(TopicPack topic);
  Future<void> deleteTopic(String topicId);

  Stream<List<PlayerMonitorRecord>> watchPlayers();

  Stream<List<AdminAuditLog>> watchAuditLogs();
  Future<void> appendAuditLog(AdminAuditLog log);
}

class _FirebaseAdminBackend implements AdminBackend {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  AdminAuthUser? get currentAuthUser {
    final user = _auth.currentUser;
    if (user == null) return null;
    return AdminAuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? user.email ?? 'BattleLingual User',
    );
  }

  @override
  Stream<AdminAuthUser?> authStateChanges() {
    return _auth.authStateChanges().map((user) {
      if (user == null) return null;
      return AdminAuthUser(
        uid: user.uid,
        email: user.email ?? '',
        displayName: user.displayName ?? user.email ?? 'BattleLingual User',
      );
    });
  }

  @override
  Future<AdminAuthUser> signInWithGooglePopup() async {
    final provider = GoogleAuthProvider()
      ..addScope('email')
      ..setCustomParameters({'prompt': 'select_account'});
    final cred = await _auth.signInWithPopup(provider);
    final user = cred.user;
    if (user == null) {
      throw StateError('Google sign-in did not return an account.');
    }
    return AdminAuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? user.email ?? 'BattleLingual User',
    );
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<bool> isAdminInitialized() async {
    final snap =
        await _firestore.collection('config').doc('admin_initialized').get();
    return snap.exists;
  }

  @override
  Future<void> initializeFirstAdmin(StaffAccount admin) async {
    final markerRef =
        _firestore.collection('config').doc('admin_initialized');
    final staffRef = _firestore.collection('staff_accounts').doc(admin.uid);

    await _firestore.runTransaction((txn) async {
      final marker = await txn.get(markerRef);
      if (marker.exists) {
        throw StateError('An administrator account is already registered.');
      }
      txn.set(staffRef, admin.toMap());
      txn.set(markerRef, {
        'initializedAt': DateTime.now().toUtc().toIso8601String(),
        'firstAdminUid': admin.uid,
        'firstAdminEmail': admin.email,
      });
    });
  }

  @override
  Future<void> ensureAdminMarker(String uid, String email) async {
    final markerRef =
        _firestore.collection('config').doc('admin_initialized');
    final snap = await markerRef.get();
    if (!snap.exists) {
      await markerRef.set({
        'initializedAt': DateTime.now().toUtc().toIso8601String(),
        'firstAdminUid': uid,
        'firstAdminEmail': email,
      });
    }
  }

  @override
  Future<StaffAccount?> fetchStaffAccount(String uid) async {
    final snap = await _firestore.collection('staff_accounts').doc(uid).get();
    if (!snap.exists || snap.data() == null) return null;
    return StaffAccount.fromMap(snap.data()!, fallbackUid: uid);
  }

  @override
  Stream<StaffAccount?> watchStaffAccount(String uid) {
    return _firestore
        .collection('staff_accounts')
        .doc(uid)
        .snapshots()
        .map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return StaffAccount.fromMap(snap.data()!, fallbackUid: uid);
    });
  }

  @override
  Future<void> upsertStaffAccount(StaffAccount account) async {
    await _firestore
        .collection('staff_accounts')
        .doc(account.uid)
        .set(account.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteStaffAccount(String uid) async {
    await _firestore.collection('staff_accounts').doc(uid).delete();
  }

  @override
  Stream<List<StaffAccount>> watchAllStaffAccounts() {
    return _firestore.collection('staff_accounts').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => StaffAccount.fromMap(d.data(), fallbackUid: d.id))
          .toList()
        ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
      return list;
    });
  }

  @override
  Stream<List<LanguageOption>> watchLanguages() {
    return _firestore.collection('languages').snapshots().map((snap) {
      return snap.docs
          .map((d) => LanguageOption.fromMap(d.data(), fallbackCode: d.id))
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));
    });
  }

  @override
  Future<void> upsertLanguage(LanguageOption lang) async {
    await _firestore
        .collection('languages')
        .doc(lang.code)
        .set(lang.toMap(), SetOptions(merge: true));
  }

  @override
  Stream<List<TopicPack>> watchTopics() {
    return _firestore.collection('topics').snapshots().map((snap) {
      return snap.docs
          .map((d) => TopicPack.fromMap(d.data(), fallbackId: d.id))
          .toList()
        ..sort((a, b) => a.label.compareTo(b.label));
    });
  }

  @override
  Future<void> upsertTopic(TopicPack topic) async {
    await _firestore
        .collection('topics')
        .doc(topic.id)
        .set(topic.toMap(), SetOptions(merge: false));
  }

  @override
  Future<void> deleteTopic(String topicId) async {
    await _firestore.collection('topics').doc(topicId).delete();
  }

  @override
  Stream<List<PlayerMonitorRecord>> watchPlayers() {
    return _firestore.collection('users').snapshots().map((snap) {
      return snap.docs
          .map((d) => PlayerMonitorRecord.fromMap(d.data(), fallbackUid: d.id))
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    });
  }

  @override
  Stream<List<AdminAuditLog>> watchAuditLogs() {
    return _firestore
        .collection('audit_logs')
        .orderBy('createdAt', descending: true)
        .limit(200)
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((d) => AdminAuditLog.fromMap(d.data(), fallbackId: d.id))
          .toList();
    });
  }

  @override
  Future<void> appendAuditLog(AdminAuditLog log) async {
    await _firestore.collection('audit_logs').add(log.toMap());
  }
}

class AdminPortalService extends ChangeNotifier {
  static AdminPortalService? _shared;
  static AdminPortalService get instance => _shared ??= AdminPortalService._(
        backend: _FirebaseAdminBackend(),
        deepl: const DeepLService(),
      );

  static const Duration idleTimeoutDuration = Duration(minutes: 15);

  final AdminBackend _backend;
  final DeepLService _deepl;
  String _deeplEndpoint = DeepLService.defaultRelayEndpoint;
  String _deeplApiKeyOverride = '';

  AdminPortalService._({
    required AdminBackend backend,
    required DeepLService deepl,
  })  : _backend = backend,
        _deepl = deepl;

  factory AdminPortalService.forTesting({
    required AdminBackend backend,
    required DeepLService deepl,
  }) {
    return AdminPortalService._(backend: backend, deepl: deepl);
  }

  bool _initialized = false;
  bool _isBusy = false;
  bool _adminInitialized = true;
  bool _timedOutNotice = false;
  String? _statusMessage;

  AdminAuthUser? _authUser;
  StaffAccount? _currentStaff;
  List<StaffAccount> _staffAccounts = [];
  List<LanguageOption> _languages = [];
  List<TopicPack> _topics = [];
  List<PlayerMonitorRecord> _players = [];
  List<AdminAuditLog> _auditLogs = [];

  DateTime _lastActivityAt = DateTime.now();
  Timer? _idleTimer;

  StreamSubscription<AdminAuthUser?>? _authSub;
  StreamSubscription<StaffAccount?>? _myStaffSub;
  StreamSubscription<List<StaffAccount>>? _staffSub;
  StreamSubscription<List<LanguageOption>>? _languagesSub;
  StreamSubscription<List<TopicPack>>? _topicsSub;
  StreamSubscription<List<PlayerMonitorRecord>>? _playersSub;
  StreamSubscription<List<AdminAuditLog>>? _auditSub;

  bool get isInitialized => _initialized;
  bool get isBusy => _isBusy;
  bool get adminInitialized => _adminInitialized;
  bool get timedOutNotice => _timedOutNotice;
  String? get statusMessage => _statusMessage;

  AdminAuthUser? get authUser => _authUser;
  StaffAccount? get currentStaff => _currentStaff;
  bool get isSignedIn => _authUser != null;
  bool get isApprovedStaffOrAdmin =>
      _currentStaff != null && _currentStaff!.canCurateContent;
  bool get isAdmin =>
      _currentStaff != null && _currentStaff!.isActive && _currentStaff!.isAdmin;

  List<StaffAccount> get staffAccounts => List.unmodifiable(_staffAccounts);
  List<StaffAccount> get pendingStaffAccounts =>
      _staffAccounts.where((s) => s.isPending).toList();
  List<LanguageOption> get languages => List.unmodifiable(_languages);
  List<TopicPack> get topics => List.unmodifiable(_topics);
  List<PlayerMonitorRecord> get players => List.unmodifiable(_players);
  List<AdminAuditLog> get auditLogs => List.unmodifiable(_auditLogs);

  String get deeplEndpoint => _deeplEndpoint;
  String get deeplApiKeyOverride => _deeplApiKeyOverride;

  Duration get remainingIdleDuration {
    final elapsed = DateTime.now().difference(_lastActivityAt);
    final rem = idleTimeoutDuration - elapsed;
    return rem.isNegative ? Duration.zero : rem;
  }

  void configureDeepL({
    required String endpoint,
    String apiKeyOverride = '',
  }) {
    _deeplEndpoint = endpoint.trim().isEmpty
        ? DeepLService.defaultRelayEndpoint
        : endpoint.trim();
    _deeplApiKeyOverride = apiKeyOverride.trim();
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _authSub = null;
    _stopIdleTimer();
    _stopPortalStreams();
    super.dispose();
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    _authUser = _backend.currentAuthUser;
    _authSub = _backend.authStateChanges().listen((user) {
      unawaited(_handleAuthChange(user));
    });
    if (_authUser != null) {
      await _handleAuthChange(_authUser);
    } else {
      notifyListeners();
    }
  }

  Future<void> _handleAuthChange(AdminAuthUser? user) async {
    _authUser = user;
    _stopPortalStreams();
    _currentStaff = null;

    if (user == null) {
      _stopIdleTimer();
      notifyListeners();
      return;
    }

    try {
      _adminInitialized = await _backend.isAdminInitialized();
    } catch (_) {
      _adminInitialized = true;
    }

    _myStaffSub = _backend.watchStaffAccount(user.uid).listen((staff) {
      _currentStaff = staff;
      if (staff != null && staff.canCurateContent) {
        if (staff.isAdmin && !_adminInitialized) {
          unawaited(_backend.ensureAdminMarker(user.uid, user.email));
          _adminInitialized = true;
        }
        _startAuthorizedStreams(isAdmin: staff.isAdmin);
        _startIdleTimer();
      } else {
        _stopDataStreamsOnly();
        _stopIdleTimer();
      }
      notifyListeners();
    });

    notifyListeners();
  }

  void _startAuthorizedStreams({required bool isAdmin}) {
    if (_topicsSub == null) {
      _topicsSub = _backend.watchTopics().listen((list) {
        _topics = list;
        notifyListeners();
      });
      _languagesSub = _backend.watchLanguages().listen((list) {
        _languages = list;
        notifyListeners();
      });
      _auditSub = _backend.watchAuditLogs().listen((list) {
        _auditLogs = list;
        notifyListeners();
      });
    }

    if (isAdmin && _staffSub == null) {
      _staffSub = _backend.watchAllStaffAccounts().listen((list) {
        _staffAccounts = list;
        notifyListeners();
      });
      _playersSub = _backend.watchPlayers().listen((list) {
        _players = list;
        notifyListeners();
      });
    }
  }

  void _stopDataStreamsOnly() {
    _staffSub?.cancel();
    _staffSub = null;
    _languagesSub?.cancel();
    _languagesSub = null;
    _topicsSub?.cancel();
    _topicsSub = null;
    _playersSub?.cancel();
    _playersSub = null;
    _auditSub?.cancel();
    _auditSub = null;
    _staffAccounts = [];
    _languages = [];
    _topics = [];
    _players = [];
    _auditLogs = [];
  }

  void _stopPortalStreams() {
    _myStaffSub?.cancel();
    _myStaffSub = null;
    _stopDataStreamsOnly();
  }

  void _startIdleTimer() {
    _lastActivityAt = DateTime.now();
    _idleTimer?.cancel();
    _idleTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (_currentStaff == null || !_currentStaff!.canCurateContent) return;
      if (DateTime.now().difference(_lastActivityAt) >= idleTimeoutDuration) {
        unawaited(_performIdleLogout());
      } else {
        notifyListeners();
      }
    });
  }

  void _stopIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = null;
  }

  Future<void> _performIdleLogout() async {
    _timedOutNotice = true;
    await signOut();
  }

  void recordActivity() {
    _lastActivityAt = DateTime.now();
    if (_timedOutNotice) {
      _timedOutNotice = false;
      notifyListeners();
    }
  }

  Future<AdminActionResult> signInWithGoogle() async {
    _isBusy = true;
    _timedOutNotice = false;
    _statusMessage = null;
    notifyListeners();
    try {
      final user = await _backend.signInWithGooglePopup();
      await _handleAuthChange(user);
      return AdminActionResult(
        success: true,
        message: 'Signed in as ${user.email}.',
      );
    } catch (e) {
      return AdminActionResult(
        success: false,
        message: 'Google sign-in failed: $e',
      );
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _stopIdleTimer();
    _stopPortalStreams();
    await _backend.signOut();
    _authUser = null;
    _currentStaff = null;
    notifyListeners();
  }

  /// Registers the very first portal Administrator if none has been registered yet.
  Future<AdminActionResult> claimFirstAdmin() async {
    final user = _authUser;
    if (user == null) {
      return const AdminActionResult(
        success: false,
        message: 'Sign in with Google first.',
      );
    }
    recordActivity();
    final now = DateTime.now().toUtc();
    final admin = StaffAccount(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      role: 'admin',
      status: 'active',
      requestedAt: now,
      approvedBy: user.email,
      updatedAt: now,
    );
    try {
      await _backend.initializeFirstAdmin(admin);
      _adminInitialized = true;
      _currentStaff = admin;
      _startAuthorizedStreams(isAdmin: true);
      _startIdleTimer();
      await _log(
        action: 'ADMIN_BOOTSTRAP',
        details: '${user.email} initialized the primary Administrator account.',
      );
      notifyListeners();
      return const AdminActionResult(
        success: true,
        message: 'Administrator account activated!',
      );
    } catch (e) {
      return AdminActionResult(
        success: false,
        message: 'Unable to activate Administrator account: $e',
      );
    }
  }

  /// Submits a Staff account request that waits until the Admin approves it.
  Future<AdminActionResult> requestStaffAccess() async {
    final user = _authUser;
    if (user == null) {
      return const AdminActionResult(
        success: false,
        message: 'Sign in with Google first.',
      );
    }
    final existing = await _backend.fetchStaffAccount(user.uid);
    if (existing != null) {
      return AdminActionResult(
        success: true,
        message: existing.isPending
            ? 'Your staff request is already waiting for Administrator approval.'
            : 'Account status: ${existing.status} (${existing.role}).',
      );
    }
    final now = DateTime.now().toUtc();
    final req = StaffAccount(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      role: 'staff',
      status: 'pending',
      requestedAt: now,
      updatedAt: now,
    );
    await _backend.upsertStaffAccount(req);
    _currentStaff = req;
    notifyListeners();
    return const AdminActionResult(
      success: true,
      message: 'Staff access request submitted! Wait for the Administrator to accept your account.',
    );
  }

  // ---- Staff Management (Admin only) ----

  Future<AdminActionResult> acceptStaffMember(
    String uid, {
    String role = 'staff',
  }) async {
    return updateStaffRoleAndStatus(uid: uid, role: role, status: 'active');
  }

  Future<AdminActionResult> updateStaffRoleAndStatus({
    required String uid,
    required String role,
    required String status,
  }) async {
    if (!isAdmin) {
      return const AdminActionResult(
        success: false,
        message: 'Administrator permission is required.',
      );
    }
    recordActivity();

    if (uid == _currentStaff!.uid && (status != 'active' || role != 'admin')) {
      return const AdminActionResult(
        success: false,
        message: 'You cannot demote or suspend your own active Admin account.',
      );
    }

    final idx = _staffAccounts.indexWhere((s) => s.uid == uid);
    if (idx < 0) {
      return const AdminActionResult(
        success: false,
        message: 'Staff member record not found.',
      );
    }
    final target = _staffAccounts[idx];
    final updated = target.copyWith(
      role: role,
      status: status,
      approvedBy: _currentStaff!.email,
      updatedAt: DateTime.now().toUtc(),
    );
    await _backend.upsertStaffAccount(updated);
    await _log(
      action: 'STAFF_UPDATED',
      details:
          'Updated ${target.email} -> role=$role, status=$status.',
    );
    return AdminActionResult(
      success: true,
      message: '${target.displayName} updated ($role • $status).',
    );
  }

  Future<AdminActionResult> removeStaffMember(String uid) async {
    if (!isAdmin) {
      return const AdminActionResult(
        success: false,
        message: 'Administrator permission is required.',
      );
    }
    recordActivity();
    if (uid == _currentStaff!.uid) {
      return const AdminActionResult(
        success: false,
        message: 'You cannot remove your own Admin account.',
      );
    }
    final target = _staffAccounts.where((s) => s.uid == uid).firstOrNull;
    await _backend.deleteStaffAccount(uid);
    await _log(
      action: 'STAFF_REMOVED',
      details: 'Removed staff record ${target?.email ?? uid}.',
    );
    return const AdminActionResult(
      success: true,
      message: 'Staff record removed.',
    );
  }

  // ---- Languages & Topics CRUD (Staff & Admin) ----

  Future<AdminActionResult> saveLanguage({
    required String code,
    required String name,
    required String nativeName,
    bool enabled = true,
  }) async {
    if (!isApprovedStaffOrAdmin) {
      return const AdminActionResult(
        success: false,
        message: 'Only approved staff or admins can manage languages.',
      );
    }
    recordActivity();
    final cleanCode = code.trim().toLowerCase();
    if (cleanCode.isEmpty || name.trim().isEmpty) {
      return const AdminActionResult(
        success: false,
        message: 'Language code and name are required.',
      );
    }
    final lang = LanguageOption(
      code: cleanCode,
      name: name.trim(),
      nativeName: nativeName.trim().isEmpty ? name.trim() : nativeName.trim(),
      enabled: enabled,
      updatedAt: DateTime.now().toUtc(),
    );
    await _backend.upsertLanguage(lang);
    await _log(
      action: 'LANGUAGE_SAVED',
      details: 'Saved language ${lang.name} (${lang.code}), enabled=${lang.enabled}.',
    );
    return AdminActionResult(
      success: true,
      message: '${lang.name} (${lang.code}) saved.',
    );
  }

  Future<AdminActionResult> createTopic({
    required String id,
    required String label,
    required String spanishTitle,
    String iconImage = '',
    String language = 'es',
  }) async {
    if (!isApprovedStaffOrAdmin) {
      return const AdminActionResult(
        success: false,
        message: 'Only approved staff or admins can create topics.',
      );
    }
    recordActivity();
    final slug = id
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (slug.isEmpty || label.trim().isEmpty || spanishTitle.trim().isEmpty) {
      return const AdminActionResult(
        success: false,
        message: 'Topic ID, English label, and Spanish title are required.',
      );
    }
    final cleanImage = iconImage.trim();
    final imageErr = _validateTopicImage(cleanImage);
    if (imageErr != null) {
      return AdminActionResult(success: false, message: imageErr);
    }
    if (_topics.any((t) => t.id == slug)) {
      return AdminActionResult(
        success: false,
        message: 'Topic "$slug" already exists.',
      );
    }
    final topic = TopicPack(
      id: slug,
      language: language,
      label: label.trim(),
      spanishTitle: spanishTitle.trim(),
      iconImage: cleanImage,
      version: 1,
      status: 'draft',
      updatedAt: DateTime.now().toUtc(),
      updatedBy: _currentStaff!.email,
      words: const [],
    );
    await _backend.upsertTopic(topic);
    await _log(
      action: 'TOPIC_CREATED',
      details: 'Created draft topic "${topic.label}" ($slug).',
    );
    return AdminActionResult(
      success: true,
      message: 'Topic "${topic.label}" created as draft.',
    );
  }

  /// Updates an existing topic's title and/or small icon image, bumping live version if published.
  Future<AdminActionResult> updateTopicDetails({
    required String topicId,
    required String label,
    required String spanishTitle,
    required String iconImage,
  }) async {
    if (!isApprovedStaffOrAdmin) {
      return const AdminActionResult(
        success: false,
        message: 'Only approved staff or admins can update topics.',
      );
    }
    recordActivity();
    final topic = _topics.where((t) => t.id == topicId).firstOrNull;
    if (topic == null) {
      return const AdminActionResult(success: false, message: 'Topic not found.');
    }
    final cleanLabel = label.trim();
    final cleanSpanish = spanishTitle.trim();
    if (cleanLabel.isEmpty || cleanSpanish.isEmpty) {
      return const AdminActionResult(
        success: false,
        message: 'English title and Spanish title are required.',
      );
    }
    final cleanImage = iconImage.trim();
    final imageErr = _validateTopicImage(cleanImage);
    if (imageErr != null) {
      return AdminActionResult(success: false, message: imageErr);
    }

    final nextVersion = topic.isPublished ? topic.version + 1 : topic.version;
    final updated = topic.copyWith(
      label: cleanLabel,
      spanishTitle: cleanSpanish,
      iconImage: cleanImage,
      version: nextVersion,
      updatedAt: DateTime.now().toUtc(),
      updatedBy: _currentStaff!.email,
    );
    await _backend.upsertTopic(updated);
    await _log(
      action: 'TOPIC_UPDATED',
      details:
          'Updated "${updated.label}" ($topicId)${cleanImage.isNotEmpty ? ' with topic icon image' : ''}.',
    );
    return AdminActionResult(
      success: true,
      message: topic.isPublished
          ? 'Updated "${updated.label}" and pushed live (v$nextVersion).'
          : 'Updated "${updated.label}".',
    );
  }

  String? _validateTopicImage(String value) {
    if (value.isEmpty) return null;
    if (value.length > 220000) {
      return 'Topic icon image is too large. Please upload a smaller image (under ~150 KB).';
    }
    final lower = value.toLowerCase();
    if (lower.startsWith('https://') ||
        lower.startsWith('http://') ||
        lower.startsWith('data:image/')) {
      return null;
    }
    // Also permit raw base64 encoded image payloads.
    try {
      base64Decode(value);
      return null;
    } catch (_) {
      return 'Topic icon image must be an uploaded image, data:image/... URI, or http(s) URL.';
    }
  }

  Future<DeepLTranslationResult> translateWithDeepL({
    required String englishWord,
    required String exampleEnglish,
    String targetLang = 'ES',
  }) async {
    if (!isApprovedStaffOrAdmin) {
      throw const DeepLException('Approved staff access is required.');
    }
    recordActivity();
    final res = await _deepl.translateWordAndExample(
      englishWord: englishWord,
      exampleEnglish: exampleEnglish,
      sourceLang: 'EN',
      targetLang: targetLang,
      endpointOverride: _deeplEndpoint,
      apiKeyOverride: _deeplApiKeyOverride,
    );
    await _log(
      action: 'DEEPL_TRANSLATED',
      details: 'Translated "$englishWord" -> "${res.spanishWord}" via DeepL.',
    );
    return res;
  }

  Future<AdminActionResult> saveWordInTopic({
    required String topicId,
    required CuratedWord word,
  }) async {
    if (!isApprovedStaffOrAdmin) {
      return const AdminActionResult(
        success: false,
        message: 'Only approved staff or admins can manage vocabulary.',
      );
    }
    recordActivity();
    final valErr = word.validationError;
    if (valErr != null) {
      return AdminActionResult(success: false, message: valErr);
    }
    final topic = _topics.where((t) => t.id == topicId).firstOrNull;
    if (topic == null) {
      return const AdminActionResult(success: false, message: 'Topic not found.');
    }

    final cleanEs = word.spanish.trim().toLowerCase();
    final cleanEn = word.english.trim().toLowerCase();
    for (final other in topic.words) {
      if (other.id == word.id) continue;
      if (other.spanish.trim().toLowerCase() == cleanEs) {
        return AdminActionResult(
          success: false,
          message:
              'Duplicate Spanish translation "${word.spanish}" is already in ${topic.label}.',
        );
      }
      if (other.english.trim().toLowerCase() == cleanEn) {
        return AdminActionResult(
          success: false,
          message:
              'Duplicate English word "${word.english}" is already in ${topic.label}.',
        );
      }
    }

    final words = List<CuratedWord>.from(topic.words);
    final idx = words.indexWhere((w) => w.id == word.id);
    final normalized = word.copyWith(
      createdBy: word.createdBy.isEmpty ? _currentStaff!.email : word.createdBy,
      approvedBy: word.isApproved
          ? (word.approvedBy ?? _currentStaff!.email)
          : word.approvedBy,
    );
    if (idx >= 0) {
      words[idx] = normalized;
    } else {
      words.add(normalized);
    }

    final shouldBumpVersion = topic.isPublished && normalized.isApproved;
    final updatedTopic = topic.copyWith(
      words: words,
      version: shouldBumpVersion ? topic.version + 1 : topic.version,
      updatedAt: DateTime.now().toUtc(),
      updatedBy: _currentStaff!.email,
    );
    await _backend.upsertTopic(updatedTopic);
    await _log(
      action: idx >= 0 ? 'WORD_UPDATED' : 'WORD_ADDED',
      details:
          '${topic.label}: "${normalized.english}" -> "${normalized.spanish}" (${normalized.status}, DeepL=${normalized.deeplVerified}).',
    );
    return AdminActionResult(
      success: true,
      message: shouldBumpVersion
          ? 'Saved and pushed live to mobile app (v${updatedTopic.version}).'
          : 'Word "${normalized.english}" saved to ${topic.label}.',
    );
  }

  Future<AdminActionResult> approveWord({
    required String topicId,
    required String wordId,
  }) async {
    if (!isApprovedStaffOrAdmin) {
      return const AdminActionResult(
        success: false,
        message: 'Only approved staff or admins can approve words.',
      );
    }
    final topic = _topics.where((t) => t.id == topicId).firstOrNull;
    if (topic == null) {
      return const AdminActionResult(success: false, message: 'Topic not found.');
    }
    final word = topic.words.where((w) => w.id == wordId).firstOrNull;
    if (word == null) {
      return const AdminActionResult(success: false, message: 'Word not found.');
    }
    return saveWordInTopic(
      topicId: topicId,
      word: word.copyWith(
        status: 'approved',
        approvedBy: _currentStaff!.email,
      ),
    );
  }

  Future<AdminActionResult> deleteWord({
    required String topicId,
    required String wordId,
  }) async {
    if (!isApprovedStaffOrAdmin) {
      return const AdminActionResult(
        success: false,
        message: 'Only approved staff or admins can remove words.',
      );
    }
    recordActivity();
    final topic = _topics.where((t) => t.id == topicId).firstOrNull;
    if (topic == null) {
      return const AdminActionResult(success: false, message: 'Topic not found.');
    }
    final removed = topic.words.where((w) => w.id == wordId).firstOrNull;
    final nextWords = topic.words.where((w) => w.id != wordId).toList();
    if (topic.isPublished &&
        nextWords.where((w) => w.isApproved).length < 4) {
      return const AdminActionResult(
        success: false,
        message:
            'A published topic must keep at least 4 approved words. Unpublish first or add another word.',
      );
    }
    await _backend.upsertTopic(
      topic.copyWith(
        words: nextWords,
        version: topic.isPublished ? topic.version + 1 : topic.version,
        updatedAt: DateTime.now().toUtc(),
        updatedBy: _currentStaff!.email,
      ),
    );
    await _log(
      action: 'WORD_DELETED',
      details: 'Removed "${removed?.english ?? wordId}" from ${topic.label}.',
    );
    return const AdminActionResult(
      success: true,
      message: 'Word deleted from topic.',
    );
  }

  Future<AdminActionResult> publishTopic(String topicId) async {
    if (!isApprovedStaffOrAdmin) {
      return const AdminActionResult(
        success: false,
        message: 'Only approved staff or admins can publish topics.',
      );
    }
    recordActivity();
    final topic = _topics.where((t) => t.id == topicId).firstOrNull;
    if (topic == null) {
      return const AdminActionResult(success: false, message: 'Topic not found.');
    }
    final err = topic.publishValidationError;
    if (err != null) {
      return AdminActionResult(success: false, message: err);
    }
    final nextVersion = topic.isPublished ? topic.version + 1 : topic.version + 1;
    final published = topic.copyWith(
      status: 'published',
      version: nextVersion,
      updatedAt: DateTime.now().toUtc(),
      updatedBy: _currentStaff!.email,
    );
    await _backend.upsertTopic(published);
    await _log(
      action: 'TOPIC_PUBLISHED',
      details:
          'Published "${topic.label}" v$nextVersion with ${published.approvedCount} approved words.',
    );
    return AdminActionResult(
      success: true,
      message:
          'Published "${topic.label}" (v$nextVersion)! Mobile players online receive it automatically.',
    );
  }

  Future<AdminActionResult> unpublishTopic(String topicId) async {
    if (!isApprovedStaffOrAdmin) {
      return const AdminActionResult(
        success: false,
        message: 'Only approved staff or admins can change publish status.',
      );
    }
    recordActivity();
    final topic = _topics.where((t) => t.id == topicId).firstOrNull;
    if (topic == null) {
      return const AdminActionResult(success: false, message: 'Topic not found.');
    }
    await _backend.upsertTopic(
      topic.copyWith(
        status: 'draft',
        updatedAt: DateTime.now().toUtc(),
        updatedBy: _currentStaff!.email,
      ),
    );
    await _log(
      action: 'TOPIC_UNPUBLISHED',
      details: 'Moved "${topic.label}" back to draft.',
    );
    return AdminActionResult(
      success: true,
      message: '"${topic.label}" moved back to draft.',
    );
  }

  /// Populates starter Spanish language & topics synced to the mobile app if empty.
  Future<AdminActionResult> seedStarterSpanishCurriculum() async {
    if (!isApprovedStaffOrAdmin) {
      return const AdminActionResult(
        success: false,
        message: 'Only approved staff or admins can seed starter topics.',
      );
    }
    recordActivity();
    final now = DateTime.now().toUtc();
    final actor = _currentStaff!.email;

    if (!_languages.any((l) => l.code == 'es')) {
      await _backend.upsertLanguage(
        LanguageOption(
          code: 'es',
          name: 'Spanish',
          nativeName: 'Español',
          enabled: true,
          updatedAt: now,
        ),
      );
    }

    int seededCount = 0;
    for (final pack in _buildStarterSpanishTopics(actor, now)) {
      if (_topics.any((t) => t.id == pack.id)) continue;
      await _backend.upsertTopic(pack);
      seededCount++;
    }

    await _log(
      action: 'CURRICULUM_SEEDED',
      details: 'Seeded $seededCount starter Spanish topics for mobile sync.',
    );
    return AdminActionResult(
      success: true,
      message: seededCount > 0
          ? 'Added $seededCount starter Spanish topic packs!'
          : 'Starter topics already exist.',
    );
  }

  String exportTopicsJson() {
    recordActivity();
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert({
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'languages': _languages.map((l) => l.toMap()).toList(),
      'topics': _topics.map((t) => t.toMap()).toList(),
    });
  }

  /// Validates bulk JSON words for [topicId] without mutating Firestore state.
  ///
  /// Accepts either a JSON array of word objects, a single topic object with a
  /// `"words"` array, or a `{ "topics": [...] }` export bundle matching [topicId].
  JsonWordImportPreview previewWordsJsonImport({
    required String topicId,
    required String rawJson,
    bool approveAll = false,
  }) {
    final topic = _topics.where((t) => t.id == topicId).firstOrNull;
    if (topic == null) {
      return const JsonWordImportPreview(parseError: 'Topic not found.');
    }
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      return const JsonWordImportPreview(
        parseError: 'Paste JSON word entries or load the sample template first.',
      );
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(trimmed);
    } catch (e) {
      return JsonWordImportPreview(parseError: 'Invalid JSON syntax: $e');
    }

    final rawListResult = _extractRawWordList(decoded, topicId: topicId);
    if (rawListResult.error != null) {
      return JsonWordImportPreview(parseError: rawListResult.error);
    }
    final rawWords = rawListResult.words!;
    if (rawWords.isEmpty) {
      return const JsonWordImportPreview(
        parseError: 'JSON word list is empty.',
      );
    }

    final existingEn = topic.words
        .map((w) => w.english.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toSet();
    final existingEs = topic.words
        .map((w) => w.spanish.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toSet();

    final validWords = <CuratedWord>[];
    final skippedDuplicates = <String>[];
    final errors = <String>[];
    final stamp = DateTime.now().millisecondsSinceEpoch;

    for (int i = 0; i < rawWords.length; i++) {
      final entry = rawWords[i];
      if (entry is! Map) {
        errors.add('Item #${i + 1}: expected a JSON object.');
        continue;
      }
      final map = entry.cast<String, dynamic>();
      final english = (map['english'] as String? ?? '').trim();
      final exampleEnglish = (map['exampleEnglish'] as String? ?? '').trim();
      final spanish = (map['spanish'] as String? ?? '').trim();
      final exampleSpanish = (map['exampleSpanish'] as String? ?? '').trim();
      final phonetic = (map['phonetic'] as String? ?? '').trim();
      final partOfSpeech =
          (map['partOfSpeech'] as String? ?? 'Noun').trim().isEmpty
              ? 'Noun'
              : (map['partOfSpeech'] as String).trim();
      final deeplVerified = (map['deeplVerified'] as bool?) ?? false;

      if (english.isEmpty) {
        errors.add('Item #${i + 1}: "english" is required.');
        continue;
      }
      if (exampleEnglish.isEmpty) {
        errors.add('Item #${i + 1} ($english): "exampleEnglish" is required.');
        continue;
      }

      final word = CuratedWord(
        id: '${topic.id}_json_${stamp}_$i',
        english: english,
        exampleEnglish: exampleEnglish,
        spanish: spanish,
        exampleSpanish: exampleSpanish,
        phonetic: phonetic,
        partOfSpeech: partOfSpeech,
        deeplVerified: deeplVerified,
        status: approveAll ? 'approved' : 'draft',
      );

      if (approveAll) {
        final valErr = word.validationError;
        if (valErr != null) {
          errors.add('Item #${i + 1} ($english): $valErr');
          continue;
        }
      }

      final cleanEn = english.toLowerCase();
      final cleanEs = spanish.toLowerCase();
      if (existingEn.contains(cleanEn) ||
          (cleanEs.isNotEmpty && existingEs.contains(cleanEs))) {
        skippedDuplicates.add('$english${spanish.isEmpty ? '' : ' ($spanish)'}');
        continue;
      }

      existingEn.add(cleanEn);
      if (cleanEs.isNotEmpty) existingEs.add(cleanEs);
      validWords.add(word);
    }

    return JsonWordImportPreview(
      validWords: validWords,
      skippedDuplicates: skippedDuplicates,
      errors: errors,
    );
  }

  ({List<dynamic>? words, String? error}) _extractRawWordList(
    dynamic decoded, {
    required String topicId,
  }) {
    if (decoded is List) {
      return (words: decoded, error: null);
    }
    if (decoded is Map) {
      if (decoded['words'] is List) {
        return (words: decoded['words'] as List, error: null);
      }
      if (decoded['topics'] is List) {
        final topics = decoded['topics'] as List;
        final matched = topics.whereType<Map>().where((t) => t['id'] == topicId);
        if (matched.isNotEmpty && matched.first['words'] is List) {
          return (words: matched.first['words'] as List, error: null);
        }
        if (topics.length == 1 &&
            topics.first is Map &&
            (topics.first as Map)['words'] is List) {
          return (words: (topics.first as Map)['words'] as List, error: null);
        }
        return (
          words: null,
          error:
              'JSON has a "topics" bundle without a matching "$topicId" entry. Paste a word array `[...]` or matching topic object.',
        );
      }
    }
    return (
      words: null,
      error:
          'Expected a JSON array `[...]` of words or an object with `"words": [...]`.',
    );
  }

  /// Translates any JSON word entries missing Spanish text using DeepL and
  /// returns formatted JSON ready for staff review before saving.
  Future<({bool success, String formattedJson, String message})>
      translateMissingJsonWordsWithDeepL({
    required String topicId,
    required String rawJson,
  }) async {
    if (!isApprovedStaffOrAdmin) {
      return (
        success: false,
        formattedJson: rawJson,
        message: 'Approved staff access is required.',
      );
    }
    recordActivity();

    dynamic decoded;
    try {
      decoded = jsonDecode(rawJson.trim());
    } catch (e) {
      return (
        success: false,
        formattedJson: rawJson,
        message: 'Invalid JSON syntax: $e',
      );
    }

    final extracted = _extractRawWordList(decoded, topicId: topicId);
    if (extracted.error != null) {
      return (success: false, formattedJson: rawJson, message: extracted.error!);
    }

    final rawWords = extracted.words!;
    final updatedList = <Map<String, dynamic>>[];
    int translatedCount = 0;

    try {
      for (final item in rawWords) {
        if (item is! Map) continue;
        final copy = Map<String, dynamic>.from(item.cast<String, dynamic>());
        final en = (copy['english'] as String? ?? '').trim();
        final exEn = (copy['exampleEnglish'] as String? ?? '').trim();
        final es = (copy['spanish'] as String? ?? '').trim();
        final exEs = (copy['exampleSpanish'] as String? ?? '').trim();
        final verified = (copy['deeplVerified'] as bool?) ?? false;

        if (en.isNotEmpty && (!verified || es.isEmpty || (exEn.isNotEmpty && exEs.isEmpty))) {
          final res = await _deepl.translateWordAndExample(
            englishWord: en,
            exampleEnglish: exEn,
            sourceLang: 'EN',
            targetLang: 'ES',
            endpointOverride: _deeplEndpoint,
            apiKeyOverride: _deeplApiKeyOverride,
          );
          if (es.isEmpty) copy['spanish'] = res.spanishWord;
          if (exEs.isEmpty && res.exampleSpanish.isNotEmpty) {
            copy['exampleSpanish'] = res.exampleSpanish;
          }
          copy['deeplVerified'] = true;
          translatedCount++;
        }
        updatedList.add(copy);
      }
    } on DeepLException catch (e) {
      return (success: false, formattedJson: rawJson, message: e.message);
    } catch (e) {
      return (
        success: false,
        formattedJson: rawJson,
        message: 'DeepL batch translation failed: $e',
      );
    }

    const encoder = JsonEncoder.withIndent('  ');
    if (translatedCount > 0) {
      await _log(
        action: 'DEEPL_BATCH_TRANSLATED',
        details: 'Translated $translatedCount JSON entries via DeepL for $topicId.',
      );
    }
    return (
      success: true,
      formattedJson: encoder.convert(updatedList),
      message: translatedCount > 0
          ? 'Translated & verified $translatedCount word(s) with DeepL.'
          : 'All JSON entries already have Spanish translations.',
    );
  }

  /// Validates and imports bulk JSON word entries into [topicId].
  Future<AdminActionResult> importWordsJsonToTopic({
    required String topicId,
    required String rawJson,
    bool approveAll = false,
  }) async {
    if (!isApprovedStaffOrAdmin) {
      return const AdminActionResult(
        success: false,
        message: 'Only approved staff or admins can import words.',
      );
    }
    recordActivity();

    final preview = previewWordsJsonImport(
      topicId: topicId,
      rawJson: rawJson,
      approveAll: approveAll,
    );
    if (preview.parseError != null) {
      return AdminActionResult(success: false, message: preview.parseError!);
    }
    if (preview.errors.isNotEmpty) {
      return AdminActionResult(
        success: false,
        message: 'Fix ${preview.errors.length} issue(s) first: ${preview.errors.first}',
      );
    }
    if (preview.validWords.isEmpty) {
      final dupeNote = preview.skippedDuplicates.isNotEmpty
          ? 'All entries were duplicates (${preview.skippedDuplicates.join(', ')}).'
          : 'No valid new words found to import.';
      return AdminActionResult(success: false, message: dupeNote);
    }

    final topic = _topics.where((t) => t.id == topicId).first;
    final actor = _currentStaff!.email;
    final importedWords = preview.validWords
        .map(
          (w) => w.copyWith(
            createdBy: actor,
            approvedBy: approveAll ? actor : null,
          ),
        )
        .toList();

    final nextWords = [...topic.words, ...importedWords];
    final shouldBumpVersion = topic.isPublished && approveAll;
    final updatedTopic = topic.copyWith(
      words: nextWords,
      version: shouldBumpVersion ? topic.version + 1 : topic.version,
      updatedAt: DateTime.now().toUtc(),
      updatedBy: actor,
    );

    await _backend.upsertTopic(updatedTopic);
    await _log(
      action: 'WORDS_JSON_IMPORTED',
      details:
          '${topic.label}: imported ${importedWords.length} word(s) as ${approveAll ? 'approved' : 'draft'} (${preview.skippedDuplicates.length} duplicate(s) skipped).',
    );

    final skippedMsg = preview.skippedDuplicates.isEmpty
        ? ''
        : ' (${preview.skippedDuplicates.length} duplicate skipped)';
    return AdminActionResult(
      success: true,
      message: shouldBumpVersion
          ? 'Imported ${importedWords.length} approved word(s) and pushed live v${updatedTopic.version}$skippedMsg.'
          : 'Imported ${importedWords.length} ${approveAll ? 'approved ' : 'draft '}word(s) into ${topic.label}$skippedMsg.',
    );
  }

  Future<void> _log({
    required String action,
    required String details,
  }) async {
    final staff = _currentStaff;
    if (staff == null) return;
    try {
      await _backend.appendAuditLog(
        AdminAuditLog(
          id: '',
          actorEmail: staff.email,
          actorRole: staff.role,
          action: action,
          details: details,
          createdAt: DateTime.now().toUtc(),
        ),
      );
    } catch (_) {}
  }

  List<TopicPack> _buildStarterSpanishTopics(String actor, DateTime now) {
    CuratedWord w(
      String id,
      String en,
      String exEn,
      String es,
      String exEs,
      String phon,
      String pos,
    ) {
      return CuratedWord(
        id: id,
        english: en,
        exampleEnglish: exEn,
        spanish: es,
        exampleSpanish: exEs,
        phonetic: phon,
        partOfSpeech: pos,
        deeplVerified: true,
        status: 'approved',
        createdBy: actor,
        approvedBy: actor,
      );
    }

    return [
      TopicPack(
        id: 'greetings',
        language: 'es',
        label: 'Greetings',
        spanishTitle: 'Saludos',
        version: 1,
        status: 'published',
        updatedAt: now,
        updatedBy: actor,
        words: [
          w('gr_1', 'Hello', 'Hello, friend! Ready for adventure?', 'Hola', '¡Hola, amigo! ¿Listo para la aventura?', 'OH-lah', 'Interjection'),
          w('gr_2', 'Good morning', 'Good morning, brave knight!', 'Buenos días', '¡Buenos días, valiente caballero!', 'BWEH-nos DEE-ahs', 'Greeting'),
          w('gr_3', 'Thank you', 'Thank you for helping me!', 'Gracias', '¡Gracias por ayudarme!', 'GRAH-syahs', 'Interjection'),
          w('gr_4', 'Goodbye', 'Goodbye, see you tomorrow!', 'Adiós', '¡Adiós, nos vemos mañana!', 'ah-DYOHS', 'Interjection'),
        ],
      ),
      TopicPack(
        id: 'numbers',
        language: 'es',
        label: 'Numbers',
        spanishTitle: 'Números',
        version: 1,
        status: 'published',
        updatedAt: now,
        updatedBy: actor,
        words: [
          w('nm_1', 'One', 'I only need one magic key.', 'Uno', 'Solo necesito una llave mágica.', 'OO-noh', 'Number'),
          w('nm_2', 'Two', 'There are two bridges across the river.', 'Dos', 'Hay dos puentes sobre el río.', 'dohs', 'Number'),
          w('nm_3', 'Three', 'We defeated three monsters today.', 'Tres', 'Hoy derrotamos a tres monstruos.', 'trehs', 'Number'),
          w('nm_4', 'Ten', 'This shield grants ten extra points.', 'Diez', 'Este escudo otorga diez puntos extra.', 'dyehs', 'Number'),
        ],
      ),
      TopicPack(
        id: 'colors',
        language: 'es',
        label: 'Colors',
        spanishTitle: 'Colores',
        version: 1,
        status: 'published',
        updatedAt: now,
        updatedBy: actor,
        words: [
          w('cl_1', 'Red', 'The red potion restores energy.', 'Rojo', 'La poción roja restaura energía.', 'ROH-hoh', 'Adjective'),
          w('cl_2', 'Blue', 'Look at the bright blue sky.', 'Azul', 'Mira el cielo azul brillante.', 'ah-SOOL', 'Adjective'),
          w('cl_3', 'Green', 'The enchanted forest is green.', 'Verde', 'El bosque encantado es verde.', 'BEHR-deh', 'Adjective'),
          w('cl_4', 'Yellow', 'Follow the yellow lantern path.', 'Amarillo', 'Sigue el camino del farol amarillo.', 'ah-mah-REE-yoh', 'Adjective'),
        ],
      ),
      TopicPack(
        id: 'family',
        language: 'es',
        label: 'Family',
        spanishTitle: 'Familia',
        version: 1,
        status: 'published',
        updatedAt: now,
        updatedBy: actor,
        words: [
          w('fm_1', 'Mother', 'My mother bakes warm bread.', 'Madre', 'Mi madre hornea pan tibio.', 'MAH-dreh', 'Noun'),
          w('fm_2', 'Father', 'My father taught me how to read maps.', 'Padre', 'Mi padre me enseñó a leer mapas.', 'PAH-dreh', 'Noun'),
          w('fm_3', 'Brother', 'My brother guards the village gate.', 'Hermano', 'Mi hermano cuida la puerta del pueblo.', 'ehr-MAH-noh', 'Noun'),
          w('fm_4', 'Sister', 'My sister studies ancient scrolls.', 'Hermana', 'Mi hermana estudia pergaminos antiguos.', 'ehr-MAH-nah', 'Noun'),
        ],
      ),
      TopicPack(
        id: 'animals',
        language: 'es',
        label: 'Animals',
        spanishTitle: 'Animales',
        version: 1,
        status: 'published',
        updatedAt: now,
        updatedBy: actor,
        words: [
          w('an_1', 'Dog', 'The loyal dog walks beside the hero.', 'Perro', 'El perro leal camina junto al héroe.', 'PEH-rroh', 'Noun'),
          w('an_2', 'Cat', 'A quiet cat sleeps on the roof.', 'Gato', 'Un gato tranquilo duerme en el techo.', 'GAH-toh', 'Noun'),
          w('an_3', 'Bird', 'The blue bird sings every dawn.', 'Pájaro', 'El pájaro azul canta cada amanecer.', 'PAH-hah-roh', 'Noun'),
          w('an_4', 'Wolf', 'A silver wolf watches the snowy trail.', 'Lobo', 'Un lobo plateado vigila el sendero nevado.', 'LOH-boh', 'Noun'),
        ],
      ),
      TopicPack(
        id: 'fruits',
        language: 'es',
        label: 'Fruits',
        spanishTitle: 'Frutas',
        version: 1,
        status: 'published',
        updatedAt: now,
        updatedBy: actor,
        words: [
          w('fr_1', 'Apple', 'She shares a sweet red apple.', 'Manzana', 'Ella comparte una manzana roja dulce.', 'mahn-SAH-nah', 'Noun'),
          w('fr_2', 'Banana', 'I eat a fresh banana before battle.', 'Plátano', 'Como un plátano fresco antes de la batalla.', 'PLAH-tah-noh', 'Noun'),
          w('fr_3', 'Orange', 'Cold orange juice tastes delicious.', 'Naranja', 'El jugo frío de naranja sabe delicioso.', 'nah-RAHN-hah', 'Noun'),
          w('fr_4', 'Strawberry', 'We picked ripe strawberries in the garden.', 'Fresa', 'Recogimos fresas maduras en el jardín.', 'FREH-sah', 'Noun'),
        ],
      ),
      TopicPack(
        id: 'vegetables',
        language: 'es',
        label: 'Vegetables',
        spanishTitle: 'Verduras',
        version: 1,
        status: 'published',
        updatedAt: now,
        updatedBy: actor,
        words: [
          w('vg_1', 'Carrot', 'The rabbit loves crunchy carrots.', 'Zanahoria', 'Al conejo le encantan las zanahorias crujientes.', 'sah-nah-OH-ryah', 'Noun'),
          w('vg_2', 'Potato', 'Roasted potato soup warms the camp.', 'Papa', 'La sopa de papa asada calienta el campamento.', 'PAH-pah', 'Noun'),
          w('vg_3', 'Tomato', 'Add fresh tomato to the stew.', 'Tomate', 'Agrega tomate fresco al guiso.', 'toh-MAH-teh', 'Noun'),
          w('vg_4', 'Onion', 'The chef chopped a sweet onion.', 'Cebolla', 'El chef picó una cebolla dulce.', 'seh-BOH-yah', 'Noun'),
        ],
      ),
    ];
  }
}
