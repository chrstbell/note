import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../routes.dart';
import '../widgets/common.dart';
import '../widgets/folder_sheet.dart';
import '../widgets/note_actions.dart';
import '../widgets/note_card.dart';

class FolderScreen extends StatelessWidget {
  const FolderScreen({super.key, required this.folderId});

  final String folderId;

  Future<void> _createNote(BuildContext context) async {
    final c = context.read<AppController>();
    final note = await c.createNote(folderId: folderId);
    if (note == null || !context.mounted) return;
    await openNoteEditor(context, note.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final folder = c.folderById(folderId);

    if (folder == null) {
      // Folder was deleted (possibly from another device or via the sheet).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      });
      return Scaffold(
        backgroundColor: nc.canvas,
        body: const SizedBox.shrink(),
      );
    }

    final notes = c.notesInFolder(folderId);
    final accent = accentColorFor(folder.color);
    final surface = noteColorFor(folder.color, Theme.of(context).brightness);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l.backTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(PhosphorIconsRegular.arrowLeft),
        ),
        actions: [
          IconButton(
            tooltip: l.renameFolder,
            onPressed: () => showFolderEditorSheet(context, folder: folder),
            icon: const Icon(PhosphorIconsRegular.pencilSimple),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l.newNote,
        onPressed: () => _createNote(context),
        backgroundColor: nc.lime,
        foregroundColor: nc.onLime,
        child: const Icon(PhosphorIconsRegular.plus, size: 28),
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            sliver: SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(28),
                  border: folder.color == 'default'
                      ? Border.all(color: nc.border)
                      : null,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: surface.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        PhosphorIconsRegular.folderOpen,
                        size: 28,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            folder.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l.folderNoteCount(notes.length),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: nc.ink.withValues(alpha: 0.65),
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (notes.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: EmptyState(
                  icon: PhosphorIconsRegular.notePencil,
                  title: l.emptyFolderTitle,
                  body: l.emptyFolderBody,
                  action: FilledButton.icon(
                    onPressed: () => _createNote(context),
                    icon: const Icon(PhosphorIconsRegular.plus, size: 18),
                    label: Text(l.newNote),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
              sliver: SliverToBoxAdapter(
                child: NoteMasonryGrid(
                  notes: notes,
                  onTapNote: (NoteModel note) =>
                      openNoteEditor(context, note.id),
                  onLongPressNote: (note) =>
                      showNoteActionsSheet(context, note),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
