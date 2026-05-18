part of 'root_shell_page.dart';

class _HabitsPage extends ConsumerWidget {
  const _HabitsPage({required this.onManageHabit, required this.onDeleteHabit});

  final Future<void> Function(Habit? habit) onManageHabit;
  final Future<void> Function(Habit habit) onDeleteHabit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final isNarrow = MediaQuery.sizeOf(context).width < 1100;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isNarrow ? 18 : 26,
        22,
        isNarrow ? 18 : 28,
        26,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HabitsDetailCard(
            habits: state.habits,
            onToggleHabit: notifier.toggleHabit,
            onManageHabit: onManageHabit,
            onDeleteHabit: onDeleteHabit,
          ),
          const SizedBox(height: 26),
          const AnimalFooter(type: AnimalFooterType.tree),
        ],
      ),
    );
  }
}
