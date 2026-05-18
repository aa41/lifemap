import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';

import 'app_environment.dart';
import 'app_localizations.dart';

enum AppThemeMode { day, night }

enum HomeModule {
  dashboard,
  habits,
  checkins,
  running,
  sleep,
  notes,
  photos,
  recap,
  settings,
}

enum MapThemeOption { standard, mint, dusk, pastel }

enum ComicStyle { manga, comic, watercolor, island }

enum AuthMode { guest, wechatPreview }

T _byName<T extends Enum>(List<T> values, String? raw, T fallback) {
  if (raw == null) {
    return fallback;
  }
  for (final value in values) {
    if (value.name == raw) {
      return value;
    }
  }
  return fallback;
}

bool _looksLikeClockLabel(String input) =>
    RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').hasMatch(input);

String _dayKey(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

int _legacyHabitTargetCount(String goalLabel) {
  final daily = RegExp(
    r'(\d+)\s*x\s*/\s*day',
    caseSensitive: false,
  ).firstMatch(goalLabel);
  if (daily != null) {
    return int.tryParse(daily.group(1) ?? '') ?? 1;
  }
  return switch (goalLabel) {
    '3x / week' => 1,
    '5x / week' => 1,
    'weekend' => 1,
    _ => 1,
  };
}

Map<String, dynamic> _latLngToJson(LatLng value) => {
  'lat': value.latitude,
  'lng': value.longitude,
};

LatLng _latLngFromJson(Map<String, dynamic> json) => LatLng(
  (json['lat'] as num?)?.toDouble() ?? 0,
  (json['lng'] as num?)?.toDouble() ?? 0,
);

extension HomeModuleX on HomeModule {
  String get key => name;

  bool get isPrimaryTab => switch (this) {
    HomeModule.dashboard ||
    HomeModule.habits ||
    HomeModule.checkins ||
    HomeModule.running ||
    HomeModule.sleep => true,
    _ => false,
  };

  String get routePath => switch (this) {
    HomeModule.dashboard => '/dashboard',
    HomeModule.habits => '/habits',
    HomeModule.checkins => '/checkins',
    HomeModule.running => '/running',
    HomeModule.sleep => '/sleep',
    HomeModule.notes => '/notes',
    HomeModule.photos => '/photos',
    HomeModule.recap => '/recap',
    HomeModule.settings => '/settings',
  };
}

const List<HomeModule> kPrimaryHomeTabs = [
  HomeModule.dashboard,
  HomeModule.habits,
  HomeModule.checkins,
  HomeModule.running,
  HomeModule.sleep,
];

HomeModule normalizePrimaryTab(HomeModule module) =>
    module.isPrimaryTab ? module : HomeModule.dashboard;

class AppSettings {
  const AppSettings({
    required this.locale,
    required this.themeMode,
    required this.defaultHome,
    required this.mapTheme,
    required this.aiBaseUrl,
    required this.aiApiKey,
    required this.aiTextModel,
    required this.aiImageModel,
    required this.comicStyle,
    required this.vipEnabled,
  });

  final SupportedLocale locale;
  final AppThemeMode themeMode;
  final HomeModule defaultHome;
  final MapThemeOption mapTheme;
  final String aiBaseUrl;
  final String aiApiKey;
  final String aiTextModel;
  final String aiImageModel;
  final ComicStyle comicStyle;
  final bool vipEnabled;

  factory AppSettings.initial() => const AppSettings(
    locale: SupportedLocale.zhHans,
    themeMode: AppThemeMode.day,
    defaultHome: HomeModule.dashboard,
    mapTheme: MapThemeOption.mint,
    aiBaseUrl: 'https://api.openai.com/v1',
    aiApiKey: '',
    aiTextModel: 'gpt-5.5',
    aiImageModel: 'gpt-image-2',
    comicStyle: ComicStyle.manga,
    vipEnabled: false,
  );

  AppSettings copyWith({
    SupportedLocale? locale,
    AppThemeMode? themeMode,
    HomeModule? defaultHome,
    MapThemeOption? mapTheme,
    String? aiBaseUrl,
    String? aiApiKey,
    String? aiTextModel,
    String? aiImageModel,
    ComicStyle? comicStyle,
    bool? vipEnabled,
  }) {
    return AppSettings(
      locale: locale ?? this.locale,
      themeMode: themeMode ?? this.themeMode,
      defaultHome: defaultHome ?? this.defaultHome,
      mapTheme: mapTheme ?? this.mapTheme,
      aiBaseUrl: aiBaseUrl ?? this.aiBaseUrl,
      aiApiKey: aiApiKey ?? this.aiApiKey,
      aiTextModel: aiTextModel ?? this.aiTextModel,
      aiImageModel: aiImageModel ?? this.aiImageModel,
      comicStyle: comicStyle ?? this.comicStyle,
      vipEnabled: vipEnabled ?? this.vipEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
    'locale': locale.name,
    'themeMode': themeMode.name,
    'defaultHome': defaultHome.name,
    'mapTheme': mapTheme.name,
    'aiBaseUrl': aiBaseUrl,
    'aiApiKey': aiApiKey,
    'aiTextModel': aiTextModel,
    'aiImageModel': aiImageModel,
    'comicStyle': comicStyle.name,
    'vipEnabled': vipEnabled,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    locale: _byName(
      SupportedLocale.values,
      json['locale'] as String?,
      SupportedLocale.zhHans,
    ),
    themeMode: _byName(
      AppThemeMode.values,
      json['themeMode'] as String?,
      AppThemeMode.day,
    ),
    defaultHome: normalizePrimaryTab(
      _byName(
        HomeModule.values,
        json['defaultHome'] as String?,
        HomeModule.dashboard,
      ),
    ),
    mapTheme: _byName(
      MapThemeOption.values,
      json['mapTheme'] as String?,
      MapThemeOption.mint,
    ),
    aiBaseUrl: json['aiBaseUrl'] as String? ?? 'https://api.openai.com/v1',
    aiApiKey: json['aiApiKey'] as String? ?? '',
    aiTextModel:
        json['aiTextModel'] as String? ??
        json['aiModel'] as String? ??
        'gpt-5.5',
    aiImageModel: json['aiImageModel'] as String? ?? 'gpt-image-2',
    comicStyle: _byName(
      ComicStyle.values,
      json['comicStyle'] as String?,
      ComicStyle.manga,
    ),
    vipEnabled: json['vipEnabled'] as bool? ?? false,
  );
}

class Habit {
  const Habit({
    required this.id,
    required this.title,
    required this.emoji,
    required this.color,
    required this.goalLabel,
    required this.dailyTargetCount,
    required this.reminderTime,
    required this.reminderTimes,
    required this.reminderNote,
    required this.streak,
    required this.completedToday,
    required this.completedCountToday,
    required this.completedOnDayKey,
  });

  final String id;
  final String title;
  final String emoji;
  final Color color;
  final String goalLabel;
  final int dailyTargetCount;
  final String reminderTime;
  final List<String> reminderTimes;
  final String reminderNote;
  final int streak;
  final bool completedToday;
  final int completedCountToday;
  final String completedOnDayKey;

  String get reminderLabel => [
    if (reminderTimes.isNotEmpty) reminderTimes.join(' · ') else reminderTime,
    reminderNote,
  ].where((item) => item.trim().isNotEmpty).join(' · ');

  bool get isCompletedToday =>
      completedToday && completedOnDayKey == _dayKey(DateTime.now());

  int get todayCompletedCount =>
      completedOnDayKey == _dayKey(DateTime.now()) ? completedCountToday : 0;

  Habit copyWith({
    String? title,
    String? emoji,
    Color? color,
    String? goalLabel,
    int? dailyTargetCount,
    String? reminderTime,
    List<String>? reminderTimes,
    String? reminderNote,
    int? streak,
    bool? completedToday,
    int? completedCountToday,
    String? completedOnDayKey,
  }) {
    return Habit(
      id: id,
      title: title ?? this.title,
      emoji: emoji ?? this.emoji,
      color: color ?? this.color,
      goalLabel: goalLabel ?? this.goalLabel,
      dailyTargetCount: dailyTargetCount ?? this.dailyTargetCount,
      reminderTime: reminderTime ?? this.reminderTime,
      reminderTimes: reminderTimes ?? this.reminderTimes,
      reminderNote: reminderNote ?? this.reminderNote,
      streak: streak ?? this.streak,
      completedToday: completedToday ?? this.completedToday,
      completedCountToday: completedCountToday ?? this.completedCountToday,
      completedOnDayKey: completedOnDayKey ?? this.completedOnDayKey,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'emoji': emoji,
    'color': color.toARGB32(),
    'goalLabel': goalLabel,
    'dailyTargetCount': dailyTargetCount,
    'reminderTime': reminderTime,
    'reminderTimes': reminderTimes,
    'reminderNote': reminderNote,
    'streak': streak,
    'completedToday': completedToday,
    'completedCountToday': completedCountToday,
    'completedOnDayKey': completedOnDayKey,
  };

  factory Habit.fromJson(Map<String, dynamic> json) {
    final legacyReminder = json['reminderLabel'] as String? ?? '';
    final reminderTime = json['reminderTime'] as String? ?? '';
    final reminderNote = json['reminderNote'] as String? ?? '';
    final normalizedTime = reminderTime.isNotEmpty
        ? reminderTime
        : (_looksLikeClockLabel(legacyReminder) ? legacyReminder : '');
    final normalizedNote = reminderNote.isNotEmpty
        ? reminderNote
        : (_looksLikeClockLabel(legacyReminder) ? '' : legacyReminder);
    final explicitReminderTimes =
        (json['reminderTimes'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .where((item) => _looksLikeClockLabel(item))
            .toList();
    final reminderTimes = explicitReminderTimes.isNotEmpty
        ? explicitReminderTimes
        : (normalizedTime.isNotEmpty ? [normalizedTime] : const <String>[]);
    final dailyTargetCount =
        (json['dailyTargetCount'] as num?)?.toInt() ??
        _legacyHabitTargetCount(json['goalLabel'] as String? ?? '1x / day');
    final completedToday = json['completedToday'] as bool? ?? false;
    final completedOnDayKey =
        json['completedOnDayKey'] as String? ??
        (completedToday ? _dayKey(DateTime.now()) : '');
    return Habit(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      emoji: json['emoji'] as String? ?? '🌱',
      color: Color((json['color'] as num?)?.toInt() ?? 0xFF82D5BB),
      goalLabel: json['goalLabel'] as String? ?? '1x',
      dailyTargetCount: dailyTargetCount,
      reminderTime: normalizedTime,
      reminderTimes: reminderTimes,
      reminderNote: normalizedNote,
      streak: (json['streak'] as num?)?.toInt() ?? 0,
      completedToday: completedToday,
      completedCountToday:
          (json['completedCountToday'] as num?)?.toInt() ??
          (completedToday ? dailyTargetCount : 0),
      completedOnDayKey: completedOnDayKey,
    );
  }
}

class CheckInEntry {
  const CheckInEntry({
    required this.id,
    required this.title,
    required this.note,
    required this.mood,
    required this.location,
    required this.time,
    required this.photos,
  });

  final String id;
  final String title;
  final String note;
  final String mood;
  final LatLng location;
  final DateTime time;
  final List<String> photos;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'note': note,
    'mood': mood,
    'location': _latLngToJson(location),
    'time': time.toIso8601String(),
    'photos': photos,
  };

  factory CheckInEntry.fromJson(Map<String, dynamic> json) => CheckInEntry(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    note: json['note'] as String? ?? '',
    mood: json['mood'] as String? ?? 'gentle',
    location: _latLngFromJson(
      (json['location'] as Map<String, dynamic>?) ?? const {},
    ),
    time: DateTime.tryParse(json['time'] as String? ?? '') ?? DateTime.now(),
    photos: (json['photos'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList(),
  );
}

class SleepEntry {
  const SleepEntry({
    required this.id,
    required this.bedtime,
    required this.waketime,
    required this.quality,
    required this.note,
  });

  final String id;
  final DateTime bedtime;
  final DateTime waketime;
  final int quality;
  final String note;

  Duration get duration {
    final normalizedWake = waketime.isBefore(bedtime)
        ? waketime.add(const Duration(days: 1))
        : waketime;
    return normalizedWake.difference(bedtime);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'bedtime': bedtime.toIso8601String(),
    'waketime': waketime.toIso8601String(),
    'quality': quality,
    'note': note,
  };

  factory SleepEntry.fromJson(Map<String, dynamic> json) => SleepEntry(
    id: json['id'] as String? ?? '',
    bedtime:
        DateTime.tryParse(json['bedtime'] as String? ?? '') ?? DateTime.now(),
    waketime:
        DateTime.tryParse(json['waketime'] as String? ?? '') ?? DateTime.now(),
    quality: (json['quality'] as num?)?.toInt() ?? 0,
    note: json['note'] as String? ?? '',
  );
}

class DiaryNote {
  const DiaryNote({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
  });

  final String id;
  final String title;
  final String body;
  final DateTime time;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'time': time.toIso8601String(),
  };

  factory DiaryNote.fromJson(Map<String, dynamic> json) => DiaryNote(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    body: json['body'] as String? ?? '',
    time: DateTime.tryParse(json['time'] as String? ?? '') ?? DateTime.now(),
  );
}

class PhotoMoment {
  const PhotoMoment({
    required this.id,
    required this.caption,
    required this.paths,
    required this.comicSummary,
    this.comicImagePath,
  });

  final String id;
  final String caption;
  final List<String> paths;
  final String comicSummary;
  final String? comicImagePath;

  PhotoMoment copyWith({
    String? caption,
    List<String>? paths,
    String? comicSummary,
    String? comicImagePath,
  }) {
    return PhotoMoment(
      id: id,
      caption: caption ?? this.caption,
      paths: paths ?? this.paths,
      comicSummary: comicSummary ?? this.comicSummary,
      comicImagePath: comicImagePath ?? this.comicImagePath,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'caption': caption,
    'paths': paths,
    'comicSummary': comicSummary,
    'comicImagePath': comicImagePath,
  };

  factory PhotoMoment.fromJson(Map<String, dynamic> json) => PhotoMoment(
    id: json['id'] as String? ?? '',
    caption: json['caption'] as String? ?? '',
    paths: (json['paths'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList(),
    comicSummary: json['comicSummary'] as String? ?? '',
    comicImagePath: json['comicImagePath'] as String?,
  );
}

class RunSession {
  const RunSession({
    required this.id,
    required this.name,
    required this.startedAt,
    required this.seconds,
    required this.distanceKm,
    required this.isActive,
    required this.route,
  });

  final String id;
  final String name;
  final DateTime startedAt;
  final int seconds;
  final double distanceKm;
  final bool isActive;
  final List<LatLng> route;

  RunSession copyWith({
    int? seconds,
    double? distanceKm,
    bool? isActive,
    List<LatLng>? route,
  }) {
    return RunSession(
      id: id,
      name: name,
      startedAt: startedAt,
      seconds: seconds ?? this.seconds,
      distanceKm: distanceKm ?? this.distanceKm,
      isActive: isActive ?? this.isActive,
      route: route ?? this.route,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'startedAt': startedAt.toIso8601String(),
    'seconds': seconds,
    'distanceKm': distanceKm,
    'isActive': isActive,
    'route': route.map(_latLngToJson).toList(),
  };

  factory RunSession.fromJson(Map<String, dynamic> json) => RunSession(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    startedAt:
        DateTime.tryParse(json['startedAt'] as String? ?? '') ?? DateTime.now(),
    seconds: (json['seconds'] as num?)?.toInt() ?? 0,
    distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0,
    isActive: json['isActive'] as bool? ?? false,
    route: (json['route'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(_latLngFromJson)
        .toList(),
  );
}

class DailyRecap {
  const DailyRecap({
    required this.title,
    required this.body,
    required this.xpReward,
    required this.moodTag,
  });

  final String title;
  final String body;
  final int xpReward;
  final String moodTag;

  Map<String, dynamic> toJson() => {
    'title': title,
    'body': body,
    'xpReward': xpReward,
    'moodTag': moodTag,
  };

  factory DailyRecap.fromJson(Map<String, dynamic> json) => DailyRecap(
    title: json['title'] as String? ?? '',
    body: json['body'] as String? ?? '',
    xpReward: (json['xpReward'] as num?)?.toInt() ?? 0,
    moodTag: json['moodTag'] as String? ?? '',
  );
}

class AuthSession {
  const AuthSession({
    required this.mode,
    required this.nickname,
    required this.level,
  });

  final AuthMode mode;
  final String nickname;
  final int level;

  bool get isGuest => mode == AuthMode.guest;

  AuthSession copyWith({AuthMode? mode, String? nickname, int? level}) {
    return AuthSession(
      mode: mode ?? this.mode,
      nickname: nickname ?? this.nickname,
      level: level ?? this.level,
    );
  }

  Map<String, dynamic> toJson() => {
    'mode': mode.name,
    'nickname': nickname,
    'level': level,
  };

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final legacyGuest = json['isGuest'] as bool?;
    return AuthSession(
      mode: legacyGuest != null
          ? (legacyGuest ? AuthMode.guest : AuthMode.wechatPreview)
          : _byName(AuthMode.values, json['mode'] as String?, AuthMode.guest),
      nickname: json['nickname'] as String? ?? '',
      level: (json['level'] as num?)?.toInt() ?? 1,
    );
  }
}

const LatLng kInitialMapCenter = LatLng(35.8617, 104.1954);

class AppState {
  const AppState({
    required this.settings,
    required this.session,
    required this.habits,
    required this.checkIns,
    required this.sleepEntries,
    required this.notes,
    required this.photoMoments,
    required this.runSession,
    required this.lastRecap,
    required this.selectedHome,
    required this.currentLocation,
    required this.permissionStatuses,
    required this.locationServiceEnabled,
    required this.mapSketchPoints,
    required this.mapDrawingEnabled,
  });

  final AppSettings settings;
  final AuthSession session;
  final List<Habit> habits;
  final List<CheckInEntry> checkIns;
  final List<SleepEntry> sleepEntries;
  final List<DiaryNote> notes;
  final List<PhotoMoment> photoMoments;
  final RunSession runSession;
  final DailyRecap lastRecap;
  final HomeModule selectedHome;
  final LatLng currentLocation;
  final Map<String, String> permissionStatuses;
  final bool locationServiceEnabled;
  final List<LatLng> mapSketchPoints;
  final bool mapDrawingEnabled;

  AppState copyWith({
    AppSettings? settings,
    AuthSession? session,
    List<Habit>? habits,
    List<CheckInEntry>? checkIns,
    List<SleepEntry>? sleepEntries,
    List<DiaryNote>? notes,
    List<PhotoMoment>? photoMoments,
    RunSession? runSession,
    DailyRecap? lastRecap,
    HomeModule? selectedHome,
    LatLng? currentLocation,
    Map<String, String>? permissionStatuses,
    bool? locationServiceEnabled,
    List<LatLng>? mapSketchPoints,
    bool? mapDrawingEnabled,
  }) {
    return AppState(
      settings: settings ?? this.settings,
      session: session ?? this.session,
      habits: habits ?? this.habits,
      checkIns: checkIns ?? this.checkIns,
      sleepEntries: sleepEntries ?? this.sleepEntries,
      notes: notes ?? this.notes,
      photoMoments: photoMoments ?? this.photoMoments,
      runSession: runSession ?? this.runSession,
      lastRecap: lastRecap ?? this.lastRecap,
      selectedHome: selectedHome ?? this.selectedHome,
      currentLocation: currentLocation ?? this.currentLocation,
      permissionStatuses: permissionStatuses ?? this.permissionStatuses,
      locationServiceEnabled:
          locationServiceEnabled ?? this.locationServiceEnabled,
      mapSketchPoints: mapSketchPoints ?? this.mapSketchPoints,
      mapDrawingEnabled: mapDrawingEnabled ?? this.mapDrawingEnabled,
    );
  }

  factory AppState.seeded() {
    final now = DateTime.now();
    return AppState(
      settings: AppSettings.initial(),
      session: const AuthSession(mode: AuthMode.guest, nickname: '', level: 1),
      habits: const [],
      checkIns: const [],
      sleepEntries: const [],
      notes: const [],
      photoMoments: const [],
      runSession: RunSession(
        id: 'run_current',
        name: '',
        startedAt: now,
        seconds: 0,
        distanceKm: 0,
        isActive: false,
        route: const [],
      ),
      lastRecap: const DailyRecap(
        title: '今天还没有新的回忆',
        body: '先去记录一次习惯、一次打卡或一段笔记，AI 小屋就会把今天整理成一张更温柔的岛屿卡片。',
        xpReward: 0,
        moodTag: '等待启程',
      ),
      selectedHome: HomeModule.dashboard,
      currentLocation: kInitialMapCenter,
      permissionStatuses: const {},
      locationServiceEnabled: true,
      mapSketchPoints: const [],
      mapDrawingEnabled: false,
    );
  }

  Map<String, dynamic> toJson() => {
    'settings': settings.toJson(),
    'session': session.toJson(),
    'habits': habits.map((item) => item.toJson()).toList(),
    'checkIns': checkIns.map((item) => item.toJson()).toList(),
    'sleepEntries': sleepEntries.map((item) => item.toJson()).toList(),
    'notes': notes.map((item) => item.toJson()).toList(),
    'photoMoments': photoMoments.map((item) => item.toJson()).toList(),
    'runSession': runSession.toJson(),
    'lastRecap': lastRecap.toJson(),
    'selectedHome': selectedHome.name,
    'currentLocation': _latLngToJson(currentLocation),
    'permissionStatuses': permissionStatuses,
    'locationServiceEnabled': locationServiceEnabled,
    'mapSketchPoints': mapSketchPoints.map(_latLngToJson).toList(),
    'mapDrawingEnabled': mapDrawingEnabled,
  };

  factory AppState.fromJson(Map<String, dynamic> json) {
    final seeded = AppState.seeded();
    final settings = AppSettings.fromJson(
      (json['settings'] as Map<String, dynamic>?) ??
          (json.containsKey('locale') ? json : const <String, dynamic>{}),
    );
    return AppState(
      settings: settings,
      session: AuthSession.fromJson(
        (json['session'] as Map<String, dynamic>?) ?? const {},
      ),
      habits: (json['habits'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Habit.fromJson)
          .toList(),
      checkIns: (json['checkIns'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(CheckInEntry.fromJson)
          .toList(),
      sleepEntries: (json['sleepEntries'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SleepEntry.fromJson)
          .toList(),
      notes: (json['notes'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(DiaryNote.fromJson)
          .toList(),
      photoMoments: (json['photoMoments'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PhotoMoment.fromJson)
          .toList(),
      runSession: RunSession.fromJson(
        (json['runSession'] as Map<String, dynamic>?) ?? const {},
      ),
      lastRecap: DailyRecap.fromJson(
        (json['lastRecap'] as Map<String, dynamic>?) ??
            seeded.lastRecap.toJson(),
      ),
      selectedHome: _byName(
        HomeModule.values,
        json['selectedHome'] as String?,
        settings.defaultHome,
      ),
      currentLocation: _latLngFromJson(
        (json['currentLocation'] as Map<String, dynamic>?) ??
            _latLngToJson(seeded.currentLocation),
      ),
      permissionStatuses:
          (json['permissionStatuses'] as Map<String, dynamic>? ?? const {}).map(
            (key, value) => MapEntry(key, value.toString()),
          ),
      locationServiceEnabled:
          json['locationServiceEnabled'] as bool? ??
          seeded.locationServiceEnabled,
      mapSketchPoints: (json['mapSketchPoints'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(_latLngFromJson)
          .toList(),
      mapDrawingEnabled: json['mapDrawingEnabled'] as bool? ?? false,
    )._withFallbacks(seeded);
  }

  AppState _withFallbacks(AppState seeded) => copyWith(
    habits: habits
        .map(
          (habit) => habit.completedOnDayKey == _dayKey(DateTime.now())
              ? habit
              : habit.copyWith(
                  completedToday: false,
                  completedCountToday: 0,
                  completedOnDayKey: '',
                ),
        )
        .toList(),
    runSession: runSession.id.isEmpty ? seeded.runSession : runSession,
  );
}

class AppStateNotifier extends StateNotifier<AppState> {
  AppStateNotifier() : super(AppState.seeded()) {
    _loadState();
  }

  static const _legacySettingsKey = 'lifemap_settings';
  static const _stateKey = 'lifemap_app_state';
  final _uuid = const Uuid();
  Timer? _persistDebounce;

  void _loadState() {
    final rawState = appPrefs.getString(_stateKey);
    if (rawState != null) {
      final decoded = jsonDecode(rawState) as Map<String, dynamic>;
      final restored = AppState.fromJson(decoded);
      state = restored.copyWith(selectedHome: HomeModule.dashboard);
      return;
    }

    final rawSettings = appPrefs.getString(_legacySettingsKey);
    if (rawSettings == null) {
      state = state.copyWith(selectedHome: HomeModule.dashboard);
      _persistState();
      return;
    }

    final decoded = jsonDecode(rawSettings) as Map<String, dynamic>;
    final settings = AppSettings.fromJson(decoded);
    state = state.copyWith(
      settings: settings,
      selectedHome: HomeModule.dashboard,
    );
    _persistState();
  }

  void _persistState() {
    appPrefs.setString(_stateKey, jsonEncode(_persistableState().toJson()));
  }

  void _schedulePersist([Duration delay = const Duration(seconds: 8)]) {
    _persistDebounce?.cancel();
    _persistDebounce = Timer(delay, _persistState);
  }

  AppState _persistableState() {
    final route = state.runSession.route;
    final routeStep = route.length > 240 ? (route.length / 240).ceil() : 1;
    final persistedRoute = routeStep == 1
        ? route
        : [
            for (var i = 0; i < route.length; i += routeStep) route[i],
            if (route.isNotEmpty &&
                route.last !=
                    route[(route.length - 1) ~/ routeStep * routeStep])
              route.last,
          ];
    final sketch = state.mapSketchPoints;
    final sketchStep = sketch.length > 180 ? (sketch.length / 180).ceil() : 1;
    final persistedSketch = sketchStep == 1
        ? sketch
        : [for (var i = 0; i < sketch.length; i += sketchStep) sketch[i]];
    return state.copyWith(
      runSession: state.runSession.copyWith(route: persistedRoute),
      mapSketchPoints: persistedSketch,
    );
  }

  Future<void> _saveLegacySettings(AppSettings settings) async {
    await appPrefs.setString(_legacySettingsKey, jsonEncode(settings.toJson()));
  }

  Future<void> updateSettings(AppSettings settings) async {
    state = state.copyWith(settings: settings);
    _persistState();
    await _saveLegacySettings(settings);
  }

  void setSelectedHome(HomeModule module) {
    state = state.copyWith(selectedHome: module);
    _persistState();
  }

  void setGuestMode() {
    state = state.copyWith(
      session: state.session.copyWith(
        mode: AuthMode.guest,
        nickname: '',
        level: state.session.level < 7 ? 7 : state.session.level,
      ),
    );
    _persistState();
  }

  void setWeChatPreview({String nickname = ''}) {
    state = state.copyWith(
      session: state.session.copyWith(
        mode: AuthMode.wechatPreview,
        nickname: nickname,
        level: state.session.level < 12 ? 12 : state.session.level,
      ),
    );
    _persistState();
  }

  Future<void> setVipEnabled(bool value) async {
    await updateSettings(state.settings.copyWith(vipEnabled: value));
  }

  Habit? saveHabit({
    String? id,
    required String title,
    required String emoji,
    required Color color,
    required String goalLabel,
    required int dailyTargetCount,
    required String reminderTime,
    required List<String> reminderTimes,
    required String reminderNote,
  }) {
    final normalizedTitle = title.trim();
    if (normalizedTitle.isEmpty) {
      return null;
    }
    if (id == null) {
      final habit = Habit(
        id: _uuid.v4(),
        title: normalizedTitle,
        emoji: emoji,
        color: color,
        goalLabel: goalLabel,
        dailyTargetCount: dailyTargetCount,
        reminderTime: reminderTime,
        reminderTimes: reminderTimes,
        reminderNote: reminderNote,
        streak: 0,
        completedToday: false,
        completedCountToday: 0,
        completedOnDayKey: '',
      );
      state = state.copyWith(habits: [habit, ...state.habits]);
      _persistState();
      return habit;
    }

    Habit? updatedHabit;
    state = state.copyWith(
      habits: state.habits
          .map(
            (habit) => habit.id == id
                ? updatedHabit = habit.copyWith(
                    title: normalizedTitle,
                    emoji: emoji,
                    color: color,
                    goalLabel: goalLabel,
                    dailyTargetCount: dailyTargetCount,
                    reminderTime: reminderTime,
                    reminderTimes: reminderTimes,
                    reminderNote: reminderNote,
                    completedToday:
                        habit.completedOnDayKey == _dayKey(DateTime.now()) &&
                        habit.completedCountToday >= dailyTargetCount,
                    completedCountToday:
                        habit.completedOnDayKey == _dayKey(DateTime.now())
                        ? habit.completedCountToday.clamp(0, dailyTargetCount)
                        : 0,
                    completedOnDayKey:
                        habit.completedOnDayKey == _dayKey(DateTime.now())
                        ? habit.completedOnDayKey
                        : '',
                  )
                : habit,
          )
          .toList(),
    );
    _persistState();
    return updatedHabit;
  }

  void removeHabit(String id) {
    state = state.copyWith(
      habits: state.habits.where((habit) => habit.id != id).toList(),
    );
    _persistState();
  }

  void toggleHabit(String id) {
    final today = _dayKey(DateTime.now());
    final updated = state.habits
        .map(
          (habit) => habit.id == id
              ? () {
                  final currentCount = habit.completedOnDayKey == today
                      ? habit.completedCountToday
                      : 0;
                  if (currentCount >= habit.dailyTargetCount) {
                    return habit.copyWith(
                      completedToday: true,
                      completedCountToday: currentCount,
                      completedOnDayKey: today,
                    );
                  }
                  final nextCount = currentCount + 1;
                  final reachedTarget = nextCount >= habit.dailyTargetCount;
                  return habit.copyWith(
                    completedToday: reachedTarget,
                    completedCountToday: nextCount,
                    completedOnDayKey: today,
                    streak: reachedTarget && !habit.isCompletedToday
                        ? habit.streak + 1
                        : habit.streak,
                  );
                }()
              : habit,
        )
        .toList();
    state = state.copyWith(habits: updated);
    _persistState();
  }

  void addCheckIn({
    required String title,
    required String note,
    required String mood,
    required List<String> photos,
    LatLng? location,
  }) {
    final entry = CheckInEntry(
      id: _uuid.v4(),
      title: title,
      note: note,
      mood: mood,
      location: location ?? state.currentLocation,
      time: DateTime.now(),
      photos: photos,
    );
    state = state.copyWith(checkIns: [entry, ...state.checkIns]);
    _persistState();
  }

  DiaryNote addNote(String title, String body) {
    final note = DiaryNote(
      id: _uuid.v4(),
      title: title,
      body: body,
      time: DateTime.now(),
    );
    state = state.copyWith(notes: [note, ...state.notes]);
    _persistState();
    return note;
  }

  void updateNote({
    required String id,
    required String title,
    required String body,
  }) {
    state = state.copyWith(
      notes: state.notes
          .map(
            (note) => note.id == id
                ? DiaryNote(
                    id: note.id,
                    title: title,
                    body: body,
                    time: DateTime.now(),
                  )
                : note,
          )
          .toList(),
    );
    _persistState();
  }

  void removeNote(String id) {
    state = state.copyWith(
      notes: state.notes.where((note) => note.id != id).toList(),
    );
    _persistState();
  }

  PhotoMoment addPhotoMoment(
    String caption,
    List<String> paths,
    String comicSummary, {
    String? comicImagePath,
  }) {
    final moment = PhotoMoment(
      id: _uuid.v4(),
      caption: caption,
      paths: paths,
      comicSummary: comicSummary,
      comicImagePath: comicImagePath,
    );
    state = state.copyWith(photoMoments: [moment, ...state.photoMoments]);
    _persistState();
    return moment;
  }

  void updatePhotoMoment({
    required String id,
    required String caption,
    required List<String> paths,
  }) {
    state = state.copyWith(
      photoMoments: state.photoMoments
          .map(
            (moment) => moment.id == id
                ? moment.copyWith(caption: caption, paths: paths)
                : moment,
          )
          .toList(),
    );
    _persistState();
  }

  void updatePhotoMomentComic({
    required String id,
    required String comicSummary,
    String? comicImagePath,
  }) {
    state = state.copyWith(
      photoMoments: state.photoMoments
          .map(
            (moment) => moment.id == id
                ? moment.copyWith(
                    comicSummary: comicSummary,
                    comicImagePath: comicImagePath,
                  )
                : moment,
          )
          .toList(),
    );
    _persistState();
  }

  void removePhotoMoment(String id) {
    state = state.copyWith(
      photoMoments: state.photoMoments
          .where((moment) => moment.id != id)
          .toList(),
    );
    _persistState();
  }

  void addSleepEntry(SleepEntry entry) {
    state = state.copyWith(sleepEntries: [entry, ...state.sleepEntries]);
    _persistState();
  }

  void setRecap(DailyRecap recap) {
    state = state.copyWith(lastRecap: recap);
    _persistState();
  }

  void setLocation(LatLng location) {
    state = state.copyWith(currentLocation: location);
    _schedulePersist(const Duration(seconds: 20));
  }

  void updateRunSession(RunSession session) {
    state = state.copyWith(runSession: session);
    if (session.isActive) {
      _schedulePersist();
    } else {
      _persistState();
    }
  }

  void updatePermissionStatus(String key, String value) {
    final next = Map<String, String>.from(state.permissionStatuses);
    next[key] = value;
    state = state.copyWith(permissionStatuses: next);
  }

  void updateLocationServiceEnabled(bool value) {
    state = state.copyWith(locationServiceEnabled: value);
  }

  void setMapDrawingEnabled(bool value) {
    state = state.copyWith(mapDrawingEnabled: value);
    _schedulePersist(const Duration(seconds: 3));
  }

  void clearMapSketch() {
    state = state.copyWith(mapSketchPoints: const []);
    _persistState();
  }

  void addMapSketchPoint(LatLng point) {
    state = state.copyWith(mapSketchPoints: [...state.mapSketchPoints, point]);
    _schedulePersist(const Duration(seconds: 3));
  }

  void appendTrackPoint(LatLng point) {
    final route = [...state.runSession.route, point];
    const distance = Distance();
    var distanceKm = 0.0;
    for (var i = 1; i < route.length; i++) {
      distanceKm += distance.as(LengthUnit.Kilometer, route[i - 1], route[i]);
    }
    state = state.copyWith(
      currentLocation: point,
      runSession: state.runSession.copyWith(
        route: route,
        distanceKm: distanceKm,
      ),
    );
    _schedulePersist();
  }

  @override
  void dispose() {
    _persistDebounce?.cancel();
    super.dispose();
  }
}

final appStateProvider = StateNotifierProvider<AppStateNotifier, AppState>((
  ref,
) {
  return AppStateNotifier();
});
