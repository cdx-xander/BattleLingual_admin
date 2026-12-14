DateTime? _parseTimestamp(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value.toUtc();
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value)?.toUtc();
  }
  // Support Firestore Timestamp without importing cloud_firestore in pure models.
  try {
    final dynamic dt = (value as dynamic).toDate();
    if (dt is DateTime) return dt.toUtc();
  } catch (_) {}
  return null;
}

int _parseInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

class StaffAccount {
  final String uid;
  final String email;
  final String displayName;
  final String role; // 'admin' | 'staff'
  final String status; // 'pending' | 'active' | 'suspended'
  final DateTime requestedAt;
  final String? approvedBy;
  final DateTime updatedAt;

  const StaffAccount({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
    required this.status,
    required this.requestedAt,
    this.approvedBy,
    required this.updatedAt,
  });

  bool get isAdmin => role == 'admin';
  bool get isStaff => role == 'staff';
  bool get isActive => status == 'active';
  bool get isPending => status == 'pending';
  bool get isSuspended => status == 'suspended';
  bool get canCurateContent => isActive && (isAdmin || isStaff);

  StaffAccount copyWith({
    String? email,
    String? displayName,
    String? role,
    String? status,
    DateTime? requestedAt,
    String? approvedBy,
    DateTime? updatedAt,
  }) {
    return StaffAccount(
      uid: uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      status: status ?? this.status,
      requestedAt: requestedAt ?? this.requestedAt,
      approvedBy: approvedBy ?? this.approvedBy,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'email': email,
        'displayName': displayName,
        'role': role,
        'status': status,
        'requestedAt': requestedAt.toIso8601String(),
        'approvedBy': approvedBy,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory StaffAccount.fromMap(Map<String, dynamic> map, {String? fallbackUid}) {
    final now = DateTime.now().toUtc();
    return StaffAccount(
      uid: (map['uid'] as String?) ?? fallbackUid ?? '',
      email: (map['email'] as String?) ?? '',
      displayName: (map['displayName'] as String?) ?? 'Staff Member',
      role: (map['role'] as String?) ?? 'staff',
      status: (map['status'] as String?) ?? 'pending',
      requestedAt: _parseTimestamp(map['requestedAt']) ?? now,
      approvedBy: map['approvedBy'] as String?,
      updatedAt: _parseTimestamp(map['updatedAt']) ?? now,
    );
  }
}

class LanguageOption {
  final String code;
  final String name;
  final String nativeName;
  final bool enabled;
  final DateTime updatedAt;

  const LanguageOption({
    required this.code,
    required this.name,
    required this.nativeName,
    this.enabled = true,
    required this.updatedAt,
  });

  LanguageOption copyWith({
    String? name,
    String? nativeName,
    bool? enabled,
    DateTime? updatedAt,
  }) {
    return LanguageOption(
      code: code,
      name: name ?? this.name,
      nativeName: nativeName ?? this.nativeName,
      enabled: enabled ?? this.enabled,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'code': code,
        'name': name,
        'nativeName': nativeName,
        'enabled': enabled,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory LanguageOption.fromMap(Map<String, dynamic> map, {String? fallbackCode}) {
    return LanguageOption(
      code: (map['code'] as String?) ?? fallbackCode ?? 'es',
      name: (map['name'] as String?) ?? 'Spanish',
      nativeName: (map['nativeName'] as String?) ?? 'Español',
      enabled: (map['enabled'] as bool?) ?? true,
      updatedAt: _parseTimestamp(map['updatedAt']) ?? DateTime.now().toUtc(),
    );
  }
}

class CuratedWord {
  final String id;
  final String english;
  final String exampleEnglish;
  final String spanish;
  final String exampleSpanish;
  final String phonetic;
  final String partOfSpeech;
  final bool deeplVerified;
  final String status; // 'draft' | 'approved'
  final String createdBy;
  final String? approvedBy;

  const CuratedWord({
    required this.id,
    required this.english,
    required this.exampleEnglish,
    required this.spanish,
    required this.exampleSpanish,
    required this.phonetic,
    required this.partOfSpeech,
    this.deeplVerified = false,
    this.status = 'draft',
    this.createdBy = '',
    this.approvedBy,
  });

  bool get isApproved => status == 'approved';

  String? get validationError {
    if (english.trim().isEmpty) return 'English word is required.';
    if (exampleEnglish.trim().isEmpty) {
      return 'Sample English sentence is required.';
    }
    if (spanish.trim().isEmpty) return 'Spanish word is required.';
    if (exampleSpanish.trim().isEmpty) {
      return 'Sample Spanish sentence is required.';
    }
    if (phonetic.trim().isEmpty) return 'Pronunciation guide is required.';
    if (partOfSpeech.trim().isEmpty) return 'Part of speech is required.';
    return null;
  }

  CuratedWord copyWith({
    String? id,
    String? english,
    String? exampleEnglish,
    String? spanish,
    String? exampleSpanish,
    String? phonetic,
    String? partOfSpeech,
    bool? deeplVerified,
    String? status,
    String? createdBy,
    String? approvedBy,
  }) {
    return CuratedWord(
      id: id ?? this.id,
      english: english ?? this.english,
      exampleEnglish: exampleEnglish ?? this.exampleEnglish,
      spanish: spanish ?? this.spanish,
      exampleSpanish: exampleSpanish ?? this.exampleSpanish,
      phonetic: phonetic ?? this.phonetic,
      partOfSpeech: partOfSpeech ?? this.partOfSpeech,
      deeplVerified: deeplVerified ?? this.deeplVerified,
      status: status ?? this.status,
      createdBy: createdBy ?? this.createdBy,
      approvedBy: approvedBy ?? this.approvedBy,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'english': english.trim(),
        'exampleEnglish': exampleEnglish.trim(),
        'spanish': spanish.trim(),
        'exampleSpanish': exampleSpanish.trim(),
        'phonetic': phonetic.trim(),
        'partOfSpeech': partOfSpeech.trim(),
        'deeplVerified': deeplVerified,
        'status': status,
        'createdBy': createdBy,
        'approvedBy': approvedBy,
      };

  factory CuratedWord.fromMap(Map<String, dynamic> map) {
    return CuratedWord(
      id: (map['id'] as String?) ?? '',
      english: (map['english'] as String?) ?? '',
      exampleEnglish: (map['exampleEnglish'] as String?) ?? '',
      spanish: (map['spanish'] as String?) ?? '',
      exampleSpanish: (map['exampleSpanish'] as String?) ?? '',
      phonetic: (map['phonetic'] as String?) ?? '',
      partOfSpeech: (map['partOfSpeech'] as String?) ?? 'Noun',
      deeplVerified: (map['deeplVerified'] as bool?) ?? false,
      status: (map['status'] as String?) ?? 'draft',
      createdBy: (map['createdBy'] as String?) ?? '',
      approvedBy: map['approvedBy'] as String?,
    );
  }
}

class TopicPack {
  final String id;
  final String language;
  final String label;
  final String spanishTitle;
  final String iconImage;
  final int version;
  final String status; // 'draft' | 'published'
  final DateTime updatedAt;
  final String updatedBy;
  final List<CuratedWord> words;

  const TopicPack({
    required this.id,
    this.language = 'es',
    required this.label,
    required this.spanishTitle,
    this.iconImage = '',
    this.version = 1,
    this.status = 'draft',
    required this.updatedAt,
    this.updatedBy = '',
    this.words = const [],
  });

  bool get isPublished => status == 'published';

  List<CuratedWord> get approvedWords =>
      words.where((w) => w.status == 'approved').toList();

  int get approvedCount => approvedWords.length;

  int get draftCount => words.where((w) => w.status != 'approved').length;

  List<String> get duplicateAnswerErrors {
    final seenSpanish = <String>{};
    final seenEnglish = <String>{};
    final errors = <String>[];
    for (final w in words) {
      final es = w.spanish.trim().toLowerCase();
      final en = w.english.trim().toLowerCase();
      if (es.isNotEmpty && !seenSpanish.add(es)) {
        errors.add('Duplicate Spanish answer: "${w.spanish}"');
      }
      if (en.isNotEmpty && !seenEnglish.add(en)) {
        errors.add('Duplicate English word: "${w.english}"');
      }
    }
    return errors;
  }

  String? get publishValidationError {
    if (label.trim().isEmpty) return 'Topic English title is required.';
    if (spanishTitle.trim().isEmpty) return 'Topic Spanish title is required.';
    final approved = approvedWords;
    if (approved.length < 4) {
      return 'Approve at least 4 words before publishing (${approved.length}/4 approved).';
    }
    for (final word in approved) {
      final err = word.validationError;
      if (err != null) {
        return 'Word "${word.english.isEmpty ? word.id : word.english}" is incomplete: $err';
      }
    }
    final dupes = duplicateAnswerErrors;
    if (dupes.isNotEmpty) {
      return dupes.first;
    }
    return null;
  }

  TopicPack copyWith({
    String? language,
    String? label,
    String? spanishTitle,
    String? iconImage,
    int? version,
    String? status,
    DateTime? updatedAt,
    String? updatedBy,
    List<CuratedWord>? words,
  }) {
    return TopicPack(
      id: id,
      language: language ?? this.language,
      label: label ?? this.label,
      spanishTitle: spanishTitle ?? this.spanishTitle,
      iconImage: iconImage ?? this.iconImage,
      version: version ?? this.version,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      words: words ?? this.words,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'language': language,
        'label': label.trim(),
        'spanishTitle': spanishTitle.trim(),
        'iconImage': iconImage.trim(),
        'version': version,
        'status': status,
        'updatedAt': updatedAt.toIso8601String(),
        'updatedBy': updatedBy,
        'words': words.map((w) => w.toMap()).toList(),
      };

  factory TopicPack.fromMap(Map<String, dynamic> map, {String? fallbackId}) {
    final rawWords = (map['words'] as List?) ?? const [];
    final words = rawWords
        .whereType<Map>()
        .map((e) => CuratedWord.fromMap(e.cast<String, dynamic>()))
        .toList();
    return TopicPack(
      id: (map['id'] as String?) ?? fallbackId ?? '',
      language: (map['language'] as String?) ?? 'es',
      label: (map['label'] as String?) ?? fallbackId ?? 'Untitled Topic',
      spanishTitle: (map['spanishTitle'] as String?) ?? '',
      iconImage: (map['iconImage'] as String?) ?? '',
      version: _parseInt(map['version'], 1),
      status: (map['status'] as String?) ?? 'draft',
      updatedAt: _parseTimestamp(map['updatedAt']) ?? DateTime.now().toUtc(),
      updatedBy: (map['updatedBy'] as String?) ?? '',
      words: words,
    );
  }
}

class PlayerActivityEntry {
  final String eventType;
  final String title;
  final String details;
  final String? deviceId;
  final String status;
  final DateTime createdAt;

  const PlayerActivityEntry({
    required this.eventType,
    required this.title,
    required this.details,
    this.deviceId,
    this.status = 'success',
    required this.createdAt,
  });

  factory PlayerActivityEntry.fromMap(Map<String, dynamic> map) {
    return PlayerActivityEntry(
      eventType: (map['eventType'] as String?) ?? 'info',
      title: (map['title'] as String?) ?? '',
      details: (map['details'] as String?) ?? '',
      deviceId: map['deviceId'] as String?,
      status: (map['status'] as String?) ?? 'success',
      createdAt: _parseTimestamp(map['createdAt']) ?? DateTime.now().toUtc(),
    );
  }
}

class PlayerMonitorRecord {
  final String uid;
  final String email;
  final String username;
  final int coins;
  final int gems;
  final int exp;
  final int level;
  final String? activeDeviceId;
  final String? activeDeviceName;
  final DateTime? lastBackupAt;
  final DateTime? lastRestoreAt;
  final DateTime? sessionHeartbeatAt;
  final DateTime updatedAt;
  final List<PlayerActivityEntry> recentLogs;

  const PlayerMonitorRecord({
    required this.uid,
    required this.email,
    required this.username,
    required this.coins,
    required this.gems,
    required this.exp,
    required this.level,
    this.activeDeviceId,
    this.activeDeviceName,
    this.lastBackupAt,
    this.lastRestoreAt,
    this.sessionHeartbeatAt,
    required this.updatedAt,
    this.recentLogs = const [],
  });

  bool get hasActiveDeviceRecently {
    if (sessionHeartbeatAt == null) return false;
    return DateTime.now().toUtc().difference(sessionHeartbeatAt!).inMinutes < 3;
  }

  factory PlayerMonitorRecord.fromMap(
    Map<String, dynamic> map, {
    required String fallbackUid,
  }) {
    final rawLogs = (map['recentLogs'] as List?) ?? const [];
    final logs = rawLogs
        .whereType<Map>()
        .map((e) => PlayerActivityEntry.fromMap(e.cast<String, dynamic>()))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return PlayerMonitorRecord(
      uid: (map['uid'] as String?) ?? fallbackUid,
      email: (map['email'] as String?) ?? '',
      username: (map['username'] as String?) ?? 'Adventurer',
      coins: _parseInt(map['coins']),
      gems: _parseInt(map['gems']),
      exp: _parseInt(map['exp']),
      level: _parseInt(map['level'], 1),
      activeDeviceId: map['activeDeviceId'] as String?,
      activeDeviceName: map['activeDeviceName'] as String?,
      lastBackupAt: _parseTimestamp(map['lastBackupAt']),
      lastRestoreAt: _parseTimestamp(map['lastRestoreAt']),
      sessionHeartbeatAt: _parseTimestamp(map['sessionHeartbeatAt']),
      updatedAt: _parseTimestamp(map['updatedAt']) ?? DateTime.now().toUtc(),
      recentLogs: logs,
    );
  }
}

class AdminAuditLog {
  final String id;
  final String actorEmail;
  final String actorRole;
  final String action;
  final String details;
  final DateTime createdAt;

  const AdminAuditLog({
    required this.id,
    required this.actorEmail,
    required this.actorRole,
    required this.action,
    required this.details,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'actorEmail': actorEmail,
        'actorRole': actorRole,
        'action': action,
        'details': details,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AdminAuditLog.fromMap(Map<String, dynamic> map, {String fallbackId = ''}) {
    return AdminAuditLog(
      id: (map['id'] as String?) ?? fallbackId,
      actorEmail: (map['actorEmail'] as String?) ?? 'unknown',
      actorRole: (map['actorRole'] as String?) ?? 'staff',
      action: (map['action'] as String?) ?? 'UPDATE',
      details: (map['details'] as String?) ?? '',
      createdAt: _parseTimestamp(map['createdAt']) ?? DateTime.now().toUtc(),
    );
  }
}
