import 'package:animal_island_ui_flutter/animal_island_ui_flutter.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_localizations.dart';
import '../core/app_state.dart';

class NoteEditorPage extends ConsumerStatefulWidget {
  const NoteEditorPage({this.noteId, super.key});

  final String? noteId;

  @override
  ConsumerState<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends ConsumerState<NoteEditorPage> {
  late final TextEditingController _titleController = TextEditingController();
  late final TextEditingController _bodyController = TextEditingController();
  bool _initialized = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _syncInitialValue(AppState state) {
    if (_initialized) {
      return;
    }
    final note = state.notes
        .where((item) => item.id == widget.noteId)
        .firstOrNull;
    _titleController.text = note?.title ?? '';
    _bodyController.text = note?.body ?? '';
    _initialized = true;
  }

  void _wrapSelection(String prefix, String suffix, {String placeholder = ''}) {
    final value = _bodyController.value;
    final selection = value.selection;
    final start = selection.start >= 0 ? selection.start : value.text.length;
    final end = selection.end >= 0 ? selection.end : value.text.length;
    final selected = value.text.substring(start, end);
    final content = selected.isEmpty ? placeholder : selected;
    final nextText =
        value.text.substring(0, start) +
        prefix +
        content +
        suffix +
        value.text.substring(end);
    final cursorOffset = start + prefix.length + content.length + suffix.length;
    _bodyController.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }

  void _prefixSelectedLines(String prefix) {
    final value = _bodyController.value;
    final selection = value.selection;
    final start = selection.start >= 0 ? selection.start : value.text.length;
    final end = selection.end >= 0 ? selection.end : value.text.length;
    final lineStart = value.text.lastIndexOf('\n', start - 1);
    final normalizedStart = lineStart == -1 ? 0 : lineStart + 1;
    final lineEndIndex = value.text.indexOf('\n', end);
    final normalizedEnd = lineEndIndex == -1 ? value.text.length : lineEndIndex;
    final block = value.text.substring(normalizedStart, normalizedEnd);
    final nextBlock = block
        .split('\n')
        .map((line) => line.isEmpty ? prefix.trimRight() : '$prefix$line')
        .join('\n');
    final nextText =
        value.text.substring(0, normalizedStart) +
        nextBlock +
        value.text.substring(normalizedEnd);
    _bodyController.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(
        offset: normalizedStart + prefix.length,
      ),
    );
  }

  void _insertDivider() {
    final value = _bodyController.value;
    final selection = value.selection;
    final offset = selection.end >= 0 ? selection.end : value.text.length;
    const insert = '\n---\n';
    final nextText =
        value.text.substring(0, offset) + insert + value.text.substring(offset);
    _bodyController.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: offset + insert.length),
    );
  }

  Future<void> _save(AppLocalizations l10n, DiaryNote? note) async {
    final title = _titleController.text.trim().isEmpty
        ? l10n.t('todayNoteTitle')
        : _titleController.text.trim();
    final body = _bodyController.text.trim();
    final notifier = ref.read(appStateProvider.notifier);
    if (note == null) {
      notifier.addNote(title, body);
    } else {
      notifier.updateNote(id: note.id, title: title, body: body);
    }
    if (mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    _syncInitialValue(state);
    final l10n = AppLocalizations.of(context);
    final note = state.notes
        .where((item) => item.id == widget.noteId)
        .firstOrNull;
    final theme = context.animalIslandTheme;

    return AnimalCursor(
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                theme.heroGradientStart,
                theme.heroGradientEnd,
                theme.pageBackgroundAlt,
              ],
            ),
            image: DecorationImage(
              image: AnimalIslandAssets.raster(
                AnimalIslandAssets.demoHomeBackground,
              ),
              fit: BoxFit.cover,
              repeat: ImageRepeat.repeat,
              opacity: 0.14,
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      AnimalButton(
                        type: AnimalButtonType.defaultType,
                        size: AnimalButtonSize.small,
                        onPressed: () => context.pop(),
                        child: const SizedBox(
                          width: 16,
                          child: Text(
                            '←',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        l10n.t('notes'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AnimalCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                l10n.t('noteTitleHint'),
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                              const SizedBox(height: 8),
                              AnimalInput(
                                controller: _titleController,
                                hintText: l10n.t('noteTitleHint'),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                l10n.t('richTools'),
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  AnimalButton(
                                    type: AnimalButtonType.defaultType,
                                    size: AnimalButtonSize.small,
                                    onPressed: () => _prefixSelectedLines('# '),
                                    child: Text(l10n.t('formatHeading')),
                                  ),
                                  AnimalButton(
                                    type: AnimalButtonType.defaultType,
                                    size: AnimalButtonSize.small,
                                    onPressed: () => _wrapSelection(
                                      '**',
                                      '**',
                                      placeholder: l10n.t('formatBold'),
                                    ),
                                    child: Text(l10n.t('formatBold')),
                                  ),
                                  AnimalButton(
                                    type: AnimalButtonType.defaultType,
                                    size: AnimalButtonSize.small,
                                    onPressed: () => _prefixSelectedLines('- '),
                                    child: Text(l10n.t('formatBullet')),
                                  ),
                                  AnimalButton(
                                    type: AnimalButtonType.defaultType,
                                    size: AnimalButtonSize.small,
                                    onPressed: () => _prefixSelectedLines('> '),
                                    child: Text(l10n.t('formatQuote')),
                                  ),
                                  AnimalButton(
                                    type: AnimalButtonType.defaultType,
                                    size: AnimalButtonSize.small,
                                    onPressed: _insertDivider,
                                    child: Text(l10n.t('formatDivider')),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                constraints: const BoxConstraints(
                                  minHeight: 280,
                                ),
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: theme.surfaceRaised,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: theme.borderLight,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: theme.inputShadow,
                                      blurRadius: 0,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: TextField(
                                  controller: _bodyController,
                                  keyboardType: TextInputType.multiline,
                                  textInputAction: TextInputAction.newline,
                                  maxLines: null,
                                  minLines: 14,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                  decoration: InputDecoration.collapsed(
                                    hintText: l10n.t('noteBodyHint'),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: AnimalCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  l10n.t('notePreview'),
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 12),
                                AnimatedBuilder(
                                  animation: _bodyController,
                                  builder: (context, _) => RichNotePreview(
                                    data: _bodyController.text,
                                    emptyText: l10n.t('noteBodyHint'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            if (note != null)
                              AnimalButton(
                                type: AnimalButtonType.defaultType,
                                onPressed: () {
                                  ref
                                      .read(appStateProvider.notifier)
                                      .removeNote(note.id);
                                  context.pop();
                                },
                                child: Text(l10n.t('delete')),
                              ),
                            AnimalButton(
                              type: AnimalButtonType.defaultType,
                              onPressed: () => context.pop(),
                              child: Text(l10n.t('cancel')),
                            ),
                            AnimalButton(
                              type: AnimalButtonType.primary,
                              onPressed: () => _save(l10n, note),
                              child: Text(l10n.t('save')),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        const AnimalFooter(type: AnimalFooterType.tree),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RichNotePreview extends StatelessWidget {
  const RichNotePreview({
    required this.data,
    this.emptyText,
    this.maxBlocks,
    super.key,
  });

  final String data;
  final String? emptyText;
  final int? maxBlocks;

  @override
  Widget build(BuildContext context) {
    final blocks = _buildBlocks(context, data);
    if (blocks.isEmpty) {
      return Text(
        emptyText ?? '',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: context.animalIslandTheme.textDisabled,
        ),
      );
    }
    final visible = maxBlocks == null
        ? blocks
        : blocks.take(maxBlocks!).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < visible.length; i++) ...[
          visible[i],
          if (i != visible.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  List<Widget> _buildBlocks(BuildContext context, String raw) {
    final theme = Theme.of(context);
    final lines = raw
        .split('\n')
        .map((line) => line.trimRight())
        .where((line) => line.isNotEmpty)
        .toList();
    return lines.map((line) {
      if (line == '---') {
        return Divider(color: context.animalIslandTheme.borderLight, height: 1);
      }
      if (line.startsWith('# ')) {
        return Text(
          line.substring(2),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        );
      }
      if (line.startsWith('> ')) {
        return Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: context.animalIslandTheme.surfaceSoft,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.animalIslandTheme.borderLight),
          ),
          child: Text(
            line.substring(2),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontStyle: FontStyle.italic,
            ),
          ),
        );
      }
      if (line.startsWith('- ')) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(padding: EdgeInsets.only(top: 2), child: Text('•')),
            const SizedBox(width: 8),
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: theme.textTheme.bodyMedium,
                  children: _inlineSpans(context, line.substring(2)),
                ),
              ),
            ),
          ],
        );
      }
      return RichText(
        text: TextSpan(
          style: theme.textTheme.bodyMedium,
          children: _inlineSpans(context, line),
        ),
      );
    }).toList();
  }

  List<InlineSpan> _inlineSpans(BuildContext context, String text) {
    final spans = <InlineSpan>[];
    final pattern = RegExp(r'\*\*(.*?)\*\*');
    var index = 0;
    for (final match in pattern.allMatches(text)) {
      if (match.start > index) {
        spans.add(TextSpan(text: text.substring(index, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: context.animalIslandTheme.textPrimary,
          ),
        ),
      );
      index = match.end;
    }
    if (index < text.length) {
      spans.add(TextSpan(text: text.substring(index)));
    }
    if (spans.isEmpty) {
      spans.add(TextSpan(text: text));
    }
    return spans;
  }
}
