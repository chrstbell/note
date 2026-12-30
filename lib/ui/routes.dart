import 'package:flutter/material.dart';

import 'screens/archive_screen.dart';
import 'screens/folder_screen.dart';
import 'screens/labels_screen.dart';
import 'screens/note_editor_screen.dart';
import 'screens/trash_screen.dart';
import 'screens/update_screen.dart';

Future<void> openNoteEditor(
  BuildContext context,
  String noteId, {
  bool isNew = false,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => NoteEditorScreen(noteId: noteId, isNew: isNew),
    ),
  );
}

Future<void> openFolderScreen(BuildContext context, String folderId) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => FolderScreen(folderId: folderId)),
  );
}

Future<void> openArchiveScreen(BuildContext context) {
  return Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const ArchiveScreen()));
}

Future<void> openTrashScreen(BuildContext context) {
  return Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const TrashScreen()));
}

Future<void> openLabelsScreen(BuildContext context) {
  return Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const LabelsScreen()));
}

Future<void> openUpdateScreen(BuildContext context) {
  return Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const UpdateScreen()));
}
