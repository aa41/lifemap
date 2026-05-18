part of 'root_shell_page.dart';

class _DashboardPage extends ConsumerWidget {
  const _DashboardPage({required this.onGenerateRecap});

  final Future<void> Function() onGenerateRecap;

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
          _HeroPanel(
            state: state,
          ).animate().fadeIn(duration: 320.ms).slideY(begin: 0.08, end: 0),
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                width: isNarrow ? double.infinity : 560,
                child: const _PhoneModuleGrid(),
              ),
              SizedBox(
                width: isNarrow ? double.infinity : 420,
                child: _RecapCard(
                  recap: state.lastRecap,
                  onGenerateRecap: onGenerateRecap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          const AnimalFooter(type: AnimalFooterType.tree),
        ],
      ),
    );
  }
}
