part of 'root_shell_page.dart';

String _supportedLocaleLabel(SupportedLocale locale) => switch (locale) {
  SupportedLocale.zhHans => '简体中文',
  SupportedLocale.zhHant => '繁體中文',
  SupportedLocale.en => 'English',
};

String _permissionStatusLabel(String status, AppLocalizations l10n) =>
    switch (status) {
      'granted' => l10n.t('permissionGranted'),
      'limited' => l10n.t('permissionLimited'),
      'permanentlyDenied' => l10n.t('permissionPermanentlyDenied'),
      'restricted' => l10n.t('permissionRestricted'),
      'provisional' => l10n.t('permissionProvisional'),
      'denied' => l10n.t('permissionDenied'),
      _ => l10n.t('permissionUnknown'),
    };

String _formatDuration(Duration duration, AppLocalizations l10n) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
}

String _formatTimeOfDay(TimeOfDay value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

int _habitReminderId(String seed) => seed.hashCode & 0x7fffffff;

List<int> _habitReminderIds(String seed) {
  final base = _habitReminderId(seed);
  return List<int>.generate(12, (index) => base + index);
}

String _habitGoalLabel(int count, AppLocalizations l10n) =>
    '${l10n.t('habitGoalDailyPrefix')} $count ${l10n.t('habitGoalDailySuffix')}';

List<String> _sortedReminderTimes(Iterable<String> times) {
  final unique = times
      .where((item) => RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').hasMatch(item))
      .toSet()
      .toList();
  unique.sort();
  return unique;
}

String _habitReminderPreviewLabel(List<String> times, AppLocalizations l10n) {
  final sorted = _sortedReminderTimes(times);
  if (sorted.isEmpty) {
    return l10n.t('habitReminderPreviewOff');
  }
  final labels = sorted.join(' · ');
  return '${l10n.t('habitReminderPreviewPrefix')} $labels';
}

DateTime _nextTimeForClock(String input) {
  final parts = input.split(':');
  final hour = int.parse(parts[0]);
  final minute = int.parse(parts[1]);
  final now = DateTime.now();
  var next = DateTime(now.year, now.month, now.day, hour, minute);
  if (!next.isAfter(now)) {
    next = next.add(const Duration(days: 1));
  }
  return next;
}

class _HabitPreset {
  const _HabitPreset({
    required this.title,
    required this.emoji,
    required this.dailyTargetCount,
    required this.reminderTimes,
  });

  final String title;
  final String emoji;
  final int dailyTargetCount;
  final List<String> reminderTimes;
}

const List<_HabitPreset> _habitPresets = [
  _HabitPreset(
    title: '按时睡觉',
    emoji: '😴',
    dailyTargetCount: 1,
    reminderTimes: [],
  ),
  _HabitPreset(
    title: '喝水',
    emoji: '💧',
    dailyTargetCount: 8,
    reminderTimes: ['09:00', '11:00', '13:00', '15:00', '17:00'],
  ),
  _HabitPreset(
    title: '起身活动',
    emoji: '🚶',
    dailyTargetCount: 6,
    reminderTimes: ['10:00', '12:00', '15:00', '17:00'],
  ),
  _HabitPreset(
    title: '拉伸',
    emoji: '🧘',
    dailyTargetCount: 2,
    reminderTimes: ['09:30', '20:30'],
  ),
  _HabitPreset(
    title: '冥想呼吸',
    emoji: '🌿',
    dailyTargetCount: 1,
    reminderTimes: ['21:00'],
  ),
  _HabitPreset(
    title: '吃水果蔬菜',
    emoji: '🍎',
    dailyTargetCount: 3,
    reminderTimes: ['08:30', '12:30', '18:30'],
  ),
  _HabitPreset(
    title: '阅读 30 分钟',
    emoji: '📚',
    dailyTargetCount: 1,
    reminderTimes: ['21:30'],
  ),
  _HabitPreset(
    title: '记录日记',
    emoji: '✍️',
    dailyTargetCount: 1,
    reminderTimes: ['22:00'],
  ),
];

({ColorFilter colorFilter, Gradient foreground}) _mapOverlayForTheme(
  MapThemeOption theme,
) => switch (theme) {
  MapThemeOption.standard => (
    colorFilter: const ColorFilter.mode(Colors.transparent, BlendMode.srcOver),
    foreground: const LinearGradient(
      colors: [Color(0x00000000), Color(0x12000000)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ),
  ),
  MapThemeOption.mint => (
    colorFilter: ColorFilter.mode(const Color(0x553BC9A4), BlendMode.softLight),
    foreground: LinearGradient(
      colors: [const Color(0x26E4FFF2), const Color(0x22FFF8D9)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  ),
  MapThemeOption.dusk => (
    colorFilter: ColorFilter.mode(const Color(0x886B5AA8), BlendMode.multiply),
    foreground: LinearGradient(
      colors: [const Color(0x1F5A417F), const Color(0x335B3A6F)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  ),
  MapThemeOption.pastel => (
    colorFilter: ColorFilter.mode(const Color(0x55FFD5E8), BlendMode.softLight),
    foreground: LinearGradient(
      colors: [const Color(0x20FFF2C4), const Color(0x22FFD7EE)],
      begin: Alignment.topCenter,
      end: Alignment.bottomRight,
    ),
  ),
};

String _homeModuleLabel(HomeModule module, AppLocalizations l10n) =>
    switch (module) {
      HomeModule.dashboard => l10n.t('dashboard'),
      HomeModule.habits => l10n.t('habits'),
      HomeModule.checkins => l10n.t('checkins'),
      HomeModule.running => l10n.t('running'),
      HomeModule.sleep => l10n.t('sleep'),
      HomeModule.notes => l10n.t('notes'),
      HomeModule.photos => l10n.t('photos'),
      HomeModule.recap => l10n.t('recap'),
      HomeModule.settings => l10n.t('settings'),
    };

String _themeLabel(AppThemeMode mode, AppLocalizations l10n) => switch (mode) {
  AppThemeMode.day => l10n.t('themeDay'),
  AppThemeMode.night => l10n.t('themeNight'),
};

String _mapThemeLabel(MapThemeOption option, AppLocalizations l10n) =>
    switch (option) {
      MapThemeOption.standard => l10n.t('mapStandard'),
      MapThemeOption.mint => l10n.t('mapMint'),
      MapThemeOption.dusk => l10n.t('mapDusk'),
      MapThemeOption.pastel => l10n.t('mapPastel'),
    };

String _comicStyleLabel(ComicStyle style, AppLocalizations l10n) =>
    switch (style) {
      ComicStyle.manga => l10n.t('comicManga'),
      ComicStyle.comic => l10n.t('comicAmerican'),
      ComicStyle.watercolor => l10n.t('comicWatercolor'),
      ComicStyle.island => l10n.t('comicIsland'),
    };

String _permissionLabel(PermissionPurpose purpose, AppLocalizations l10n) =>
    switch (purpose) {
      PermissionPurpose.location => l10n.t('permissionLocation'),
      PermissionPurpose.photos => l10n.t('permissionPhotos'),
      PermissionPurpose.notifications => l10n.t('permissionNotifications'),
      PermissionPurpose.alarm => l10n.t('permissionAlarm'),
    };

List<String> _existingPhotoPaths(List<String> paths) => paths
    .where((path) => path.trim().isNotEmpty && File(path).existsSync())
    .toList();

String _displayNickname(AuthSession session, AppLocalizations l10n) {
  final nickname = session.nickname.trim();
  if (nickname.isNotEmpty) {
    return nickname;
  }
  return session.isGuest
      ? l10n.t('guestNameFallback')
      : l10n.t('wechatNameFallback');
}

String _timeText(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

String _calendarDateText(DateTime time) =>
    '${time.year}.${time.month.toString().padLeft(2, '0')}.${time.day.toString().padLeft(2, '0')}';

class _RemovablePathCard extends StatelessWidget {
  const _RemovablePathCard({required this.path, required this.onRemove});

  final String path;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return AnimalCard(
      child: Row(
        children: [
          Expanded(
            child: Text(
              path.split('/').last,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 10),
          AnimalButton(
            type: AnimalButtonType.defaultType,
            size: AnimalButtonSize.small,
            onPressed: onRemove,
            child: Text(AppLocalizations.of(context).t('remove')),
          ),
        ],
      ),
    );
  }
}
