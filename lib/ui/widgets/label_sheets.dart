import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import 'common.dart';

Future<LabelModel?> showLabelEditorSheet(
  BuildContext context, {
  LabelModel? label,
}) {
  return showAppSheet<LabelModel>(
    context,
    (_) => _LabelEditorSheet(label: label),
  );
}

class _LabelEditorSheet extends StatefulWidget {
  const _LabelEditorSheet({this.label});

  final LabelModel? label;

  @override
  State<_LabelEditorSheet> createState() => _LabelEditorSheetState();
}

class _LabelEditorSheetState extends State<_LabelEditorSheet> {
  late final TextEditingController _name;
  late String _color;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.label?.name ?? '');
    _color = widget.label?.color ?? 'lime';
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
      setState(() => _error = l.labelNameRequired);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final c = context.read<AppController>();
    final label = widget.label;
    if (label == null) {
      final created = await c.createLabel(name: name, color: _color);
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } else {
      await c.updateLabel(label.id, name: name, color: _color);
      if (!mounted) return;
      Navigator.of(context).pop(c.labelById(label.id));
    }
  }

  Future<void> _delete() async {
    final label = widget.label;
    if (label == null) return;
    final l = context.l;
    final c = context.read<AppController>();
    final confirmed = await showConfirmDialog(
      context,
      title: l.deleteLabelTitle(label.name),
      message: l.deleteLabelBody,
      confirmLabel: l.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await c.deleteLabel(label.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final nc = context.nc;
    final isEditing = widget.label != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetHeader(
          icon: PhosphorIconsRegular.tag,
          title: isEditing ? l.editLabel : l.newLabel,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          maxLength: 40,
          onSubmitted: (_) => _save(),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          decoration: InputDecoration(
            hintText: l.labelNameHint,
            errorText: _error,
            counterText: '',
            prefixIcon: const Icon(PhosphorIconsRegular.tag, size: 20),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          l.labelColorLabel,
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
          label: isEditing ? l.save : l.createLabel,
          busy: _saving,
          onPressed: _save,
        ),
        if (isEditing) ...[
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: _saving ? null : _delete,
            style: TextButton.styleFrom(foregroundColor: nc.danger),
            icon: const Icon(PhosphorIconsRegular.trash, size: 18),
            label: Text(l.delete),
          ),
        ],
      ],
    );
  }
}

Future<void> showLabelPickerSheet(BuildContext context, String noteId) async {
  final l = context.l;
  await showAppSheet<void>(context, (sheetContext) {
    final c = sheetContext.watch<AppController>();
    final nc = sheetContext.nc;
    final assigned = c.labelsFor(noteId).map((label) => label.id).toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetHeader(icon: PhosphorIconsRegular.tag, title: l.labelsTitle),
        const SizedBox(height: 12),
        if (c.labels.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              children: [
                Text(
                  l.noLabelsTitle,
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  l.noLabelsBody,
                  style: Theme.of(sheetContext).textTheme.bodySmall
                      ?.copyWith(color: nc.muted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        for (final label in c.labels)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: assigned.contains(label.id)
                  ? chipColorForLabel(label.color, sheetContext.isDark)
                  : nc.surfaceAlt,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => c.toggleNoteLabel(noteId, label.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      ColorDot(colorKey: label.color, size: 12),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          label.name,
                          style: Theme.of(sheetContext).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(
                        assigned.contains(label.id)
                            ? PhosphorIconsFill.checkCircle
                            : PhosphorIconsRegular.circle,
                        size: 22,
                        color: assigned.contains(label.id) ? nc.ink : nc.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          onPressed: () async {
            final created = await showLabelEditorSheet(context);
            if (created == null) return;
            await c.toggleNoteLabel(noteId, created.id);
          },
          icon: const Icon(PhosphorIconsRegular.plus, size: 18),
          label: Text(l.newLabel),
        ),
      ],
    );
  });
}
