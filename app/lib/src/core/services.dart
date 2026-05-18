import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'app_state.dart';

Future<SharedPreferences> initCorePreferences() =>
    SharedPreferences.getInstance();

Future<void> initCoreServices() async {
  tz.initializeTimeZones();
  final timeZoneName = await FlutterTimezone.getLocalTimezone();
  tz.setLocalLocation(tz.getLocation(timeZoneName.identifier));
}

enum PermissionPurpose { location, photos, notifications, alarm }

class PermissionMeta {
  const PermissionMeta({required this.permission, required this.descKey});

  final Permission permission;
  final String descKey;
}

class PermissionService {
  const PermissionService();

  static const _map = <PermissionPurpose, PermissionMeta>{
    PermissionPurpose.location: PermissionMeta(
      permission: Permission.locationWhenInUse,
      descKey: 'locationReason',
    ),
    PermissionPurpose.photos: PermissionMeta(
      permission: Permission.photos,
      descKey: 'photoReason',
    ),
    PermissionPurpose.notifications: PermissionMeta(
      permission: Permission.notification,
      descKey: 'notificationReason',
    ),
    PermissionPurpose.alarm: PermissionMeta(
      permission: Permission.scheduleExactAlarm,
      descKey: 'alarmReason',
    ),
  };

  PermissionMeta meta(PermissionPurpose purpose) => _map[purpose]!;

  Future<PermissionStatus> status(PermissionPurpose purpose) async {
    if (purpose != PermissionPurpose.photos || !Platform.isAndroid) {
      return meta(purpose).permission.status;
    }

    final photoStatus = await Permission.photos.status;
    if (photoStatus == PermissionStatus.granted ||
        photoStatus == PermissionStatus.limited) {
      return photoStatus;
    }

    final storageStatus = await Permission.storage.status;
    if (storageStatus == PermissionStatus.granted ||
        storageStatus == PermissionStatus.limited) {
      return storageStatus;
    }

    if (photoStatus == PermissionStatus.permanentlyDenied ||
        storageStatus == PermissionStatus.permanentlyDenied) {
      return PermissionStatus.permanentlyDenied;
    }

    return photoStatus;
  }

  Future<PermissionStatus> request(PermissionPurpose purpose) async {
    if (purpose != PermissionPurpose.photos || !Platform.isAndroid) {
      return meta(purpose).permission.request();
    }

    final photoStatus = await Permission.photos.request();
    if (photoStatus == PermissionStatus.granted ||
        photoStatus == PermissionStatus.limited) {
      return photoStatus;
    }

    final storageStatus = await Permission.storage.request();
    if (storageStatus == PermissionStatus.granted ||
        storageStatus == PermissionStatus.limited) {
      return storageStatus;
    }

    if (photoStatus == PermissionStatus.permanentlyDenied ||
        storageStatus == PermissionStatus.permanentlyDenied) {
      return PermissionStatus.permanentlyDenied;
    }

    return storageStatus;
  }

  Future<Map<PermissionPurpose, PermissionStatus>> snapshotAll() async {
    final result = <PermissionPurpose, PermissionStatus>{};
    for (final purpose in PermissionPurpose.values) {
      result[purpose] = await status(purpose);
    }
    return result;
  }

  Future<bool> requestBackgroundLocationIfPossible() async {
    final status = await Permission.locationAlways.request();
    return status == ph.PermissionStatus.granted ||
        status == ph.PermissionStatus.limited;
  }

  Future<void> openAppSettingsPage() => openAppSettings();
}

class NotificationService {
  NotificationService() : _plugin = FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  Future<void> initialize() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    const settings = InitializationSettings(android: android, iOS: ios);
    await _plugin.initialize(settings: settings);
  }

  Future<void> showReminder({
    required int id,
    required String title,
    required String body,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'lifemap_daily',
        'LifeMap reminders',
        channelDescription: 'LifeMap daily reminders',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
    );
  }

  Future<void> scheduleBedtimeReminder({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'lifemap_sleep',
        'LifeMap sleep',
        channelDescription: 'Sleep and routine reminders',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  Future<void> scheduleDailyReminder({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'lifemap_habit',
        'LifeMap habits',
        channelDescription: 'Habit reminder notifications',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelReminder(int id) async {
    await _plugin.cancel(id: id);
  }
}

class LocationService {
  Future<bool> isServiceEnabled() => geo.Geolocator.isLocationServiceEnabled();

  Stream<geo.ServiceStatus> serviceStatusStream() =>
      geo.Geolocator.getServiceStatusStream();

  Future<geo.Position?> currentPosition() async {
    try {
      return await geo.Geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(
          accuracy: geo.LocationAccuracy.high,
        ),
      );
    } catch (_) {
      return geo.Geolocator.getLastKnownPosition();
    }
  }

  Stream<geo.Position> track({required bool backgroundHint}) {
    final settings = switch (defaultTargetPlatform) {
      TargetPlatform.android => geo.AndroidSettings(
        accuracy: geo.LocationAccuracy.high,
        distanceFilter: 8,
        intervalDuration: const Duration(seconds: 6),
        foregroundNotificationConfig: const geo.ForegroundNotificationConfig(
          notificationTitle: 'LifeMap is tracing your island path',
          notificationText:
              'Your route keeps growing even when the screen rests.',
          enableWakeLock: true,
        ),
      ),
      TargetPlatform.iOS || TargetPlatform.macOS => geo.AppleSettings(
        accuracy: geo.LocationAccuracy.best,
        distanceFilter: 8,
        activityType: geo.ActivityType.fitness,
        allowBackgroundLocationUpdates: backgroundHint,
        showBackgroundLocationIndicator: backgroundHint,
      ),
      _ => const geo.LocationSettings(
        accuracy: geo.LocationAccuracy.high,
        distanceFilter: 8,
      ),
    };
    return geo.Geolocator.getPositionStream(locationSettings: settings);
  }
}

class MediaService {
  MediaService() : _picker = ImagePicker();

  final ImagePicker _picker;

  Future<List<String>> pickMultiImagePaths() async {
    final images = await _picker.pickMultiImage(limit: 9, imageQuality: 88);
    return images.map((item) => item.path).toList();
  }

  Future<String?> takePhotoPath() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 88,
    );
    return file?.path;
  }
}

class ComicGenerationResult {
  const ComicGenerationResult({required this.summary, this.imagePath});

  final String summary;
  final String? imagePath;
}

class AiService {
  const AiService();

  Future<DailyRecap> generateRecap(AppState state) async {
    final settings = state.settings;
    if (settings.aiApiKey.trim().isEmpty) {
      return _localRecap(state);
    }

    final dio = Dio(
      BaseOptions(
        baseUrl: settings.aiBaseUrl,
        headers: {'Authorization': 'Bearer ${settings.aiApiKey}'},
      ),
    );

    try {
      final response = await dio.post<Map<String, dynamic>>(
        '/responses',
        data: {
          'model': settings.aiTextModel,
          'input': [
            {
              'role': 'system',
              'content': [
                {
                  'type': 'input_text',
                  'text':
                      'You are a warm and game-like memory companion. Return JSON with title, body, xpReward, moodTag. Keep it positive and concise.',
                },
              ],
            },
            {
              'role': 'user',
              'content': [
                {'type': 'input_text', 'text': _buildSummaryPrompt(state)},
              ],
            },
          ],
          'text': {
            'format': {
              'type': 'json_schema',
              'name': 'daily_recap',
              'schema': {
                'type': 'object',
                'properties': {
                  'title': {'type': 'string'},
                  'body': {'type': 'string'},
                  'xpReward': {'type': 'integer'},
                  'moodTag': {'type': 'string'},
                },
                'required': ['title', 'body', 'xpReward', 'moodTag'],
                'additionalProperties': false,
              },
            },
          },
        },
      );
      final parsed = _extractJson(response.data);
      return DailyRecap(
        title: parsed['title'] as String? ?? 'Today glowed softly',
        body: parsed['body'] as String? ?? _localRecap(state).body,
        xpReward: (parsed['xpReward'] as num?)?.toInt() ?? 36,
        moodTag: parsed['moodTag'] as String? ?? 'Soft Mint',
      );
    } catch (_) {
      return _localRecap(state);
    }
  }

  Future<ComicGenerationResult> generateComic(
    AppState state, {
    PhotoMoment? entry,
  }) async {
    final settings = state.settings;
    final target = entry ?? state.photoMoments.firstOrNull;
    if (target == null ||
        target.paths.isEmpty ||
        settings.aiApiKey.trim().isEmpty) {
      return const ComicGenerationResult(summary: '');
    }

    final dio = Dio(
      BaseOptions(
        baseUrl: settings.aiBaseUrl,
        headers: {'Authorization': 'Bearer ${settings.aiApiKey}'},
      ),
    );

    final content = <Map<String, dynamic>>[
      {
        'type': 'input_text',
        'text':
            'You are a gentle comic art director. Read up to five daily photos and synthesize them into one single comic-style illustration. '
            'Do not create panel-by-panel layouts, grids, collages, or storyboard scripts. '
            'Return JSON with two fields: '
            '"summary" = one short warm description for the generated memory image, '
            '"prompt" = a production-ready image prompt for an illustration model. '
            'The prompt must describe one cohesive scene that naturally blends the moments from the uploaded photos, '
            'keeps real objects and people consistent, preserves the emotional tone of the day, and follows this visual direction: ${_comicStyleDirection(settings.comicStyle)}. '
            'The final illustration should feel warm, hand-crafted, and softly playful, similar to an Animal Crossing-like memory card.',
      },
      for (final path in target.paths.take(5))
        {
          'type': 'input_image',
          'image_url':
              'data:image/jpeg;base64,${base64Encode(await XFile(path).readAsBytes())}',
        },
    ];

    try {
      final analysisResponse = await dio.post<Map<String, dynamic>>(
        '/responses',
        data: {
          'model': settings.aiTextModel,
          'input': [
            {'role': 'user', 'content': content},
          ],
          'text': {
            'format': {
              'type': 'json_schema',
              'name': 'comic_memory_plan',
              'schema': {
                'type': 'object',
                'properties': {
                  'summary': {'type': 'string'},
                  'prompt': {'type': 'string'},
                },
                'required': ['summary', 'prompt'],
                'additionalProperties': false,
              },
            },
          },
        },
      );

      final plan = _extractJson(analysisResponse.data);
      final summary = (plan['summary'] as String? ?? '').trim();
      final prompt = (plan['prompt'] as String? ?? '').trim();
      if (prompt.isEmpty) {
        return const ComicGenerationResult(summary: '');
      }

      final imageResponse = await dio.post<Map<String, dynamic>>(
        '/images/generations',
        data: {
          'model': settings.aiImageModel,
          'prompt': prompt,
          'size': '1024x1024',
        },
      );

      final imagePath = await _persistGeneratedComicImage(
        imageResponse.data,
        dio,
      );
      return ComicGenerationResult(summary: summary, imagePath: imagePath);
    } catch (_) {
      return const ComicGenerationResult(summary: '');
    }
  }

  DailyRecap _localRecap(AppState state) {
    final completed = state.habits
        .where((habit) => habit.isCompletedToday)
        .length;
    final runDistance = state.runSession.distanceKm.toStringAsFixed(1);
    if (state.habits.isEmpty &&
        state.checkIns.isEmpty &&
        state.sleepEntries.isEmpty &&
        state.notes.isEmpty &&
        state.photoMoments.isEmpty &&
        state.runSession.distanceKm <= 0) {
      return const DailyRecap(
        title: '今天还没有新的回忆',
        body: '先记录一个习惯、一个地点或一段睡眠，AI 小屋就能把今天整理成新的温柔小结。',
        xpReward: 0,
        moodTag: '等待启程',
      );
    }
    return DailyRecap(
      title: '今天的岛屿经验值 +${28 + completed * 6}',
      body:
          '你完成了 $completed 个习惯任务，沿着地图轻轻跑了 $runDistance 公里，也把一些会发光的小事记了下来。今天不是轰轰烈烈的一天，但它被你温柔地保存住了。',
      xpReward: 28 + completed * 6,
      moodTag: '海风薄荷',
    );
  }

  String _buildSummaryPrompt(AppState state) {
    final habits = state.habits
        .map(
          (item) =>
              '${item.title}:${item.isCompletedToday ? "done" : "pending"}',
        )
        .join(', ');
    final checkIns = state.checkIns.map((item) => item.title).join(', ');
    final notes = state.notes.take(2).map((item) => item.body).join(' / ');
    return 'Habits: $habits\nCheck-ins: $checkIns\nRun distance: ${state.runSession.distanceKm}\nNotes: $notes';
  }

  Map<String, dynamic> _extractJson(Map<String, dynamic>? payload) {
    final output = payload?['output'] as List<dynamic>?;
    if (output == null) {
      return const {};
    }
    for (final item in output) {
      final content =
          (item as Map<String, dynamic>)['content'] as List<dynamic>?;
      if (content == null) {
        continue;
      }
      for (final part in content) {
        final text = (part as Map<String, dynamic>)['text'] as String?;
        if (text == null) {
          continue;
        }
        try {
          return jsonDecode(text) as Map<String, dynamic>;
        } catch (_) {
          continue;
        }
      }
    }
    return const {};
  }

  String _comicStyleDirection(ComicStyle style) {
    return switch (style) {
      ComicStyle.manga =>
        'soft manga linework, expressive faces, clean composition, gentle motion',
      ComicStyle.comic =>
        'storybook comic illustration, richer contrast, confident shapes, playful energy',
      ComicStyle.watercolor =>
        'watercolor illustration, paper texture, soft edges, dreamy natural lighting',
      ComicStyle.island =>
        'Animal Crossing-inspired island illustration, cozy rounded forms, warm materials, friendly game-like charm',
    };
  }

  Future<String?> _persistGeneratedComicImage(
    Map<String, dynamic>? payload,
    Dio dio,
  ) async {
    final data = payload?['data'];
    if (data is! List || data.isEmpty) {
      return null;
    }
    final first = data.first;
    if (first is! Map<String, dynamic>) {
      return null;
    }

    List<int>? bytes;
    final base64Image =
        first['b64_json'] as String? ?? first['base64'] as String?;
    if (base64Image != null && base64Image.isNotEmpty) {
      bytes = base64Decode(base64Image);
    } else {
      final url = first['url'] as String?;
      if (url != null && url.isNotEmpty) {
        final response = await dio.get<List<int>>(
          url,
          options: Options(responseType: ResponseType.bytes),
        );
        bytes = response.data;
      }
    }

    if (bytes == null || bytes.isEmpty) {
      return null;
    }

    final directory = await getTemporaryDirectory();
    final file = File(
      p.join(
        directory.path,
        'lifemap_comic_${DateTime.now().millisecondsSinceEpoch}.png',
      ),
    );
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}

final permissionServiceProvider = Provider((ref) => const PermissionService());
final notificationServiceProvider = Provider((ref) => NotificationService());
final locationServiceProvider = Provider((ref) => LocationService());
final mediaServiceProvider = Provider((ref) => MediaService());
final aiServiceProvider = Provider((ref) => const AiService());
