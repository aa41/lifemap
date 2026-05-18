part of 'root_shell_page.dart';

class _RunningPage extends ConsumerWidget {
  const _RunningPage({required this.isCurrent, required this.onToggleRun});

  final bool isCurrent;
  final Future<void> Function() onToggleRun;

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
          _RunningCard(
            state: state,
            onToggleRun: onToggleRun,
            showMap: isCurrent,
          ),
          const SizedBox(height: 26),
          const AnimalFooter(type: AnimalFooterType.tree),
        ],
      ),
    );
  }
}
