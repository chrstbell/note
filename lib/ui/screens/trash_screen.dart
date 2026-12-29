import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../widgets/common.dart';

class TrashScreen extends StatelessWidget {
  const TrashScreen({super.key});

  Future<void> _restore(BuildContext context, NoteModel note) async {
    final c = context.read<AppController>();
    final l = context.l;
    await c.restoreNote(note.id);
    if (!context.mounted) return;
    showAppToast(context, l.noteRestored);
  }

  Future<void> _deleteForever(BuildContext context, NoteModel note) async {
    final c = context.read<AppController>();
    final l = context.l;
    final confirmed = await showConfirmDialog(
      context,
      title: l.deleteForeverTitle,
      message: l.deleteForeverBody,
      confirmLabel: l.deleteForever,
      destructive: true,
    );
    if (!confirmed) return;
    await c.deleteNoteForever(note.id);
    if (!context.mounted) return;
    showAppToast(context, l.noteDeletedForever);
  }

  Future<void> _emptyTrash(BuildContext context) async {
    final c = context.read<AppController>();
    final l = context.l;
    final confirmed = await showConfirmDialog(
      context,
      title: l.emptyTrashTitle,
      message: l.emptyTrashBody,
      confirmLabel: l.emptyTrash,
      destructive: true,
    );
    if (!confirmed) return;
    await c.emptyTrash();
    if (!context.mounted) return;
    showAppToast(context, l.trashEmptyDone);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final locale = Localizations.localeOf(context);
    final notes = c.trashedNotes;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.trashTitle),
        leading: IconButton(
          tooltip: l.backTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(PhosphorIconsRegular.arrowLeft),
        ),
        actions: [
          if (notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton(
                onPressed: () => _emptyTrash(context),
                style: TextButton.styleFrom(foregroundColor: nc.danger),
                child: Text(l.emptyTrash),
              ),
            ),
        ],
      ),
      body: notes.isEmpty
          ? Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  icon: PhosphorIconsRegular.trash,
                  title: l.trashEmptyTitle,
                  body: l.trashEmptyBody,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: nc.surfaceAlt,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        PhosphorIconsRegular.info,
                        size: 18,
                        color: nc.muted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l.trashBanner,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: nc.muted, height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                for (final note in notes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _TrashTile(
                      note: note,
                      colors: c.labelsFor(note.id),
                      deletedLabel: l.deletedAtLabel(
                        formatShortDate(
                          DateTime.fromMillisecondsSinceEpoch(
                            note.trashedAt ?? note.updatedAt,
                          ),
                          locale,
                        ),
                      ),
                      onRestore: () => _restore(context, note),
                      onDelete: () => _deleteForever(context, note),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _TrashTile extends StatelessWidget {
  const _TrashTile({
    required this.note,
    required this.colors,
    required this.deletedLabel,
    required this.onRestore,
    required this.onDelete,
  });

  final NoteModel note;
  final List<LabelModel> colors;
  final String deletedLabel;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;
    final title = note.title.trim();
    final preview = note.bodyPlain.trim().isNotEmpty
        ? note.bodyPlain.trim()
        : '';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
      decoration: BoxDecoration(
        color: nc.surface,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: nc.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.isEmpty ? l.untitledNote : title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(
              color: title.isEmpty ? nc.muted : nc.ink,
            ),
          ),
          if (preview.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              preview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: nc.muted,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(PhosphorIconsRegular.trashSimple, size: 14, color: nc.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  deletedLabel,
                  style: textTheme.labelSmall?.copyWith(color: nc.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: onRestore,
                  icon: const Icon(
                    PhosphorIconsRegular.arrowCounterClockwise,
                    size: 17,
                  ),
                  label: Text(l.restore, overflow: TextOverflow.ellipsis),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(foregroundColor: nc.danger),
                  icon: const Icon(PhosphorIconsRegular.x, size: 17),
                  label: Text(l.deleteForever, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
