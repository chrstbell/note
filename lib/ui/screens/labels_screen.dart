import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../routes.dart';
import '../widgets/common.dart';
import '../widgets/label_sheets.dart';
import '../widgets/note_actions.dart';
import '../widgets/note_card.dart';

class LabelsScreen extends StatelessWidget {
  const LabelsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final labels = c.labels;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.labelsTitle),
        leading: IconButton(
          tooltip: l.backTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(PhosphorIconsRegular.arrowLeft),
        ),
      ),
      floatingActionButton: labels.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => showLabelEditorSheet(context),
              backgroundColor: nc.lime,
              foregroundColor: nc.onLime,
              icon: const Icon(PhosphorIconsRegular.plus),
              label: Text(l.newLabel),
            ),
      body: labels.isEmpty
          ? Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  icon: PhosphorIconsRegular.tag,
                  title: l.noLabelsTitle,
                  body: l.noLabelsBody,
                  action: FilledButton.icon(
                    onPressed: () => showLabelEditorSheet(context),
                    icon: const Icon(PhosphorIconsRegular.plus, size: 18),
                    label: Text(l.newLabel),
                  ),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
              itemCount: labels.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final label = labels[index];
                return _LabelTile(label: label);
              },
            ),
    );
  }
}

class _LabelTile extends StatelessWidget {
  const _LabelTile({required this.label});

  final LabelModel label;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final count = c.noteCountForLabel(label.id);
    final accent = accentColorFor(label.color);

    return Material(
      color: nc.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
        side: BorderSide(color: nc.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => LabelNotesScreen(labelId: label.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: chipColorForLabel(label.color, context.isDark),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(PhosphorIconsRegular.tag, size: 22, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l.notesCount(count),
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: nc.muted),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l.edit,
                onPressed: () => showLabelEditorSheet(context, label: label),
                icon: const Icon(PhosphorIconsRegular.pencilSimple, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Notes carrying a given label.
class LabelNotesScreen extends StatelessWidget {
  const LabelNotesScreen({super.key, required this.labelId});

  final String labelId;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final label = c.labelById(labelId);
    final linked = c.noteLabels
        .where((link) => link.labelId == labelId)
        .map((link) => link.noteId)
        .toSet();
    final notes =
        c.notes
            .where((note) => note.trashedAt == null && linked.contains(note.id))
            .toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    return Scaffold(
      appBar: AppBar(
        title: Text(label?.name ?? l.labelsTitle),
        leading: IconButton(
          tooltip: l.backTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(PhosphorIconsRegular.arrowLeft),
        ),
        actions: [
          if (label != null)
            IconButton(
              tooltip: l.editLabel,
              onPressed: () => showLabelEditorSheet(context, label: label),
              icon: const Icon(PhosphorIconsRegular.pencilSimple),
            ),
        ],
      ),
      body: notes.isEmpty
          ? Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  icon: PhosphorIconsRegular.tag,
                  title: l.searchNoResultTitle,
                  body: l.searchNoResultBody,
                ),
              ),
            )
          : NoteMasonryGrid(
              notes: notes,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              shrinkWrap: false,
              physics: const AlwaysScrollableScrollPhysics(),
              onTapNote: (note) => openNoteEditor(context, note.id),
              onLongPressNote: (note) => showNoteActionsSheet(context, note),
            ),
    );
  }
}
