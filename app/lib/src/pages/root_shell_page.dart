import 'dart:io';
import 'dart:async';
import 'package:animal_island_ui_flutter/animal_island_ui_flutter.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart' hide ServiceStatus;

import '../core/app_localizations.dart';
import '../core/app_state.dart';
import '../core/geo_utils.dart';
import '../core/services.dart';
import 'note_editor_page.dart';

part 'root_shell_content.dart';
part 'root_shell_dashboard_page.dart';
part 'root_shell_habits_page.dart';
part 'root_shell_checkins_page.dart';
part 'root_shell_running_page.dart';
part 'root_shell_sleep_page.dart';
part 'root_shell_support.dart';

class RootShellPage extends ConsumerStatefulWidget {
  const RootShellPage({this.initialModule, this.secondaryModule, super.key});

  final HomeModule? initialModule;
  final HomeModule? secondaryModule;

  @override
  ConsumerState<RootShellPage> createState() => _RootShellPageState();
}

class _RootShellPageState extends ConsumerState<RootShellPage>
    with WidgetsBindingObserver {
  StreamSubscription<Position>? _trackSubscription;
  StreamSubscription<ServiceStatus>? _locationServiceSubscription;
  Timer? _runTimer;

  HomeModule _resolveActivePrimary(HomeModule selectedHome) {
    final explicit = widget.initialModule ?? selectedHome;
    if (explicit.isPrimaryTab) {
      return explicit;
    }
    return normalizePrimaryTab(selectedHome);
  }

  bool get _isSecondaryPage => widget.secondaryModule != null;

  void _syncSelectedHome() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final selectedHome = ref.read(appStateProvider).selectedHome;
      ref
          .read(appStateProvider.notifier)
          .setSelectedHome(_resolveActivePrimary(selectedHome));
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncSelectedHome();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(notificationServiceProvider).initialize();
      await _refreshPermissions();
      await _refreshLocation();
      _locationServiceSubscription = ref
          .read(locationServiceProvider)
          .serviceStatusStream()
          .listen((status) async {
            final enabled = status == ServiceStatus.enabled;
            ref
                .read(appStateProvider.notifier)
                .updateLocationServiceEnabled(enabled);
            if (enabled) {
              await _refreshLocation();
            }
          });
    });
  }

  @override
  void didUpdateWidget(covariant RootShellPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialModule != widget.initialModule && !_isSecondaryPage) {
      _syncSelectedHome();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshPermissions());
      unawaited(_refreshLocation());
    }
  }

  @override
  void dispose() {
    _trackSubscription?.cancel();
    _locationServiceSubscription?.cancel();
    _runTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refreshPermissions() async {
    final snapshot = await ref.read(permissionServiceProvider).snapshotAll();
    final notifier = ref.read(appStateProvider.notifier);
    for (final entry in snapshot.entries) {
      notifier.updatePermissionStatus(entry.key.name, entry.value.name);
    }
  }

  Future<void> _refreshLocation() async {
    final locationService = ref.read(locationServiceProvider);
    ref
        .read(appStateProvider.notifier)
        .updateLocationServiceEnabled(await locationService.isServiceEnabled());
    final position = await locationService.currentPosition();
    if (position != null) {
      ref
          .read(appStateProvider.notifier)
          .setLocation(LatLng(position.latitude, position.longitude));
    }
  }

  Future<bool> _ensurePermission(PermissionPurpose purpose) async {
    final permissionService = ref.read(permissionServiceProvider);
    final status = await permissionService.status(purpose);
    ref
        .read(appStateProvider.notifier)
        .updatePermissionStatus(purpose.name, status.name);
    if (status == PermissionStatus.granted ||
        status == PermissionStatus.limited) {
      return true;
    }
    if (!mounted) {
      return false;
    }

    final l10n = AppLocalizations.of(context);
    await showAnimalDialog<void>(
      context: context,
      title: Text(l10n.t('permissionTitle')),
      footer: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimalButton(
            type: AnimalButtonType.defaultType,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.t('allowLater')),
          ),
          const SizedBox(width: 12),
          AnimalButton(
            type: AnimalButtonType.primary,
            onPressed: () async {
              Navigator.of(context).pop();
              final result = await permissionService.request(purpose);
              ref
                  .read(appStateProvider.notifier)
                  .updatePermissionStatus(purpose.name, result.name);
              if (result != PermissionStatus.granted &&
                  result != PermissionStatus.limited &&
                  mounted) {
                await permissionService.openAppSettingsPage();
              }
            },
            child: Text(l10n.t('permissionAction')),
          ),
        ],
      ),
      child: Text(l10n.t(permissionService.meta(purpose).descKey)),
    );

    final next = await permissionService.status(purpose);
    ref
        .read(appStateProvider.notifier)
        .updatePermissionStatus(purpose.name, next.name);
    await _refreshPermissions();
    if (purpose == PermissionPurpose.location &&
        (next == PermissionStatus.granted ||
            next == PermissionStatus.limited)) {
      await _refreshLocation();
    }
    return next == PermissionStatus.granted || next == PermissionStatus.limited;
  }

  Future<void> _toggleRun() async {
    final notifier = ref.read(appStateProvider.notifier);
    final state = ref.read(appStateProvider);
    if (!(await _ensurePermission(PermissionPurpose.location))) {
      return;
    }
    final locationService = ref.read(locationServiceProvider);

    if (state.runSession.isActive) {
      await _trackSubscription?.cancel();
      _runTimer?.cancel();
      notifier.updateRunSession(state.runSession.copyWith(isActive: false));
      return;
    }

    await ref
        .read(permissionServiceProvider)
        .requestBackgroundLocationIfPossible();
    notifier.updateRunSession(state.runSession.copyWith(isActive: true));
    _trackSubscription = locationService.track(backgroundHint: true).listen((
      position,
    ) {
      notifier.appendTrackPoint(LatLng(position.latitude, position.longitude));
    });
    _runTimer?.cancel();
    _runTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final current = ref.read(appStateProvider).runSession;
      if (!current.isActive) {
        return;
      }
      notifier.updateRunSession(current.copyWith(seconds: current.seconds + 1));
    });
  }

  Future<void> _generateRecap() async {
    final recap = await ref
        .read(aiServiceProvider)
        .generateRecap(ref.read(appStateProvider));
    ref.read(appStateProvider.notifier).setRecap(recap);
    if (!mounted) {
      return;
    }
    await showAnimalDialog<void>(
      context: context,
      title: Text(AppLocalizations.of(context).t('recap')),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(recap.title),
          const SizedBox(height: 12),
          Text(recap.body),
          const SizedBox(height: 12),
          AnimalBadge(label: '+${recap.xpReward} XP · ${recap.moodTag}'),
        ],
      ),
    );
  }

  Future<void> _generateComic([PhotoMoment? entry]) async {
    final l10n = AppLocalizations.of(context);
    final state = ref.read(appStateProvider);
    final target =
        entry ??
        state.photoMoments.firstWhereOrNull((item) => item.paths.isNotEmpty);
    if (target == null) {
      await _showPhotoMomentDialog(null);
      return;
    }

    final validPaths = _existingPhotoPaths(target.paths);
    if (validPaths.isEmpty) {
      await _showPhotoMomentDialog(target);
      return;
    }
    if (state.settings.aiApiKey.trim().isEmpty) {
      ref
          .read(appStateProvider.notifier)
          .updatePhotoMomentComic(
            id: target.id,
            comicSummary: l10n.t('comicNeedsAi'),
            comicImagePath: null,
          );
      return;
    }

    final normalizedTarget = target.copyWith(
      paths: validPaths.take(5).toList(),
    );
    ref
        .read(appStateProvider.notifier)
        .updatePhotoMomentComic(
          id: normalizedTarget.id,
          comicSummary: l10n.t('comicGenerating'),
          comicImagePath: null,
        );
    final result = await ref
        .read(aiServiceProvider)
        .generateComic(state, entry: normalizedTarget);
    final summary = result.imagePath != null
        ? (result.summary.trim().isEmpty
              ? l10n.t('comicReady')
              : result.summary.trim())
        : l10n.t('comicFailed');
    ref
        .read(appStateProvider.notifier)
        .updatePhotoMomentComic(
          id: normalizedTarget.id,
          comicSummary: summary,
          comicImagePath: result.imagePath,
        );
  }

  Future<void> _openNoteEditor(DiaryNote? note) async {
    if (!mounted) {
      return;
    }
    final uri = Uri(
      path: '/notes/editor',
      queryParameters: note == null ? null : {'id': note.id},
    );
    await context.push(uri.toString());
  }

  Future<void> _showCheckinDialog() async {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController();
    final noteController = TextEditingController();
    var photos = <String>[];
    StateSetter? updateBody;

    await showAnimalDialog<void>(
      context: context,
      title: Text(l10n.t('newCheckin')),
      footer: StatefulBuilder(
        builder: (context, setState) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimalButton(
                type: AnimalButtonType.defaultType,
                onPressed: () async {
                  if (!(await _ensurePermission(PermissionPurpose.photos))) {
                    return;
                  }
                  final picked = await ref
                      .read(mediaServiceProvider)
                      .pickMultiImagePaths();
                  setState(() => photos = picked);
                  updateBody?.call(() {});
                },
                child: Text(l10n.t('addPhotos')),
              ),
              const SizedBox(width: 12),
              AnimalButton(
                type: AnimalButtonType.primary,
                onPressed: () {
                  ref
                      .read(appStateProvider.notifier)
                      .addCheckIn(
                        title: titleController.text.isEmpty
                            ? l10n.t('placeFallback')
                            : titleController.text,
                        note: noteController.text,
                        mood: l10n.t('moodSoftMint'),
                        photos: photos,
                      );
                  Navigator.of(context).pop();
                },
                child: Text(l10n.t('save')),
              ),
            ],
          );
        },
      ),
      child: StatefulBuilder(
        builder: (context, setState) {
          updateBody = setState;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimalInput(
                controller: titleController,
                hintText: l10n.t('placeNameHint'),
              ),
              const SizedBox(height: 12),
              AnimalInput(
                controller: noteController,
                hintText: l10n.t('checkinNoteHint'),
              ),
              if (photos.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: photos
                      .map((item) => AnimalBadge(label: item.split('/').last))
                      .toList(),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _showPhotoMomentDialog(PhotoMoment? entry) async {
    final l10n = AppLocalizations.of(context);
    final captionController = TextEditingController(text: entry?.caption ?? '');
    var photos = [...?entry?.paths];
    StateSetter? updateFooter;
    StateSetter? updateBody;

    void refreshDialog() {
      updateFooter?.call(() {});
      updateBody?.call(() {});
    }

    await showAnimalDialog<void>(
      context: context,
      title: Text(entry == null ? l10n.t('addDaybook') : l10n.t('editDaybook')),
      footer: StatefulBuilder(
        builder: (context, setState) {
          updateFooter = setState;
          final canSave = photos.isNotEmpty && photos.length <= 5;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (entry != null) ...[
                AnimalButton(
                  type: AnimalButtonType.defaultType,
                  onPressed: () {
                    ref
                        .read(appStateProvider.notifier)
                        .removePhotoMoment(entry.id);
                    Navigator.of(context).pop();
                  },
                  child: Text(l10n.t('delete')),
                ),
                const SizedBox(width: 12),
              ],
              AnimalButton(
                type: AnimalButtonType.defaultType,
                onPressed: () async {
                  if (!(await _ensurePermission(PermissionPurpose.photos))) {
                    return;
                  }
                  final picked = await ref
                      .read(mediaServiceProvider)
                      .pickMultiImagePaths();
                  photos = picked.take(5).toList();
                  refreshDialog();
                },
                child: Text(l10n.t('addPhotos')),
              ),
              const SizedBox(width: 12),
              AnimalButton(
                type: AnimalButtonType.primary,
                enabled: canSave,
                onPressed: () {
                  if (!canSave) {
                    return;
                  }
                  final caption = captionController.text.trim().isEmpty
                      ? l10n.t('todayComic')
                      : captionController.text.trim();
                  final notifier = ref.read(appStateProvider.notifier);
                  late final PhotoMoment target;
                  if (entry == null) {
                    target = notifier.addPhotoMoment(
                      caption,
                      photos,
                      l10n.t('comicGenerating'),
                    );
                  } else {
                    notifier.updatePhotoMoment(
                      id: entry.id,
                      caption: caption,
                      paths: photos,
                    );
                    notifier.updatePhotoMomentComic(
                      id: entry.id,
                      comicSummary: l10n.t('comicGenerating'),
                      comicImagePath: null,
                    );
                    target = entry.copyWith(
                      caption: caption,
                      paths: photos,
                      comicSummary: l10n.t('comicGenerating'),
                      comicImagePath: null,
                    );
                  }
                  Navigator.of(context).pop();
                  unawaited(_generateComic(target));
                },
                child: Text(l10n.t('save')),
              ),
            ],
          );
        },
      ),
      child: StatefulBuilder(
        builder: (context, setState) {
          updateBody = setState;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimalInput(
                controller: captionController,
                hintText: l10n.t('photoCaptionHint'),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.t('photoNeedFourHint'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              if (photos.isEmpty)
                Text(l10n.t('photoNeedFour'))
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimalBadge(
                      label: '${photos.length}/5 ${l10n.t('photosCount')}',
                    ),
                    const SizedBox(height: 10),
                    for (final item in photos)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _RemovablePathCard(
                          path: item,
                          onRemove: () {
                            photos.remove(item);
                            refreshDialog();
                          },
                        ),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  Future<TimeOfDay?> _showAnimalTimePicker({
    required String title,
    required TimeOfDay initialTime,
  }) async {
    final now = DateTime.now();
    final l10n = AppLocalizations.of(context);
    final picked = await showAnimalDateTimePicker(
      context: context,
      mode: AnimalDateTimePickerMode.time,
      title: title,
      confirmText: l10n.t('save'),
      cancelText: l10n.t('cancel'),
      minuteStep: 5,
      initialValue: DateTime(
        now.year,
        now.month,
        now.day,
        initialTime.hour,
        initialTime.minute,
      ),
    );
    if (picked == null) {
      return null;
    }
    return TimeOfDay.fromDateTime(picked);
  }

  Future<void> _showSleepDialog() async {
    final l10n = AppLocalizations.of(context);
    final noteController = TextEditingController();
    var bedtime = const TimeOfDay(hour: 23, minute: 0);
    var waketime = const TimeOfDay(hour: 7, minute: 0);
    var quality = 85;
    await showAnimalDialog<void>(
      context: context,
      title: Text(l10n.t('sleepLogTitle')),
      footer: null,
      child: StatefulBuilder(
        builder: (context, setState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ActionRow(
              label: l10n.t('sleepAt'),
              value: _formatTimeOfDay(bedtime),
              onTap: () async {
                final picked = await _showAnimalTimePicker(
                  title: l10n.t('sleepAt'),
                  initialTime: bedtime,
                );
                if (picked != null) {
                  setState(() => bedtime = picked);
                }
              },
            ),
            const SizedBox(height: 10),
            _ActionRow(
              label: l10n.t('wakeAt'),
              value: _formatTimeOfDay(waketime),
              onTap: () async {
                final picked = await _showAnimalTimePicker(
                  title: l10n.t('wakeAt'),
                  initialTime: waketime,
                );
                if (picked != null) {
                  setState(() => waketime = picked);
                }
              },
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [60, 75, 85, 95]
                  .map(
                    (score) => AnimalButton(
                      type: quality == score
                          ? AnimalButtonType.primary
                          : AnimalButtonType.defaultType,
                      size: AnimalButtonSize.small,
                      onPressed: () => setState(() => quality = score),
                      child: Text('$score%'),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            AnimalInput(
              controller: noteController,
              hintText: l10n.t('sleepNoteHint'),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AnimalButton(
                  type: AnimalButtonType.defaultType,
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.t('cancel')),
                ),
                const SizedBox(width: 16),
                AnimalButton(
                  type: AnimalButtonType.primary,
                  onPressed: () async {
                    final now = DateTime.now();
                    var bed = DateTime(
                      now.year,
                      now.month,
                      now.day,
                      bedtime.hour,
                      bedtime.minute,
                    );
                    var wake = DateTime(
                      now.year,
                      now.month,
                      now.day,
                      waketime.hour,
                      waketime.minute,
                    );
                    if (!wake.isAfter(bed)) {
                      wake = wake.add(const Duration(days: 1));
                    }
                    ref
                        .read(appStateProvider.notifier)
                        .addSleepEntry(
                          SleepEntry(
                            id: now.millisecondsSinceEpoch.toString(),
                            bedtime: bed,
                            waketime: wake,
                            quality: quality,
                            note: noteController.text,
                          ),
                        );

                    final canNotify = await _ensurePermission(
                      PermissionPurpose.notifications,
                    );
                    final canAlarm = await _ensurePermission(
                      PermissionPurpose.alarm,
                    );
                    if (canNotify && canAlarm) {
                      final tomorrow = DateTime(
                        now.year,
                        now.month,
                        now.day + 1,
                        bedtime.hour,
                        bedtime.minute,
                      );
                      await ref
                          .read(notificationServiceProvider)
                          .scheduleBedtimeReminder(
                            id: tomorrow.millisecondsSinceEpoch ~/ 1000,
                            at: tomorrow,
                            title: l10n.t('sleepReminderTitle'),
                            body: l10n.t('sleepReminderBody'),
                          );
                    }
                    if (context.mounted) {
                      Navigator.of(context).pop();
                    }
                  },
                  child: Text(l10n.t('save')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAiSettingsDialog() async {
    final l10n = AppLocalizations.of(context);
    final settings = ref.read(appStateProvider).settings;
    final baseUrlController = TextEditingController(text: settings.aiBaseUrl);
    final apiKeyController = TextEditingController(text: settings.aiApiKey);
    final textModelController = TextEditingController(
      text: settings.aiTextModel,
    );
    final imageModelController = TextEditingController(
      text: settings.aiImageModel,
    );

    await showAnimalDialog<void>(
      context: context,
      title: Text(l10n.t('editAi')),
      footer: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimalButton(
            type: AnimalButtonType.defaultType,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.t('cancel')),
          ),
          const SizedBox(width: 12),
          AnimalButton(
            type: AnimalButtonType.primary,
            onPressed: () async {
              await ref
                  .read(appStateProvider.notifier)
                  .updateSettings(
                    settings.copyWith(
                      aiBaseUrl: baseUrlController.text.trim(),
                      aiApiKey: apiKeyController.text.trim(),
                      aiTextModel: textModelController.text.trim(),
                      aiImageModel: imageModelController.text.trim(),
                    ),
                  );
              if (mounted) {
                Navigator.of(context).pop();
              }
            },
            child: Text(l10n.t('save')),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimalInput(
            controller: baseUrlController,
            hintText: l10n.t('baseUrl'),
          ),
          const SizedBox(height: 12),
          AnimalInput(controller: apiKeyController, hintText: l10n.t('apiKey')),
          const SizedBox(height: 12),
          AnimalInput(
            controller: textModelController,
            hintText: l10n.t('textModel'),
          ),
          const SizedBox(height: 12),
          AnimalInput(
            controller: imageModelController,
            hintText: l10n.t('imageModel'),
          ),
          const SizedBox(height: 12),
          Text(l10n.t('aiDialogHint')),
        ],
      ),
    );
  }

  Future<void> _showHabitEditor(Habit? habit) async {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController(text: habit?.title ?? '');
    final emojiController = TextEditingController(text: habit?.emoji ?? '🌱');
    final reminderNoteController = TextEditingController(
      text: habit?.reminderNote ?? '',
    );
    final colors = <Color>[
      const Color(0xFF82D5BB),
      const Color(0xFFF7CD67),
      const Color(0xFF889DF0),
      const Color(0xFFF8A6B2),
      const Color(0xFFE59266),
    ];
    var selectedGoalCount = habit?.dailyTargetCount ?? 1;
    var color = habit?.color ?? colors.first;
    var reminderTimes = _sortedReminderTimes(
      habit?.reminderTimes ??
          (habit?.reminderTime.isNotEmpty == true
              ? [habit!.reminderTime]
              : const <String>[]),
    );
    String? nameError;
    StateSetter? updateBody;

    await showAnimalDialog<void>(
      context: context,
      title: Text(habit == null ? l10n.t('addHabit') : l10n.t('editHabit')),
      footer: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimalButton(
            type: AnimalButtonType.defaultType,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.t('cancel')),
          ),
          const SizedBox(width: 12),
          AnimalButton(
            type: AnimalButtonType.primary,
            onPressed: () async {
              final trimmedTitle = titleController.text.trim();
              if (trimmedTitle.isEmpty) {
                updateBody?.call(() {
                  nameError = l10n.t('habitTitleRequired');
                });
                return;
              }
              final savedHabit = ref
                  .read(appStateProvider.notifier)
                  .saveHabit(
                    id: habit?.id,
                    title: trimmedTitle,
                    emoji: emojiController.text.trim().isEmpty
                        ? '🌱'
                        : emojiController.text.trim(),
                    color: color,
                    goalLabel: _habitGoalLabel(selectedGoalCount, l10n),
                    dailyTargetCount: selectedGoalCount,
                    reminderTime: reminderTimes.isEmpty
                        ? ''
                        : reminderTimes.first,
                    reminderTimes: reminderTimes,
                    reminderNote: reminderNoteController.text.trim(),
                  );
              if (savedHabit == null) {
                return;
              }
              final reminderSeed = savedHabit.id;
              final reminderIds = _habitReminderIds(reminderSeed);
              for (final reminderId in reminderIds) {
                await ref
                    .read(notificationServiceProvider)
                    .cancelReminder(reminderId);
              }
              if (reminderTimes.isNotEmpty) {
                final canNotify = await _ensurePermission(
                  PermissionPurpose.notifications,
                );
                final canAlarm = await _ensurePermission(
                  PermissionPurpose.alarm,
                );
                if (canNotify && canAlarm) {
                  final scheduledTimes = _sortedReminderTimes(reminderTimes);
                  for (var i = 0; i < scheduledTimes.length; i++) {
                    await ref
                        .read(notificationServiceProvider)
                        .scheduleDailyReminder(
                          id: reminderIds[i],
                          at: _nextTimeForClock(scheduledTimes[i]),
                          title: trimmedTitle,
                          body: reminderNoteController.text.trim().isEmpty
                              ? l10n.t('habitReminderBody')
                              : reminderNoteController.text.trim(),
                        );
                  }
                }
              }
              if (mounted) {
                Navigator.of(context).pop();
              }
            },
            child: Text(l10n.t('save')),
          ),
        ],
      ),
      child: StatefulBuilder(
        builder: (context, setState) {
          updateBody = setState;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.t('habitPresetTitle'),
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 420;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _habitPresets.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: compact ? 6 : 8,
                      crossAxisSpacing: compact ? 6 : 8,
                      mainAxisExtent: 36,
                    ),
                    itemBuilder: (context, index) {
                      final preset = _habitPresets[index];
                      return _HabitPresetTile(
                        preset: preset,
                        compact: compact,
                        selected: titleController.text.trim() == preset.title,
                        onTap: () {
                          setState(() {
                            titleController.text = preset.title;
                            emojiController.text = preset.emoji;
                            selectedGoalCount = preset.dailyTargetCount;
                            reminderTimes = [...preset.reminderTimes];
                            nameError = null;
                          });
                        },
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 12),
              Text(
                l10n.t('habitCustomTitle'),
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AnimalInput(
                      controller: titleController,
                      hintText: l10n.t('habitTitleHint'),
                      onChanged: (_) {
                        if (nameError != null &&
                            titleController.text.trim().isNotEmpty) {
                          setState(() => nameError = null);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 76,
                    child: AnimalInput(
                      controller: emojiController,
                      hintText: l10n.t('habitEmojiHint'),
                    ),
                  ),
                ],
              ),
              if (nameError != null) ...[
                const SizedBox(height: 6),
                Text(
                  nameError!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFFB4543A),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                l10n.t('habitGoalHint'),
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              _HabitCountStepper(
                value: selectedGoalCount,
                onDecrement: selectedGoalCount > 1
                    ? () => setState(() => selectedGoalCount -= 1)
                    : null,
                onIncrement: selectedGoalCount < 12
                    ? () => setState(() => selectedGoalCount += 1)
                    : null,
              ),
              const SizedBox(height: 8),
              Text(
                _habitGoalLabel(selectedGoalCount, l10n),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: const Color(0xFF7F745E)),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.t('habitReminderTime'),
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final time in reminderTimes)
                    AnimalButton(
                      type: AnimalButtonType.primary,
                      size: AnimalButtonSize.small,
                      onPressed: () {
                        setState(() {
                          reminderTimes = reminderTimes
                              .where((item) => item != time)
                              .toList();
                        });
                      },
                      child: Text('$time ×'),
                    ),
                  AnimalButton(
                    type: AnimalButtonType.defaultType,
                    size: AnimalButtonSize.small,
                    onPressed: reminderTimes.length >= 6
                        ? null
                        : () async {
                            final picked = await _showAnimalTimePicker(
                              title: l10n.t('habitAddReminderTime'),
                              initialTime: const TimeOfDay(
                                hour: 21,
                                minute: 0,
                              ),
                            );
                            if (picked == null) {
                              return;
                            }
                            final label = _formatTimeOfDay(picked);
                            setState(() {
                              reminderTimes = _sortedReminderTimes([
                                ...reminderTimes,
                                label,
                              ]);
                            });
                          },
                    child: Text(l10n.t('habitAddReminderTime')),
                  ),
                  if (reminderTimes.isNotEmpty)
                    AnimalButton(
                      type: AnimalButtonType.defaultType,
                      size: AnimalButtonSize.small,
                      onPressed: () => setState(() => reminderTimes = []),
                      child: Text(l10n.t('clearTime')),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: AnimalCard(
                  type: AnimalCardType.dashed,
                  child: Text(
                    _habitReminderPreviewLabel(reminderTimes, l10n),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              AnimalInput(
                controller: reminderNoteController,
                hintText: l10n.t('habitReminderHint'),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.t('habitReminderNote'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.t('habitColorTitle'),
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: colors
                    .map(
                      (item) => GestureDetector(
                        onTap: () => setState(() => color = item),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 120),
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: item,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: color == item
                                      ? Colors.white
                                      : Colors.transparent,
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: color == item
                                        ? item.withValues(alpha: 0.42)
                                        : item.withValues(alpha: 0.28),
                                    blurRadius: 0,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                            ),
                            if (color == item)
                              const Positioned(
                                right: -2,
                                top: -2,
                                child: _SelectionDot(),
                              ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDeleteHabit(Habit habit) async {
    final l10n = AppLocalizations.of(context);
    await showAnimalDialog<void>(
      context: context,
      title: Text(l10n.t('deleteHabit')),
      footer: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimalButton(
            type: AnimalButtonType.defaultType,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.t('cancel')),
          ),
          const SizedBox(width: 12),
          AnimalButton(
            type: AnimalButtonType.primary,
            onPressed: () async {
              ref.read(appStateProvider.notifier).removeHabit(habit.id);
              for (final reminderId in _habitReminderIds(habit.id)) {
                await ref
                    .read(notificationServiceProvider)
                    .cancelReminder(reminderId);
              }
              if (mounted) {
                Navigator.of(context).pop();
              }
            },
            child: Text(l10n.t('delete')),
          ),
        ],
      ),
      child: Text(l10n.t('habitDeleteConfirm')),
    );
  }

  Future<void> _showIdentityDialog() async {
    final l10n = AppLocalizations.of(context);
    final state = ref.read(appStateProvider);
    final nicknameController = TextEditingController(
      text: state.session.nickname,
    );
    await showAnimalDialog<void>(
      context: context,
      title: Text(l10n.t('switchIdentity')),
      footer: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimalButton(
            type: AnimalButtonType.defaultType,
            onPressed: () {
              ref.read(appStateProvider.notifier).setGuestMode();
              Navigator.of(context).pop();
            },
            child: Text(l10n.t('guest')),
          ),
          const SizedBox(width: 12),
          AnimalButton(
            type: AnimalButtonType.primary,
            onPressed: () {
              ref
                  .read(appStateProvider.notifier)
                  .setWeChatPreview(nickname: nicknameController.text.trim());
              Navigator.of(context).pop();
            },
            child: Text(l10n.t('wechat')),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.t('authDialogHint')),
          const SizedBox(height: 12),
          AnimalInput(
            controller: nicknameController,
            hintText: l10n.t('nicknameHint'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleVip() async {
    final notifier = ref.read(appStateProvider.notifier);
    final enabled = ref.read(appStateProvider).settings.vipEnabled;
    await notifier.setVipEnabled(!enabled);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(
      appStateProvider.select((state) => state.settings),
    );
    final selectedHome = ref.watch(
      appStateProvider.select((state) => state.selectedHome),
    );
    final activePrimary = _resolveActivePrimary(selectedHome);
    final secondaryModule = widget.secondaryModule;

    return AnimalCursor(
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                context.animalIslandTheme.heroGradientStart,
                context.animalIslandTheme.heroGradientEnd,
                context.animalIslandTheme.pageBackgroundAlt,
              ],
            ),
            image: DecorationImage(
              image: AnimalIslandAssets.raster(
                AnimalIslandAssets.demoHomeBackground,
              ),
              fit: BoxFit.cover,
              repeat: ImageRepeat.repeat,
              opacity: settings.themeMode == AppThemeMode.day ? 0.22 : 0.1,
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _TopBar(
                  activePrimary: activePrimary,
                  secondaryModule: secondaryModule,
                  onBack:
                      secondaryModule == null &&
                          activePrimary == HomeModule.dashboard
                      ? null
                      : secondaryModule != null
                      ? () => context.pop()
                      : () {
                          ref
                              .read(appStateProvider.notifier)
                              .setSelectedHome(HomeModule.dashboard);
                          context.go('/home');
                        },
                ),
                Expanded(
                  child: _buildMainStage(
                    context,
                    activePrimary,
                    secondaryModule,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMainStage(
    BuildContext context,
    HomeModule activePrimary,
    HomeModule? secondaryModule,
  ) {
    if (secondaryModule != null) {
      return switch (secondaryModule) {
        HomeModule.habits => _HabitsPage(
          onManageHabit: _showHabitEditor,
          onDeleteHabit: _confirmDeleteHabit,
        ),
        HomeModule.checkins => _CheckinsPage(onCheckin: _showCheckinDialog),
        HomeModule.running => _RunningPage(
          isCurrent: true,
          onToggleRun: _toggleRun,
        ),
        HomeModule.sleep => _SleepPage(onSleep: _showSleepDialog),
        _ => _SecondaryContent(
          activeModule: secondaryModule,
          onEnsurePermission: _ensurePermission,
          onGenerateRecap: _generateRecap,
          onGenerateComic: _generateComic,
          onCheckin: _showCheckinDialog,
          onNote: _openNoteEditor,
          onSleep: _showSleepDialog,
          onAddPhotoMoment: _showPhotoMomentDialog,
          onEditAiSettings: _showAiSettingsDialog,
          onIdentity: _showIdentityDialog,
          onToggleVip: _toggleVip,
          onManageHabit: _showHabitEditor,
          onDeleteHabit: _confirmDeleteHabit,
          onDeletePhotoMoment: (id) =>
              ref.read(appStateProvider.notifier).removePhotoMoment(id),
        ),
      };
    }

    return IndexedStack(
      index: 0,
      children: [_DashboardPage(onGenerateRecap: _generateRecap)],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.activePrimary,
    required this.secondaryModule,
    required this.onBack,
  });

  final HomeModule activePrimary;
  final HomeModule? secondaryModule;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          if (onBack != null) ...[
            AnimalButton(
              type: AnimalButtonType.defaultType,
              size: AnimalButtonSize.small,
              onPressed: onBack,
              child: const SizedBox(
                width: 16,
                child: Text(
                  '←',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          SvgPicture.asset(
            AnimalIslandAssets.nookPhoneNook1,
            package: AnimalIslandAssets.package,
            width: 28,
            height: 28,
          ),
          const SizedBox(width: 10),
          Text(
            secondaryModule != null
                ? _homeModuleLabel(
                    secondaryModule!,
                    AppLocalizations.of(context),
                  )
                : activePrimary == HomeModule.dashboard
                ? AppLocalizations.of(context).t('appName')
                : _homeModuleLabel(activePrimary, AppLocalizations.of(context)),
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ],
      ),
    );
  }
}

class _BottomSheetOptionTile extends StatelessWidget {
  const _BottomSheetOptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.animalIslandTheme;
    final selectedForeground = theme.mode == AnimalIslandThemeMode.day
        ? const Color(0xFFFFFAED)
        : const Color(0xFF0C1B22);
    final selectedGradient = theme.mode == AnimalIslandThemeMode.day
        ? const [Color(0xFF8ECF67), Color(0xFF72C9A6)]
        : [theme.primaryHover, theme.primary];
    final unselectedBackground = theme.mode == AnimalIslandThemeMode.day
        ? const Color(0xFFF8F4E7)
        : theme.surfaceMuted;
    final unselectedBorder = theme.mode == AnimalIslandThemeMode.day
        ? const Color(0xFFD8CDB8)
        : theme.borderLight;
    final shadowColor = theme.mode == AnimalIslandThemeMode.day
        ? (selected ? const Color(0x665E7C46) : const Color(0x22556345))
        : theme.buttonShadow.withValues(alpha: selected ? 0.52 : 0.34);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  colors: selectedGradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: selected ? null : unselectedBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? theme.mode == AnimalIslandThemeMode.day
                      ? const Color(0xFFFDF8EA)
                      : theme.primarySoft
                : unselectedBorder,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              blurRadius: 0,
              offset: Offset(0, selected ? 4 : 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: selected ? selectedForeground : theme.textBody,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
            if (selected)
              Text(
                '✓',
                style: TextStyle(
                  color: selectedForeground,
                  fontWeight: FontWeight.w800,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimalCard(
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.titleSmall),
            ),
            const SizedBox(width: 12),
            Text(value),
            const SizedBox(width: 8),
            const Text('›'),
          ],
        ),
      ),
    );
  }
}

class _SectionEmptyState extends StatelessWidget {
  const _SectionEmptyState({
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onTap,
  });

  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF5E533F);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          body,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color),
        ),
        const SizedBox(height: 12),
        AnimalButton(
          type: AnimalButtonType.defaultType,
          onPressed: onTap,
          child: Text(actionLabel),
        ),
      ],
    );
  }
}

class _IslandMapMarker extends StatelessWidget {
  const _IslandMapMarker({
    required this.size,
    required this.emoji,
    required this.fill,
    required this.border,
    required this.shadow,
  });

  final double size;
  final String emoji;
  final Color fill;
  final Color border;
  final Color shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            fill.withValues(alpha: 0.94),
            Color.lerp(fill, Colors.white, 0.16) ?? fill,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size / 2.2),
        border: Border.all(color: border, width: 2.4),
        boxShadow: [
          BoxShadow(color: shadow, blurRadius: 12, offset: const Offset(0, 6)),
        ],
      ),
      alignment: Alignment.center,
      child: Text(emoji, style: TextStyle(fontSize: size * 0.42)),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child, this.action});

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return AnimalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked = constraints.maxWidth < 520;
              if (stacked) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    if (action != null) ...[
                      const SizedBox(height: 10),
                      action!,
                    ],
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  ...(action == null ? const <Widget>[] : <Widget>[action!]),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _HabitPresetTile extends StatelessWidget {
  const _HabitPresetTile({
    required this.preset,
    required this.compact,
    required this.selected,
    required this.onTap,
  });

  final _HabitPreset preset;
  final bool compact;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: selected
                ? const [Color(0xFF9DDA7E), Color(0xFF72C9A6)]
                : const [Color(0xFFFFF8EA), Color(0xFFF4E8D2)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(compact ? 14 : 16),
          border: Border.all(
            color: selected ? const Color(0xFFFFF9ED) : const Color(0xFFE1D5BE),
            width: compact ? 2 : 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? const Color(0x3356945D)
                  : const Color.fromRGBO(86, 78, 62, 0.16),
              blurRadius: 0,
              offset: Offset(0, selected ? 1.5 : 3),
            ),
          ],
        ),
        padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 6, vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(preset.emoji, style: TextStyle(fontSize: compact ? 11 : 12)),
            SizedBox(width: compact ? 3 : 4),
            Text(
              preset.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: compact ? 7.8 : 8.4,
                height: 1,
                color: selected ? Colors.white : const Color(0xFF5E523A),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectionDot extends StatelessWidget {
  const _SelectionDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: const Color(0xFF8ECF67),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22556345),
            blurRadius: 0,
            offset: Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: const Text(
        '✓',
        style: TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}

class _HabitCountStepper extends StatelessWidget {
  const _HabitCountStepper({
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int value;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFF8F4E7),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFD8CDB8), width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22556345),
            blurRadius: 0,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            AnimalButton(
              type: AnimalButtonType.defaultType,
              size: AnimalButtonSize.small,
              enabled: onDecrement != null,
              onPressed: onDecrement,
              child: const Text('−'),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    '$value',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text(
                    AppLocalizations.of(context).t('habitCountUnit'),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: const Color(0xFF7F745E),
                    ),
                  ),
                ],
              ),
            ),
            AnimalButton(
              type: AnimalButtonType.primary,
              size: AnimalButtonSize.small,
              enabled: onIncrement != null,
              onPressed: onIncrement,
              child: const Text('+'),
            ),
          ],
        ),
      ),
    );
  }
}
