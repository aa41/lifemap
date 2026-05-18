part of 'root_shell_page.dart';

class _CheckinsPage extends ConsumerWidget {
  const _CheckinsPage({required this.onCheckin});

  final Future<void> Function() onCheckin;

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
          _CheckinCard(entries: state.checkIns, onCheckin: onCheckin),
          const SizedBox(height: 26),
          const AnimalFooter(type: AnimalFooterType.tree),
        ],
      ),
    );
  }
}
