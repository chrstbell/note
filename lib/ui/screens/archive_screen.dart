import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../widgets/common.dart';
import '../widgets/note_card.dart';
import '../widgets/note_actions.dart';
import '../routes.dart';

class ArchiveScreen extends StatelessWidget {
  const ArchiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final notes = c.archivedNotes;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.archiveTitle),
        leading: IconButton(
          tooltip: l.backTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(PhosphorIconsRegular.arrowLeft),
        ),
      ),
      body: notes.isEmpty
          ? Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  icon: PhosphorIconsRegular.archive,
                  title: l.archiveEmptyTitle,
                  body: l.archiveEmptyBody,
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
