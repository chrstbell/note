import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import 'common.dart';

/// Warns clearly before a folder and everything inside it is removed.
Future<bool> confirmDeleteFolder(BuildContext context, FolderModel folder) {
  final c = context.read<AppController>();
  final l = context.l;
  final count = c.activeNoteCountInFolder(folder.id);
  return showConfirmDialog(
    context,
    title: l.deleteFolderTitle(folder.name),
    message: l.deleteFolderBody(count),
    confirmLabel: l.delete,
    destructive: true,
  );
}

Future<FolderModel?> showFolderEditorSheet(
  BuildContext context, {
  FolderModel? folder,
}) {
  return showAppSheet<FolderModel>(
    context,
    (_) => _FolderEditorSheet(folder: folder),
  );
}

class _FolderEditorSheet extends StatefulWidget {
  const _FolderEditorSheet({this.folder});

  final FolderModel? folder;

  @override
  State<_FolderEditorSheet> createState() => _FolderEditorSheetState();
}

class _FolderEditorSheetState extends State<_FolderEditorSheet> {
  late final TextEditingController _name;
  late String _color;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.folder?.name ?? '');
    _color = widget.folder?.color ?? 'lime';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final l = context.l;
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = l.folderNameRequired);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final c = context.read<AppController>();
    final folder = widget.folder;
    if (folder == null) {
      final created = await c.createFolder(name: name, color: _color);
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } else {
      await c.updateFolder(folder.id, name: name, color: _color);
      if (!mounted) return;
      Navigator.of(context).pop(c.folderById(folder.id));
    }
  }

  Future<void> _delete() async {
    final folder = widget.folder;
    if (folder == null) return;
    final c = context.read<AppController>();
    final latest = c.folderById(folder.id) ?? folder;
    final confirmed = await confirmDeleteFolder(context, latest);
    if (!confirmed || !mounted) return;
    await c.deleteFolder(latest.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final nc = context.nc;
    final isEditing = widget.folder != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetHeader(
          icon: PhosphorIconsRegular.folder,
          title: isEditing ? l.renameFolder : l.newFolder,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          maxLength: 60,
          onSubmitted: (_) => _save(),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          decoration: InputDecoration(
            hintText: l.folderNameLabel,
            errorText: _error,
            counterText: '',
            prefixIcon: const Icon(PhosphorIconsRegular.folderSimple, size: 20),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          l.folderColorLabel,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: nc.muted),
        ),
        const SizedBox(height: 10),
        ColorSwatchPicker(
          keys: kAccentColorKeys,
          selected: _color,
          onSelected: (key) => setState(() => _color = key),
        ),
        const SizedBox(height: 22),
        PrimaryButton(
          label: isEditing ? l.save : l.newFolder,
          busy: _saving,
          onPressed: _save,
        ),
        if (isEditing) ...[
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: _saving ? null : _delete,
            style: TextButton.styleFrom(foregroundColor: nc.danger),
            icon: const Icon(PhosphorIconsRegular.trash, size: 18),
            label: Text(l.deleteFolder),
          ),
        ],
      ],
    );
  }
}

Future<void> showFolderPickerSheet(BuildContext context, String noteId) async {
  final l = context.l;
  await showAppSheet<void>(context, (sheetContext) {
    final c = sheetContext.watch<AppController>();
    final current = c.noteById(noteId);
    if (current == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetHeader(
          icon: PhosphorIconsRegular.folderOpen,
          title: l.moveToFolder,
        ),
        const SizedBox(height: 12),
        _FolderOption(
          icon: PhosphorIconsRegular.folderDashed,
          label: l.noFolder,
          selected: current.folderId == null,
          onTap: () async {
            Navigator.of(sheetContext).pop();
            await c.moveNoteToFolder(noteId, null);
            if (context.mounted) showAppToast(context, l.folderMovedToNone);
          },
        ),
        for (final folder in c.folders)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _FolderOption(
              icon: PhosphorIconsRegular.folder,
              colorKey: folder.color,
              label: folder.name,
              selected: current.folderId == folder.id,
              onTap: () async {
                Navigator.of(sheetContext).pop();
                await c.moveNoteToFolder(noteId, folder.id);
                if (context.mounted) {
                  showAppToast(context, l.folderMoved(folder.name));
                }
              },
            ),
          ),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          onPressed: () async {
            final created = await showFolderEditorSheet(context);
            if (created == null) return;
            await c.moveNoteToFolder(noteId, created.id);
            if (sheetContext.mounted) Navigator.of(sheetContext).pop();
            if (context.mounted) {
              showAppToast(context, l.folderMoved(created.name));
            }
          },
          icon: const Icon(PhosphorIconsRegular.plus, size: 18),
          label: Text(l.newFolder),
        ),
      ],
    );
  });
}

class _FolderOption extends StatelessWidget {
  const _FolderOption({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.colorKey,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final String? colorKey;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    final fg = selected ? nc.onLime : nc.ink;
    return Material(
      color: selected ? nc.lime : nc.surfaceAlt,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              if (colorKey != null)
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: noteColorFor(
                      colorKey!,
                      Theme.of(context).brightness,
                    ),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: nc.border),
                  ),
                  child: Icon(
                    PhosphorIconsRegular.folder,
                    size: 18,
                    color: nc.ink,
                  ),
                )
              else
                IconBadge(
                  icon: icon ?? PhosphorIconsRegular.folder,
                  size: 34,
                  radius: 11,
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(color: fg, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (selected)
                Icon(PhosphorIconsFill.checkCircle, size: 22, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}
