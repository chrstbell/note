import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../../l10n/gen/app_localizations.dart';
import 'common.dart';
import 'folder_sheet.dart';
import 'label_sheets.dart';

String buildNoteShareText({
  required NoteModel note,
  required List<ChecklistItemModel> items,
  required AppLocalizations l,
}) {
  final buffer = StringBuffer();
  final title = note.title.trim();
  if (title.isNotEmpty) buffer.writeln(title);
  final body = note.bodyPlain.trim();
  if (body.isNotEmpty) {
    if (buffer.isNotEmpty) buffer.writeln();
    buffer.writeln(body);
  }
  final filled = items.where((item) => item.text.trim().isNotEmpty).toList();
  if (filled.isNotEmpty) {
    if (buffer.isNotEmpty) buffer.writeln();
    for (final item in filled) {
      buffer.writeln('${item.checked ? '[x]' : '[ ]'} ${item.text.trim()}');
    }
  }
  final text = buffer.toString().trim();
  return text.isEmpty ? l.untitledNote : text;
}

/// Bottom sheet with color picker and quick actions for a note.
Future<void> showNoteActionsSheet(BuildContext context, NoteModel note) async {
  final navContext = Navigator.of(context, rootNavigator: true).context;
  await showAppSheet<void>(context, (sheetContext) {
    final c = sheetContext.watch<AppController>();
    final l = sheetContext.l;
    final nc = sheetContext.nc;
    final current = c.noteById(note.id) ?? note;
    final labelCount = c.labelsFor(current.id).length;
    final folder = c.folderById(current.folderId);

    void closeSheet() {
      if (Navigator.of(sheetContext).canPop()) Navigator.of(sheetContext).pop();
    }

    Future<void> trashWithUndo() async {
      closeSheet();
      await c.trashNote(current.id);
      if (!navContext.mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(navContext);
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l.noteTrashed),
            action: SnackBarAction(
              label: l.undo,
              onPressed: () {
                unawaited(c.restoreNote(current.id));
              },
            ),
          ),
        );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                current.title.trim().isEmpty ? l.untitledNote : current.title,
                style: Theme.of(sheetContext).textTheme.titleLarge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              tooltip: l.close,
              onPressed: closeSheet,
              icon: const Icon(PhosphorIconsRegular.x),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          l.noteColor,
          style: Theme.of(sheetContext).textTheme.labelMedium
              ?.copyWith(color: nc.muted),
        ),
        const SizedBox(height: 8),
        ColorSwatchPicker(
          keys: kColorKeys,
          selected: current.color,
          onSelected: (key) => c.setNoteColor(current.id, key),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: nc.surfaceAlt,
            borderRadius: BorderRadius.circular(20),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _ActionTile(
                icon: current.pinned
                    ? PhosphorIconsRegular.pushPinSlash
                    : PhosphorIconsRegular.pushPin,
                label: current.pinned ? l.unpinNote : l.pinNote,
                onTap: () {
                  closeSheet();
                  unawaited(c.togglePin(current.id));
                },
              ),
              const Divider(height: 1, indent: 58),
              _ActionTile(
                icon: PhosphorIconsRegular.tag,
                label: l.changeLabel,
                trailing: labelCount == 0
                    ? null
                    : Text(
                        '$labelCount',
                        style: Theme.of(sheetContext).textTheme.labelMedium
                            ?.copyWith(color: nc.muted),
                      ),
                onTap: () {
                  closeSheet();
                  showLabelPickerSheet(navContext, current.id);
                },
              ),
              const Divider(height: 1, indent: 58),
              _ActionTile(
                icon: PhosphorIconsRegular.folderSimple,
                label: l.moveToFolder,
                trailing: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 120),
                  child: Text(
                    folder?.name ?? l.noFolder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(sheetContext).textTheme.labelMedium
                        ?.copyWith(color: nc.muted),
                  ),
                ),
                onTap: () {
                  closeSheet();
                  showFolderPickerSheet(navContext, current.id);
                },
              ),
              const Divider(height: 1, indent: 58),
              _ActionTile(
                icon: current.archived
                    ? PhosphorIconsRegular.archive
                    : PhosphorIconsRegular.archive,
                label: current.archived ? l.unarchiveNote : l.archiveNote,
                onTap: () async {
                  final archiving = !current.archived;
                  closeSheet();
                  await c.toggleArchive(current.id);
                  if (navContext.mounted) {
                    showAppToast(
                      navContext,
                      archiving ? l.noteArchived : l.noteUnarchived,
                    );
                  }
                },
              ),
              const Divider(height: 1, indent: 58),
              _ActionTile(
                icon: PhosphorIconsRegular.shareNetwork,
                label: l.shareNote,
                onTap: () async {
                  closeSheet();
                  final text = buildNoteShareText(
                    note: current,
                    items: c.checklistFor(current.id),
                    l: l,
                  );
                  final subject = current.title.trim().isEmpty
                      ? l.untitledNote
                      : current.title.trim();
                  try {
                    await SharePlus.instance.share(
                      ShareParams(text: text, subject: subject),
                    );
                  } catch (_) {
                    // Sharing can be unavailable on some devices; ignore.
                  }
                },
              ),
              const Divider(height: 1, indent: 58),
              _ActionTile(
                icon: PhosphorIconsRegular.trash,
                label: l.deleteNote,
                color: nc.danger,
                onTap: trashWithUndo,
              ),
            ],
          ),
        ),
      ],
    );
  });
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    final fg = color ?? nc.ink;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 20, color: fg),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(color: fg, fontWeight: FontWeight.w600),
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}
