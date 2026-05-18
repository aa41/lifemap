part of 'root_shell_page.dart';

class _SecondaryContent extends ConsumerWidget {
  const _SecondaryContent({
    required this.activeModule,
    required this.onEnsurePermission,
    required this.onGenerateRecap,
    required this.onGenerateComic,
    required this.onCheckin,
    required this.onNote,
    required this.onSleep,
    required this.onAddPhotoMoment,
    required this.onEditAiSettings,
    required this.onIdentity,
    required this.onToggleVip,
    required this.onManageHabit,
    required this.onDeleteHabit,
    required this.onDeletePhotoMoment,
  });

  final HomeModule activeModule;
  final Future<bool> Function(PermissionPurpose purpose) onEnsurePermission;
  final Future<void> Function() onGenerateRecap;
  final Future<void> Function([PhotoMoment? entry]) onGenerateComic;
  final Future<void> Function() onCheckin;
  final Future<void> Function(DiaryNote? note) onNote;
  final Future<void> Function() onSleep;
  final Future<void> Function(PhotoMoment? entry) onAddPhotoMoment;
  final Future<void> Function() onEditAiSettings;
  final Future<void> Function() onIdentity;
  final Future<void> Function() onToggleVip;
  final Future<void> Function(Habit? habit) onManageHabit;
  final Future<void> Function(Habit habit) onDeleteHabit;
  final void Function(String id) onDeletePhotoMoment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(26, 22, 28, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (activeModule == HomeModule.notes) ...[
            _NotesCard(entries: state.notes, onNote: onNote),
          ] else if (activeModule == HomeModule.photos) ...[
            _PhotosCard(
              entries: state.photoMoments,
              onAddPhotoMoment: onAddPhotoMoment,
              onGenerateComic: onGenerateComic,
              onDeletePhotoMoment: onDeletePhotoMoment,
            ),
          ] else if (activeModule == HomeModule.recap) ...[
            _RecapFullCard(
              recap: state.lastRecap,
              onGenerateRecap: onGenerateRecap,
            ),
          ] else ...[
            _SettingsCard(
              settings: state.settings,
              session: state.session,
              onSaveSettings: notifier.updateSettings,
              onEditAiSettings: onEditAiSettings,
              onIdentity: onIdentity,
              onToggleVip: onToggleVip,
              onEnsurePermission: onEnsurePermission,
            ),
          ],
          const SizedBox(height: 26),
          const AnimalFooter(type: AnimalFooterType.tree),
        ],
      ),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final modeLabel = state.session.isGuest
        ? l10n.t('guest')
        : l10n.t('wechat');
    final mainContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AnimalBadge(label: modeLabel),
            AnimalBadge(
              label: state.settings.vipEnabled
                  ? l10n.t('vipActive')
                  : l10n.t('vipInactive'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          l10n.t('welcomeTitle'),
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Colors.white,
            shadows: const [AnimalIslandShadows.warmText],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.t('homeHero'),
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: const Color(0xFFF7FFF9)),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AnimalBadge(
              label:
                  'Lv.${state.session.level} ${_displayNickname(state.session, l10n)}',
            ),
            AnimalBadge(
              label:
                  '${state.habits.where((habit) => habit.isCompletedToday).length}/${state.habits.length} ${l10n.t('habits')}',
            ),
            AnimalBadge(
              label: '${state.runSession.distanceKm.toStringAsFixed(1)} km',
            ),
            AnimalBadge(label: state.lastRecap.moodTag),
          ],
        ),
      ],
    );
    final sideContent = SizedBox(
      width: 180,
      child: Column(
        children: [
          Image.asset(
            AnimalIslandAssets.demoAnimalIcon,
            package: AnimalIslandAssets.package,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 8),
          Text(
            '${l10n.t('moodLabel')}: ${state.lastRecap.moodTag}',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(color: const Color(0xFFF7FFF9)),
          ),
        ],
      ),
    );
    return AnimalCard(
      type: AnimalCardType.title,
      color: 'app-green',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 720;
          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                mainContent,
                const SizedBox(height: 16),
                Align(alignment: Alignment.center, child: sideContent),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: mainContent),
              const SizedBox(width: 18),
              sideContent,
            ],
          );
        },
      ),
    );
  }
}

class _PhoneModuleGrid extends ConsumerWidget {
  const _PhoneModuleGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final active = ref.watch(
      appStateProvider.select((state) => state.selectedHome),
    );
    final notifier = ref.read(appStateProvider.notifier);
    final items = [
      (
        HomeModule.dashboard,
        AnimalIconName.map,
        const Color(0xFF889DF0),
        l10n.t('dashboard'),
      ),
      (
        HomeModule.habits,
        AnimalIconName.miles,
        const Color(0xFF8AC68A),
        l10n.t('habits'),
      ),
      (
        HomeModule.checkins,
        AnimalIconName.helicopter,
        const Color(0xFFFC736D),
        l10n.t('checkins'),
      ),
      (
        HomeModule.running,
        AnimalIconName.design,
        const Color(0xFFF7CD67),
        l10n.t('running'),
      ),
      (
        HomeModule.sleep,
        AnimalIconName.chat,
        const Color(0xFFB77DEE),
        l10n.t('sleep'),
      ),
      (
        HomeModule.notes,
        AnimalIconName.diy,
        const Color(0xFFE59266),
        l10n.t('notes'),
      ),
      (
        HomeModule.photos,
        AnimalIconName.camera,
        const Color(0xFFF8A6B2),
        l10n.t('photos'),
      ),
      (
        HomeModule.recap,
        AnimalIconName.variant,
        const Color(0xFFD1DA49),
        l10n.t('recap'),
      ),
      (
        HomeModule.settings,
        AnimalIconName.shopping,
        const Color(0xFF82D5BB),
        l10n.t('settings'),
      ),
    ];

    return AnimalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.t('dashboard'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1,
            ),
            itemBuilder: (context, index) {
              final item = items[index];
              final isActive = item.$1.isPrimaryTab && item.$1 == active;
              return _PressableModuleTile(
                    color: item.$3,
                    isActive: isActive,
                    onTap: () => item.$1 == HomeModule.dashboard
                        ? notifier.setSelectedHome(HomeModule.dashboard)
                        : context.push(
                            Uri(
                              path: item.$1.routePath,
                              queryParameters: {
                                'from': HomeModule.dashboard.name,
                              },
                            ).toString(),
                          ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimalIcon(name: item.$2, size: 40, bounce: true),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            item.$4,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ),
                  )
                  .animate(delay: (index * 45).ms)
                  .scale(begin: const Offset(0.94, 0.94));
            },
          ),
        ],
      ),
    );
  }
}

class _PressableModuleTile extends StatefulWidget {
  const _PressableModuleTile({
    required this.color,
    required this.isActive,
    required this.onTap,
    required this.child,
  });

  final Color color;
  final bool isActive;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_PressableModuleTile> createState() => _PressableModuleTileState();
}

class _PressableModuleTileState extends State<_PressableModuleTile> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) {
      return;
    }
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _pressed ? 4 : 0, 0),
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: widget.isActive ? Colors.white : Colors.transparent,
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color.fromRGBO(86, 78, 62, 0.2),
              blurRadius: 0,
              offset: Offset(0, _pressed ? 1 : 5),
            ),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}

class _RecapCard extends StatelessWidget {
  const _RecapCard({required this.recap, required this.onGenerateRecap});

  final DailyRecap recap;
  final Future<void> Function() onGenerateRecap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: AnimalCard(
        color: 'app-yellow',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.of(context).t('recap'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text(recap.title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(recap.body),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                AnimalBadge(label: '+${recap.xpReward} XP'),
                AnimalBadge(label: recap.moodTag),
              ],
            ),
            const SizedBox(height: 14),
            AnimalButton(
              type: AnimalButtonType.primary,
              onPressed: onGenerateRecap,
              child: Text(AppLocalizations.of(context).t('generateRecap')),
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionBoard extends ConsumerWidget {
  const _PermissionBoard({required this.onEnsurePermission});

  final Future<bool> Function(PermissionPurpose purpose) onEnsurePermission;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final statuses = ref.watch(
      appStateProvider.select((state) => state.permissionStatuses),
    );
    final enabled = ref.watch(
      appStateProvider.select((state) => state.locationServiceEnabled),
    );
    final locationStatus =
        statuses[PermissionPurpose.location.name] ??
        PermissionStatus.denied.name;
    final items = [
      PermissionPurpose.location,
      PermissionPurpose.photos,
      PermissionPurpose.notifications,
      PermissionPurpose.alarm,
    ];
    return AnimalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.t('permissions'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AnimalBadge(
                label: enabled ? l10n.t('locationOn') : l10n.t('locationOff'),
              ),
              AnimalBadge(
                label:
                    '${l10n.t('permissionLocation')}: ${_permissionStatusLabel(locationStatus, l10n)}',
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(child: Text(_permissionLabel(item, l10n))),
                  AnimalBadge(
                    label: _permissionStatusLabel(
                      statuses[item.name] ?? PermissionStatus.denied.name,
                      l10n,
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimalButton(
                    type: AnimalButtonType.defaultType,
                    size: AnimalButtonSize.small,
                    onPressed: () => onEnsurePermission(item),
                    child: Text(l10n.t('open')),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _IslandMapCard extends ConsumerWidget {
  const _IslandMapCard({required this.mapController, this.compact = false});

  final MapController mapController;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final center = state.currentLocation;
    final overlay = _mapOverlayForTheme(state.settings.mapTheme);

    return AnimalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.t('islandMap'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              AnimalBadge(label: _mapThemeLabel(state.settings.mapTheme, l10n)),
              AnimalButton(
                type: state.mapDrawingEnabled
                    ? AnimalButtonType.primary
                    : AnimalButtonType.defaultType,
                size: AnimalButtonSize.small,
                onPressed: () =>
                    notifier.setMapDrawingEnabled(!state.mapDrawingEnabled),
                child: Text(
                  state.mapDrawingEnabled
                      ? l10n.t('stopDrawing')
                      : l10n.t('drawMode'),
                ),
              ),
              AnimalButton(
                type: AnimalButtonType.defaultType,
                size: AnimalButtonSize.small,
                onPressed: () => notifier.clearMapSketch(),
                child: Text(l10n.t('clearSketch')),
              ),
              AnimalButton(
                type: AnimalButtonType.defaultType,
                size: AnimalButtonSize.small,
                onPressed: () => mapController.move(wgs84ToGcj02(center), 14.2),
                child: Text(l10n.t('centerMe')),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: compact ? 260 : 320,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FlutterMap(
                    mapController: mapController,
                    options: MapOptions(
                      initialCenter: wgs84ToGcj02(center),
                      initialZoom: compact ? 13.4 : 14.2,
                      onTap: (_, point) {
                        if (state.mapDrawingEnabled) {
                          notifier.addMapSketchPoint(gcj02ToWgs84(point));
                        }
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://webrd0{s}.is.autonavi.com/appmaptile?lang=zh_cn&size=1&scale=1&style=8&x={x}&y={y}&z={z}',
                        subdomains: const ['1', '2', '3', '4'],
                        userAgentPackageName: 'com.mxc.lifemap.island',
                        maxNativeZoom: 18,
                        tileDisplay: const TileDisplay.instantaneous(),
                        evictErrorTileStrategy:
                            EvictErrorTileStrategy.notVisibleRespectMargin,
                        tileBuilder: (context, widget, tile) => ColorFiltered(
                          colorFilter: overlay.colorFilter,
                          child: widget,
                        ),
                      ),
                      RichAttributionWidget(
                        attributions: const [
                          TextSourceAttribution('高德地图 AutoNavi'),
                        ],
                      ),
                      if (state.runSession.route.isNotEmpty)
                        CircleLayer(
                          circles: wgs84ToGcj02List(state.runSession.route)
                              .map(
                                (point) => CircleMarker(
                                  point: point,
                                  radius: 4,
                                  color: const Color(0x55FFF4C4),
                                  borderStrokeWidth: 2,
                                  borderColor: const Color(0xFF19C8B9),
                                ),
                              )
                              .toList(),
                        ),
                      if (state.runSession.route.length > 1)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: wgs84ToGcj02List(state.runSession.route),
                              strokeWidth: 6,
                              color: const Color(0xFF19C8B9),
                            ),
                          ],
                        ),
                      if (state.mapSketchPoints.length > 1)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: wgs84ToGcj02List(state.mapSketchPoints),
                              strokeWidth: 5,
                              color: const Color(0xFFF6B33B),
                              pattern: StrokePattern.dashed(segments: [10, 6]),
                            ),
                          ],
                        ),
                      if (state.mapSketchPoints.length > 2)
                        PolygonLayer(
                          polygons: [
                            Polygon(
                              points: wgs84ToGcj02List(state.mapSketchPoints),
                              color: const Color(0x55F5C31C),
                              borderColor: const Color(0xFFF5C31C),
                              borderStrokeWidth: 3,
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: wgs84ToGcj02(center),
                            width: 36,
                            height: 36,
                            child: const _IslandMapMarker(
                              size: 36,
                              emoji: '🍃',
                              fill: Color(0xFF80D6B8),
                              border: Color(0xFFF8FFF7),
                              shadow: Color(0x33556345),
                            ),
                          ),
                          for (final item in state.checkIns)
                            Marker(
                              point: wgs84ToGcj02(item.location),
                              width: 28,
                              height: 28,
                              child: _IslandMapMarker(
                                size: 28,
                                emoji: '🏕',
                                fill: item.photos.isNotEmpty
                                    ? const Color(0xFFF6B86A)
                                    : const Color(0xFF9E88F2),
                                border: const Color(0xFFFFFAF0),
                                shadow: const Color(0x33556345),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(gradient: overlay.foreground),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AnimalBadge(label: l10n.t('routeTrail')),
              AnimalBadge(label: l10n.t('checkinStamps')),
              AnimalBadge(
                label: state.mapDrawingEnabled
                    ? l10n.t('tapToDraw')
                    : l10n.t('memoryDoodle'),
              ),
              AnimalBadge(label: l10n.t('mapSourceLabel')),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.t('mapSourceHint'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _HabitsDetailCard extends StatelessWidget {
  const _HabitsDetailCard({
    required this.habits,
    required this.onToggleHabit,
    required this.onManageHabit,
    required this.onDeleteHabit,
  });

  final List<Habit> habits;
  final ValueChanged<String> onToggleHabit;
  final Future<void> Function(Habit? habit) onManageHabit;
  final Future<void> Function(Habit habit) onDeleteHabit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _SectionCard(
      title: l10n.t('habits'),
      action: habits.isEmpty
          ? null
          : AnimalButton(
              type: AnimalButtonType.primary,
              onPressed: () => onManageHabit(null),
              child: Text(l10n.t('addHabit')),
            ),
      child: Column(
        children: [
          if (habits.isEmpty)
            _SectionEmptyState(
              title: l10n.t('noHabitsYet'),
              body: l10n.t('addFirstHabit'),
              actionLabel: l10n.t('addHabit'),
              onTap: () => onManageHabit(null),
            )
          else
            for (final habit in habits)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AnimalCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: habit.color,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              habit.emoji,
                              style: const TextStyle(fontSize: 24),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  habit.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    AnimalBadge(
                                      label:
                                          '${habit.streak} ${l10n.t('dayStreak')}',
                                    ),
                                    AnimalBadge(label: habit.goalLabel),
                                    AnimalBadge(
                                      label:
                                          '${habit.todayCompletedCount}/${habit.dailyTargetCount}',
                                    ),
                                    for (final time in habit.reminderTimes)
                                      AnimalBadge(label: time),
                                    if (habit.reminderTimes.isEmpty &&
                                        habit.reminderTime.isNotEmpty)
                                      AnimalBadge(label: habit.reminderTime),
                                    if (habit.reminderNote.isNotEmpty)
                                      AnimalBadge(label: habit.reminderNote),
                                  ],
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
                          AnimalButton(
                            type: habit.isCompletedToday
                                ? AnimalButtonType.primary
                                : AnimalButtonType.defaultType,
                            enabled: !habit.isCompletedToday,
                            onPressed: habit.isCompletedToday
                                ? null
                                : () => onToggleHabit(habit.id),
                            child: Text(
                              habit.isCompletedToday
                                  ? l10n.t('completed')
                                  : '${l10n.t('complete')} ${habit.todayCompletedCount + 1}/${habit.dailyTargetCount}',
                            ),
                          ),
                          AnimalButton(
                            type: AnimalButtonType.defaultType,
                            onPressed: () => onManageHabit(habit),
                            child: Text(l10n.t('editHabit')),
                          ),
                          AnimalButton(
                            type: AnimalButtonType.defaultType,
                            onPressed: () => onDeleteHabit(habit),
                            child: Text(l10n.t('deleteHabit')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _CheckinCard extends StatelessWidget {
  const _CheckinCard({required this.entries, required this.onCheckin});

  final List<CheckInEntry> entries;
  final Future<void> Function() onCheckin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _SectionCard(
      title: l10n.t('checkins'),
      action: AnimalButton(
        type: AnimalButtonType.primary,
        onPressed: onCheckin,
        child: Text(l10n.t('newCheckin')),
      ),
      child: Column(
        children: [
          for (final entry in entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AnimalCard(
                color: 'warm-peach-pink',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.title,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: Colors.white),
                          ),
                        ),
                        AnimalBadge(label: _timeText(entry.time)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      entry.note,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        AnimalBadge(label: entry.mood),
                        AnimalBadge(
                          label:
                              '${entry.photos.length} ${l10n.t('photosCount')}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RunningCard extends StatelessWidget {
  const _RunningCard({
    required this.state,
    required this.onToggleRun,
    required this.showMap,
  });

  final AppState state;
  final Future<void> Function() onToggleRun;
  final bool showMap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pace = state.runSession.distanceKm <= 0
        ? 0.0
        : state.runSession.seconds / 60 / state.runSession.distanceKm;
    return _SectionCard(
      title: l10n.t('running'),
      action: AnimalButton(
        type: state.runSession.isActive
            ? AnimalButtonType.primary
            : AnimalButtonType.defaultType,
        onPressed: onToggleRun,
        child: Text(
          state.runSession.isActive ? l10n.t('stop') : l10n.t('start'),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AnimalBadge(
                label: '${state.runSession.distanceKm.toStringAsFixed(2)} km',
              ),
              AnimalBadge(label: '${state.runSession.seconds ~/ 60} min'),
              AnimalBadge(label: '${pace.toStringAsFixed(1)} min/km'),
              AnimalBadge(
                label: state.runSession.isActive
                    ? l10n.t('backgroundReady')
                    : l10n.t('routeReady'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (showMap)
            _IslandMapCard(mapController: MapController(), compact: true)
          else
            const SizedBox(height: 140),
        ],
      ),
    );
  }
}

class _SleepHistoryCard extends StatelessWidget {
  const _SleepHistoryCard({required this.entries, required this.onSleep});

  final List<SleepEntry> entries;
  final Future<void> Function() onSleep;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _SectionCard(
      title: l10n.t('sleep'),
      action: entries.isEmpty
          ? null
          : AnimalButton(
              type: AnimalButtonType.primary,
              onPressed: onSleep,
              child: Text(l10n.t('logSleep')),
            ),
      child: Column(
        children: [
          if (entries.isEmpty)
            _SectionEmptyState(
              title: l10n.t('noSleepYet'),
              body: l10n.t('sleepNoteHint'),
              actionLabel: l10n.t('logSleep'),
              onTap: onSleep,
            )
          else
            for (final entry in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AnimalCard(
                  color: 'app-blue',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('🌙', style: TextStyle(fontSize: 26)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              entry.note.isEmpty
                                  ? l10n.t('sleepNest')
                                  : entry.note,
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          AnimalBadge(
                            label: _formatDuration(entry.duration, l10n),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          AnimalBadge(label: _calendarDateText(entry.bedtime)),
                          AnimalBadge(
                            label:
                                '${_timeText(entry.bedtime)} - ${_timeText(entry.waketime)}',
                          ),
                          AnimalBadge(
                            label:
                                '${l10n.t('qualityLabel')} ${entry.quality}%',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _NotesCard extends StatelessWidget {
  const _NotesCard({required this.entries, required this.onNote});

  final List<DiaryNote> entries;
  final Future<void> Function(DiaryNote? note) onNote;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _SectionCard(
      title: l10n.t('notes'),
      action: AnimalButton(
        type: AnimalButtonType.primary,
        onPressed: () => onNote(null),
        child: Text(l10n.t('writeNote')),
      ),
      child: Column(
        children: [
          for (final note in entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AnimalCard(
                type: AnimalCardType.dashed,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                note.title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  AnimalBadge(
                                    label: _calendarDateText(note.time),
                                  ),
                                  AnimalBadge(label: _timeText(note.time)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        AnimalButton(
                          type: AnimalButtonType.defaultType,
                          size: AnimalButtonSize.small,
                          onPressed: () => onNote(note),
                          child: Text(l10n.t('edit')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: RichNotePreview(
                        data: note.body,
                        emptyText: l10n.t('noteBodyHint'),
                        maxBlocks: 3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PhotosCard extends StatelessWidget {
  const _PhotosCard({
    required this.entries,
    required this.onAddPhotoMoment,
    required this.onGenerateComic,
    required this.onDeletePhotoMoment,
  });

  final List<PhotoMoment> entries;
  final Future<void> Function(PhotoMoment? entry) onAddPhotoMoment;
  final Future<void> Function([PhotoMoment? entry]) onGenerateComic;
  final void Function(String id) onDeletePhotoMoment;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _SectionCard(
      title: l10n.t('photos'),
      action: entries.isEmpty
          ? null
          : AnimalButton(
              type: AnimalButtonType.primary,
              size: AnimalButtonSize.small,
              onPressed: () => onAddPhotoMoment(null),
              child: Text(l10n.t('addDaybook')),
            ),
      child: Column(
        children: [
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _SectionEmptyState(
                title: l10n.t('noPhotosYet'),
                body: l10n.t('photoNeedFourHint'),
                actionLabel: l10n.t('addDaybook'),
                onTap: () => onAddPhotoMoment(null),
              ),
            ),
          for (final entry in entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AnimalCard(
                color: 'app-pink',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.caption,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimalButton(
                              type: AnimalButtonType.defaultType,
                              size: AnimalButtonSize.small,
                              onPressed: () => onAddPhotoMoment(entry),
                              child: Text(l10n.t('edit')),
                            ),
                            const SizedBox(width: 8),
                            AnimalButton(
                              type: AnimalButtonType.primary,
                              size: AnimalButtonSize.small,
                              onPressed: () => onGenerateComic(entry),
                              child: Text(l10n.t('generateComic')),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _ComicMemoryPreview(entry: entry),
                    if (entry.comicSummary.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        entry.comicSummary,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        AnimalBadge(
                          label:
                              '${entry.paths.length} ${l10n.t('photosCount')}',
                        ),
                        AnimalBadge(label: _comicStatusLabel(entry, l10n)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AnimalButton(
                      type: AnimalButtonType.defaultType,
                      size: AnimalButtonSize.small,
                      onPressed: () => onDeletePhotoMoment(entry.id),
                      child: Text(l10n.t('delete')),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _comicStatusLabel(PhotoMoment entry, AppLocalizations l10n) {
  final imagePath = entry.comicImagePath;
  if (imagePath != null && File(imagePath).existsSync()) {
    return l10n.t('comicReady');
  }
  if (entry.comicSummary == l10n.t('comicGenerating')) {
    return l10n.t('comicGenerating');
  }
  return l10n.t('comicFailed');
}

class _ComicMemoryPreview extends StatelessWidget {
  const _ComicMemoryPreview({required this.entry});

  final PhotoMoment entry;

  @override
  Widget build(BuildContext context) {
    final comicPath = entry.comicImagePath;
    final hasComic = comicPath != null && File(comicPath).existsSync();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasComic) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: 1,
              child: Image.file(File(comicPath), fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 10),
        ],
        _PhotoSourceGrid(paths: entry.paths),
      ],
    );
  }
}

class _PhotoSourceGrid extends StatelessWidget {
  const _PhotoSourceGrid({required this.paths});

  final List<String> paths;

  @override
  Widget build(BuildContext context) {
    final visiblePaths = paths.take(5).toList();
    final crossAxisCount = switch (visiblePaths.length) {
      <= 1 => 1,
      2 => 2,
      _ => 3,
    };
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: visiblePaths.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: crossAxisCount == 1 ? 1.5 : 1,
      ),
      itemBuilder: (context, index) {
        final path = visiblePaths[index];
        final hasPhoto = File(path).existsSync();
        return ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (hasPhoto)
                Image.file(File(path), fit: BoxFit.cover)
              else
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFFDF1C7).withValues(alpha: 0.92),
                        const Color(0xFFF8B7C4).withValues(alpha: 0.92),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: hasPhoto ? 0.22 : 0.08),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimalBadge(label: '${index + 1}'),
                    const Spacer(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RecapFullCard extends StatelessWidget {
  const _RecapFullCard({required this.recap, required this.onGenerateRecap});

  final DailyRecap recap;
  final Future<void> Function() onGenerateRecap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _SectionCard(
      title: l10n.t('recap'),
      action: AnimalButton(
        type: AnimalButtonType.primary,
        onPressed: onGenerateRecap,
        child: Text(l10n.t('regenerate')),
      ),
      child: AnimalTabs(
        items: [
          AnimalTabItem(
            id: 'gentle',
            label: Text(l10n.t('gentle')),
            child: Text(recap.body),
          ),
          AnimalTabItem(
            id: 'game',
            label: Text(l10n.t('game')),
            child: Text(
              '${recap.title}\n\n${l10n.t('rewardLabel')}: ${recap.xpReward} XP',
            ),
          ),
          AnimalTabItem(
            id: 'memoir',
            label: Text(l10n.t('memoir')),
            child: Text('${l10n.t('postcardLabel')}:\n\n${recap.body}'),
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.settings,
    required this.session,
    required this.onSaveSettings,
    required this.onEditAiSettings,
    required this.onIdentity,
    required this.onToggleVip,
    required this.onEnsurePermission,
  });

  final AppSettings settings;
  final AuthSession session;
  final Future<void> Function(AppSettings settings) onSaveSettings;
  final Future<void> Function() onEditAiSettings;
  final Future<void> Function() onIdentity;
  final Future<void> Function() onToggleVip;
  final Future<bool> Function(PermissionPurpose purpose) onEnsurePermission;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.t('settings'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 14),
        _BottomSheetSelectRow<SupportedLocale>(
          label: l10n.t('language'),
          value: settings.locale,
          values: SupportedLocale.values,
          labelBuilder: (item) => _supportedLocaleLabel(item),
          onChanged: (value) =>
              onSaveSettings(settings.copyWith(locale: value)),
        ),
        _BottomSheetSelectRow<AppThemeMode>(
          label: l10n.t('theme'),
          value: settings.themeMode,
          values: AppThemeMode.values,
          labelBuilder: (item) => _themeLabel(item, l10n),
          onChanged: (value) =>
              onSaveSettings(settings.copyWith(themeMode: value)),
        ),
        _BottomSheetSelectRow<MapThemeOption>(
          label: l10n.t('mapTheme'),
          value: settings.mapTheme,
          values: MapThemeOption.values,
          labelBuilder: (item) => _mapThemeLabel(item, l10n),
          onChanged: (value) =>
              onSaveSettings(settings.copyWith(mapTheme: value)),
        ),
        _BottomSheetSelectRow<ComicStyle>(
          label: l10n.t('comicStyle'),
          value: settings.comicStyle,
          values: ComicStyle.values,
          labelBuilder: (item) => _comicStyleLabel(item, l10n),
          onChanged: (value) =>
              onSaveSettings(settings.copyWith(comicStyle: value)),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: AnimalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.t('aiStudio'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    AnimalButton(
                      type: AnimalButtonType.primary,
                      size: AnimalButtonSize.small,
                      onPressed: onEditAiSettings,
                      child: Text(l10n.t('editAi')),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _ReadOnlyFieldCard(
                  title: l10n.t('baseUrl'),
                  value: settings.aiBaseUrl,
                ),
                const SizedBox(height: 8),
                _ReadOnlyFieldCard(
                  title: l10n.t('textModel'),
                  value: settings.aiTextModel,
                ),
                const SizedBox(height: 8),
                _ReadOnlyFieldCard(
                  title: l10n.t('imageModel'),
                  value: settings.aiImageModel,
                ),
                const SizedBox(height: 8),
                _ReadOnlyFieldCard(
                  title: l10n.t('apiKey'),
                  value: settings.aiApiKey.isEmpty
                      ? l10n.t('aiMissing')
                      : l10n.t('aiConfigured'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: AnimalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.t('identityCenter'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    AnimalButton(
                      type: AnimalButtonType.defaultType,
                      size: AnimalButtonSize.small,
                      onPressed: onIdentity,
                      child: Text(l10n.t('switchIdentity')),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AnimalBadge(
                      label: session.isGuest
                          ? l10n.t('guest')
                          : l10n.t('wechat'),
                    ),
                    AnimalBadge(
                      label:
                          'Lv.${session.level} ${_displayNickname(session, l10n)}',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(l10n.t('identityHint')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _PermissionBoard(onEnsurePermission: onEnsurePermission),
        const SizedBox(height: 16),
        AnimalCard(
          color: 'app-yellow',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.t('vipPitchTitle'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  AnimalButton(
                    type: settings.vipEnabled
                        ? AnimalButtonType.primary
                        : AnimalButtonType.defaultType,
                    size: AnimalButtonSize.small,
                    onPressed: onToggleVip,
                    child: Text(
                      settings.vipEnabled
                          ? l10n.t('vipActive')
                          : l10n.t('activateVip'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.t('vipPitchBody'),
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BottomSheetSelectRow<T> extends StatelessWidget {
  const _BottomSheetSelectRow({
    required this.label,
    required this.value,
    required this.values,
    required this.labelBuilder,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<T> values;
  final String Function(T item) labelBuilder;
  final Future<void> Function(T value) onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = context.animalIslandTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => _showSelectSheet(context),
        child: SizedBox(
          width: double.infinity,
          child: AnimalCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: theme.textSecondary),
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: theme.primarySoft.withValues(
                              alpha: theme.mode == AnimalIslandThemeMode.day
                                  ? 0.88
                                  : 1,
                            ),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: theme.primary.withValues(alpha: 0.28),
                              width: 1.5,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            child: Text(
                              labelBuilder(value),
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color:
                                        theme.mode == AnimalIslandThemeMode.day
                                        ? theme.primaryActive
                                        : theme.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text('▾', style: TextStyle(fontSize: 18, color: theme.primary)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showSelectSheet(BuildContext context) async {
    await showAnimalBottomSheet<void>(
      context: context,
      title: Text(label),
      showHandle: true,
      showCloseButton: true,
      child: Column(
        children: [
          for (final item in values)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _BottomSheetOptionTile(
                label: labelBuilder(item),
                selected: item == value,
                onTap: () {
                  Navigator.of(context).pop();
                  unawaited(onChanged(item));
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _ReadOnlyFieldCard extends StatelessWidget {
  const _ReadOnlyFieldCard({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = context.animalIslandTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: theme.mode == AnimalIslandThemeMode.day
            ? theme.surface
            : theme.surfaceMuted,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.borderLight, width: 2),
        boxShadow: [
          BoxShadow(
            color: theme.inputShadow.withValues(
              alpha: theme.mode == AnimalIslandThemeMode.day ? 0.18 : 0.52,
            ),
            blurRadius: 0,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: theme.textSecondary),
          ),
          const SizedBox(height: 6),
          Text(value, softWrap: true, overflow: TextOverflow.visible),
        ],
      ),
    );
  }
}
