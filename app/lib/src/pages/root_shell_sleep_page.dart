part of 'root_shell_page.dart';

class _SleepPage extends ConsumerWidget {
  const _SleepPage({required this.onSleep});

  final Future<void> Function() onSleep;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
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
          _SleepHistoryCard(entries: state.sleepEntries, onSleep: onSleep),
          const SizedBox(height: 26),
          const AnimalFooter(type: AnimalFooterType.tree),
        ],
      ),
    );
  }
}
