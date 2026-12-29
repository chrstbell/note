import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:image_picker/image_picker.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/recurrence.dart';
import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';
import '../widgets/folder_sheet.dart';
import '../widgets/label_sheets.dart';
import '../widgets/note_actions.dart';
import '../widgets/reminder_sheet.dart';

/// Auto-saving editor: title, checklist, rich text (Quill), images and
/// reminder/actions entry points.
class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({super.key, required this.noteId});

  final String noteId;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen>
    with WidgetsBindingObserver {
  late final AppController _controller;
  final TextEditingController _title = TextEditingController();
  final FocusNode _editorFocus = FocusNode();
  final ImagePicker _picker = ImagePicker();

  late quill.QuillController _quill;
  Timer? _saveTimer;
  bool _loaded = false;
  bool _popped = false;
  String _lastTitle = '';
  String _lastDelta = '';
  String _lastPlain = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = context.read<AppController>();
    final note = _controller.noteById(widget.noteId);
    final doc = _documentFromDelta(note?.bodyDelta);
    _quill = quill.QuillController(
      document: doc,
      selection: const TextSelection.collapsed(offset: 0),
    );
    _title.text = note?.title ?? '';
    _lastTitle = _title.text.trim();
    _lastDelta = jsonEncode(doc.toDelta().toJson());
    _lastPlain = _plainFromDocument(doc);
    _loaded = note != null;
    _title.addListener(_onChanged);
    _quill.addListener(_onChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveTimer?.cancel();
    _flushSave();
    _title.dispose();
    _quill.dispose();
    _editorFocus.dispose();
    super.dispose();
  }

  /// Selects the whole body text (the dark "Select all" pill of the editor).
  void _selectAll() {
    final end = _quill.document.length - 1;
    _editorFocus.requestFocus();
    if (end <= 0) return;
    _quill.updateSelection(
      TextSelection(baseOffset: 0, extentOffset: end),
      quill.ChangeSource.local,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _saveTimer?.cancel();
      _flushSave();
    }
  }

  static quill.Document _documentFromDelta(String? deltaJson) {
    if (deltaJson == null || deltaJson.isEmpty) return quill.Document();
    try {
      final decoded = jsonDecode(deltaJson);
      if (decoded is List && decoded.isNotEmpty) {
        return quill.Document.fromJson(decoded);
      }
    } catch (_) {
      // Fall through to an empty document.
    }
    return quill.Document();
  }

  static String _plainFromDocument(quill.Document doc) =>
      doc.toPlainText().replaceFirst(RegExp(r'\n+$'), '');

  void _onChanged() {
    if (!_loaded) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 450), _flushSave);
  }

  void _flushSave() {
    if (!_loaded) return;
    final title = _title.text.trim();
    final delta = jsonEncode(_quill.document.toDelta().toJson());
    final plain = _plainFromDocument(_quill.document);
    if (title == _lastTitle && delta == _lastDelta && plain == _lastPlain) {
      return;
    }
    _lastTitle = title;
    _lastDelta = delta;
    _lastPlain = plain;
    unawaited(
      _controller.saveNoteContent(
        widget.noteId,
        title: title,
        bodyDelta: delta,
        bodyPlain: plain,
      ),
    );
  }

  quill.DefaultStyles _quillStyles(BuildContext context) {
    final nc = context.nc;
    final base = quill.DefaultStyles.getInstance(context);
    final paragraph = base.paragraph;
    final h1 = base.h1;
    final h2 = base.h2;
    return base.merge(
      quill.DefaultStyles(
        paragraph: paragraph?.copyWith(
          style: paragraph.style.copyWith(
            fontFamily: 'PlusJakartaSans',
            fontSize: 16,
            fontWeight: FontWeight.w400,
            height: 1.55,
            color: nc.ink,
          ),
          verticalSpacing: const quill.VerticalSpacing(4, 4),
        ),
        h1: h1?.copyWith(
          style: h1.style.copyWith(
            fontFamily: 'PlusJakartaSans',
            fontSize: 26,
            height: 1.25,
            fontWeight: FontWeight.w800,
            color: nc.ink,
          ),
          verticalSpacing: const quill.VerticalSpacing(10, 4),
        ),
        h2: h2?.copyWith(
          style: h2.style.copyWith(
            fontFamily: 'PlusJakartaSans',
            fontSize: 21,
            height: 1.3,
            fontWeight: FontWeight.w700,
            color: nc.ink,
          ),
          verticalSpacing: const quill.VerticalSpacing(8, 4),
        ),
      ),
    );
  }

  Future<void> _editLink() async {
    final l = context.l;
    final attrs = _quill.getSelectionStyle().attributes;
    final current = attrs[quill.Attribute.link.key]?.value as String?;
    final selection = _quill.selection;
    final collapsed = selection.isCollapsed;
    if (collapsed && (current == null || current.isEmpty)) {
      showAppToast(context, l.linkNeedsSelection);
      return;
    }
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _LinkDialog(initial: current ?? ''),
    );
    if (result == null) return;
    if (result.isEmpty) {
      _quill.formatSelection(quill.Attribute.clone(quill.Attribute.link, null));
    } else {
      _quill.formatSelection(quill.LinkAttribute(result));
    }
  }

  Future<void> _pickImage() async {
    final l = context.l;
    final source = await showAppSheet<ImageSource>(context, (sheetContext) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(
            icon: PhosphorIconsRegular.image,
            title: l.imageSourceTitle,
          ),
          const SizedBox(height: 12),
          _ImageSourceTile(
            icon: PhosphorIconsRegular.imageSquare,
            label: l.imageFromGallery,
            onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
          ),
          const SizedBox(height: 8),
          _ImageSourceTile(
            icon: PhosphorIconsRegular.camera,
            label: l.imageFromCamera,
            onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
          ),
          const SizedBox(height: 4),
        ],
      );
    });
    if (source == null || !mounted) return;
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final added = await _controller.addImage(widget.noteId, picked);
      if (added == null && mounted) {
        showAppToast(context, l.imagePickError, danger: true);
      }
    } catch (_) {
      if (mounted) showAppToast(context, l.imagePickError, danger: true);
    }
  }

  Future<void> _confirmRemoveImage(NoteImageModel image) async {
    final l = context.l;
    final confirmed = await showConfirmDialog(
      context,
      title: l.removeImage,
      message: l.removeImageBody,
      confirmLabel: l.remove,
      destructive: true,
    );
    if (!confirmed) return;
    await _controller.removeImage(image.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final note = c.noteById(widget.noteId);

    if (note == null || note.trashedAt != null) {
      if (!_popped) {
        _popped = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final nav = Navigator.of(context);
          if (nav.canPop()) nav.pop();
        });
      }
      return Scaffold(
        backgroundColor: nc.canvas,
        body: const SizedBox.shrink(),
      );
    }

    final bg = note.color == 'default'
        ? nc.canvas
        : context.noteColor(note.color);
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);
    final folder = c.folderById(note.folderId);
    final labels = c.labelsFor(note.id);
    final images = c.imagesFor(note.id);
    final hasReminder = note.reminderEnabled && note.hasReminderSettings;
    final reminderDue = isReminderDue(note, DateTime.now());

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leadingWidth: 118,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
            child: Tooltip(
              message: l.backTooltip,
              child: Semantics(
                button: true,
                label: l.backTooltip,
                child: Material(
                  color: nc.surface,
                  shape: StadiumBorder(side: BorderSide(color: nc.border)),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: SizedBox(
                      height: 44,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(9, 0, 15, 0),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              PhosphorIconsRegular.caretLeft,
                              size: 16,
                              color: nc.ink,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              l.back,
                              style: textTheme.labelLarge?.copyWith(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: nc.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        actions: [
          CircleIconButton(
            icon: hasReminder
                ? PhosphorIconsFill.bell
                : PhosphorIconsRegular.bell,
            tooltip: hasReminder ? l.editReminder : l.addReminder,
            onTap: () => showReminderSheet(context, widget.noteId),
            size: 44,
            showBadge: reminderDue,
          ),
          const SizedBox(width: 8),
          CircleIconButton(
            icon: note.pinned
                ? PhosphorIconsFill.pushPin
                : PhosphorIconsRegular.pushPin,
            tooltip: note.pinned ? l.unpinNote : l.pinNote,
            onTap: () => c.togglePin(note.id),
            size: 44,
          ),
          const SizedBox(width: 8),
          CircleIconButton(
            icon: PhosphorIconsRegular.dotsThree,
            tooltip: l.moreActions,
            onTap: () => showNoteActionsSheet(context, note),
            size: 44,
          ),
          const SizedBox(width: 14),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 28),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _title,
                      style: textTheme.headlineMedium?.copyWith(
                        fontSize: 31,
                        fontWeight: FontWeight.w800,
                        color: nc.ink,
                        height: 1.2,
                        letterSpacing: -0.6,
                      ),
                      maxLines: null,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        hintText: l.titleHint,
                        hintStyle: textTheme.headlineMedium?.copyWith(
                          fontSize: 31,
                          fontWeight: FontWeight.w800,
                          color: nc.muted.withValues(alpha: 0.55),
                          height: 1.2,
                          letterSpacing: -0.6,
                        ),
                        filled: false,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Date + dark "Select all" pill, as under the title in the
                    // reference editor.
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            formatFullDate(
                              DateTime.fromMillisecondsSinceEpoch(
                                note.createdAt,
                              ),
                              locale,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: nc.ink.withValues(alpha: 0.62),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Tooltip(
                          message: l.selectAll,
                          child: Semantics(
                            button: true,
                            label: l.selectAll,
                            child: Material(
                              color: nc.ink,
                              borderRadius: BorderRadius.circular(kPillRadius),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: _selectAll,
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    12,
                                    8,
                                    9,
                                    8,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        l.selectAll,
                                        style: textTheme.labelSmall?.copyWith(
                                          color: nc.canvas,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Icon(
                                        PhosphorIconsRegular.caretRight,
                                        size: 13,
                                        color: nc.canvas,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    quill.QuillEditor.basic(
                      controller: _quill,
                      focusNode: _editorFocus,
                      config: quill.QuillEditorConfig(
                        scrollable: false,
                        expands: false,
                        padding: EdgeInsets.zero,
                        placeholder: l.editorBodyHint,
                        autoFocus: false,
                        customStyles: _quillStyles(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _ChecklistSection(noteId: note.id),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MetaPill(
                          icon: folder == null
                              ? PhosphorIconsRegular.folderDashed
                              : null,
                          dotColor: folder == null
                              ? null
                              : accentColorFor(folder.color),
                          label: folder?.name ?? l.noFolder,
                          onTap: () => showFolderPickerSheet(context, note.id),
                        ),
                        for (final label in labels)
                          _MetaPill(
                            dotColor: accentColorFor(label.color),
                            label: label.name,
                            onTap: () => showLabelPickerSheet(context, note.id),
                          ),
                        _MetaPill(
                          icon: PhosphorIconsRegular.tag,
                          label: l.changeLabel,
                          onTap: () => showLabelPickerSheet(context, note.id),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (images.isNotEmpty) ...[
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final image in images)
                            SizedBox(
                              width: 104,
                              height: 104,
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: NoteImageView(
                                      key: ValueKey('img_${image.id}'),
                                      image: image,
                                      width: 104,
                                      height: 104,
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                  ),
                                  Positioned(
                                    top: 5,
                                    right: 5,
                                    child: Semantics(
                                      button: true,
                                      label: l.removeImage,
                                      child: Material(
                                        color: Colors.black.withValues(
                                          alpha: 0.55,
                                        ),
                                        shape: const CircleBorder(),
                                        clipBehavior: Clip.antiAlias,
                                        child: InkWell(
                                          onTap: () =>
                                              _confirmRemoveImage(image),
                                          child: const Padding(
                                            padding: EdgeInsets.all(5),
                                            child: Icon(
                                              PhosphorIconsRegular.x,
                                              size: 14,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Material(
                        color: nc.ink.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(kPillRadius),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: _pickImage,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  PhosphorIconsRegular.image,
                                  size: 18,
                                  color: nc.ink,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  l.addImage,
                                  style: textTheme.labelMedium?.copyWith(
                                    color: nc.ink,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _TextFormatPanel(controller: _quill, onLink: _editLink),
          ],
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.label,
    required this.onTap,
    this.icon,
    this.dotColor,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return Material(
      color: context.isDark ? nc.surface : nc.surface.withValues(alpha: 0.72),
      borderRadius: BorderRadius.circular(kPillRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dotColor != null) ...[
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                ],
                if (icon != null) ...[
                  Icon(icon, size: 16, color: nc.ink),
                  const SizedBox(width: 6),
                ],
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 160),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: nc.ink),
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

class _ImageSourceTile extends StatelessWidget {
  const _ImageSourceTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return Material(
      color: nc.surfaceAlt,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              IconBadge(icon: icon, size: 38, radius: 12),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Icon(PhosphorIconsRegular.caretRight, size: 16, color: nc.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChecklistSection extends StatelessWidget {
  const _ChecklistSection({required this.noteId});

  final String noteId;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final textTheme = Theme.of(context).textTheme;
    final nc = context.nc;
    final items = c.checklistFor(noteId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++)
          _ChecklistRow(
            key: ValueKey('check_${items[i].id}'),
            item: items[i],
            autofocus: items[i].text.isEmpty && i == items.length - 1,
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => c.addChecklistItem(noteId),
            style: TextButton.styleFrom(
              foregroundColor: nc.ink,
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            icon: const Icon(PhosphorIconsRegular.plus, size: 18),
            label: Text(
              l.addChecklistItem,
              style: textTheme.labelMedium?.copyWith(color: nc.ink),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChecklistRow extends StatefulWidget {
  const _ChecklistRow({super.key, required this.item, this.autofocus = false});

  final ChecklistItemModel item;
  final bool autofocus;

  @override
  State<_ChecklistRow> createState() => _ChecklistRowState();
}

class _ChecklistRowState extends State<_ChecklistRow> {
  late final AppController _controller;
  late final TextEditingController _text;
  final FocusNode _focus = FocusNode();
  Timer? _debounce;
  String _pending = '';
  bool _hasPending = false;

  @override
  void initState() {
    super.initState();
    _controller = context.read<AppController>();
    _text = TextEditingController(text: widget.item.text);
  }

  @override
  void didUpdateWidget(covariant _ChecklistRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Keep external updates (e.g. sync from another device) unless the user
    // is typing right now.
    if (!_focus.hasFocus && !_hasPending && widget.item.text != _text.text) {
      _text.text = widget.item.text;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    if (_hasPending) {
      final text = _pending;
      _hasPending = false;
      unawaited(_controller.updateChecklistItem(widget.item.id, text: text));
    }
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _pending = value;
    _hasPending = true;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!_hasPending) return;
      final text = _pending;
      _hasPending = false;
      _controller.updateChecklistItem(widget.item.id, text: text);
    });
  }

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    final l = context.l;
    final textTheme = Theme.of(context).textTheme;
    final checked = widget.item.checked;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Semantics(
          button: true,
          checked: checked,
          label: l.checklistItemHint,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _controller.updateChecklistItem(
              widget.item.id,
              checked: !checked,
            ),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: checked ? nc.lime : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: checked ? nc.ink : nc.muted,
                      width: 1.8,
                    ),
                  ),
                  child: checked
                      ? Icon(
                          PhosphorIconsRegular.check,
                          size: 16,
                          color: nc.onLime,
                        )
                      : null,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: TextField(
            controller: _text,
            focusNode: _focus,
            autofocus: widget.autofocus,
            style: textTheme.bodyLarge?.copyWith(
              color: checked ? nc.muted : nc.ink,
              decoration: checked ? TextDecoration.lineThrough : null,
              decorationColor: nc.muted,
            ),
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onChanged: _onChanged,
            decoration: InputDecoration(
              hintText: l.checklistItemHint,
              hintStyle: textTheme.bodyLarge?.copyWith(
                color: nc.muted.withValues(alpha: 0.7),
              ),
              filled: false,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
        ),
        IconButton(
          tooltip: l.removeChecklistItem,
          onPressed: () {
            _hasPending = false;
            _debounce?.cancel();
            _controller.deleteChecklistItem(widget.item.id);
          },
          icon: Icon(PhosphorIconsRegular.x, size: 18, color: nc.muted),
        ),
      ],
    );
  }
}

/// Dark bottom "Text format" panel of the editor, matching the reference:
/// colour swatches, a toolbar with the active tool tinted lime and an
/// alignment row.
class _TextFormatPanel extends StatelessWidget {
  const _TextFormatPanel({required this.controller, required this.onLink});

  final quill.QuillController controller;
  final VoidCallback onLink;

  static const _panel = Color(0xFF101A33);
  static const _bar = Color(0xFF1C2B4A);
  static const _panelInk = Color(0xFFF2F6FF);
  static const _accent = Color(0xFF5BB3F5);

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final swatches = <(String?, Color, String)>[
      (null, const Color(0xFF243352), l.colorDefault),
      ('#5B8DEF', const Color(0xFF5B8DEF), l.colorBlue),
      ('#2EC4C7', const Color(0xFF2EC4C7), l.colorCyan),
      ('#C6F16D', const Color(0xFFC6F16D), l.colorLime),
      ('#F28CB1', const Color(0xFFF28CB1), l.colorPink),
      ('#7BD88F', const Color(0xFF7BD88F), l.colorGreen),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final attrs = controller.getSelectionStyle().attributes;
          bool has(quill.Attribute<Object?> attr) =>
              attrs.containsKey(attr.key);
          void toggle(quill.Attribute<Object?> attr, bool active) {
            controller.formatSelection(
              active ? quill.Attribute.clone(attr, null) : attr,
            );
          }

          void setAlign(quill.Attribute<String?> attr, bool active) {
            controller.formatSelection(
              active ? quill.Attribute.clone(attr, null) : attr,
            );
          }

          final bold = has(quill.Attribute.bold);
          final italic = has(quill.Attribute.italic);
          final underline = has(quill.Attribute.underline);
          final strike = has(quill.Attribute.strikeThrough);
          final h1 = attrs[quill.Attribute.h1.key]?.value == 1;
          final h2 = attrs[quill.Attribute.h2.key]?.value == 2;
          final bullet = attrs[quill.Attribute.ul.key]?.value == 'bullet';
          final ordered = attrs[quill.Attribute.ol.key]?.value == 'ordered';
          final link = has(quill.Attribute.link);
          final currentColor =
              (attrs[quill.Attribute.color.key]?.value as String?)
                  ?.toUpperCase();
          final align = attrs[quill.Attribute.align.key]?.value;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.24),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 9),
              Text(
                l.textFormat,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  color: _panelInk,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.1,
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                child: Row(
                  children: [
                    for (final (hex, color, label) in swatches) ...[
                      _ColorSwatch(
                        color: color,
                        label: label,
                        checkColor: hex == null
                            ? _TextFormatPanel._accent
                            : _TextFormatPanel._panel,
                        selected: hex == null
                            ? (currentColor == null || currentColor.isEmpty)
                            : currentColor == hex.toUpperCase(),
                        onTap: () {
                          if (hex == null) {
                            controller.formatSelection(
                              const quill.ColorAttribute(null),
                            );
                          } else {
                            controller.formatSelection(
                              quill.ColorAttribute(hex),
                            );
                          }
                        },
                      ),
                      const SizedBox(width: 10),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _bar,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FmtButton(
                        icon: PhosphorIconsRegular.textB,
                        tooltip: l.formatBold,
                        active: bold,
                        onTap: () => toggle(quill.Attribute.bold, bold),
                      ),
                      _FmtButton(
                        icon: PhosphorIconsRegular.textItalic,
                        tooltip: l.formatItalic,
                        active: italic,
                        onTap: () => toggle(quill.Attribute.italic, italic),
                      ),
                      _FmtButton(
                        icon: PhosphorIconsRegular.textUnderline,
                        tooltip: l.formatUnderline,
                        active: underline,
                        onTap: () =>
                            toggle(quill.Attribute.underline, underline),
                      ),
                      _FmtButton(
                        icon: PhosphorIconsRegular.textStrikethrough,
                        tooltip: l.formatStrike,
                        active: strike,
                        onTap: () =>
                            toggle(quill.Attribute.strikeThrough, strike),
                      ),
                      const _ToolbarDivider(),
                      _FmtButton(
                        icon: PhosphorIconsRegular.textHOne,
                        tooltip: l.formatH1,
                        active: h1,
                        onTap: () {
                          if (h1) {
                            controller.formatSelection(
                              quill.Attribute.clone(quill.Attribute.h1, null),
                            );
                          } else {
                            controller.formatSelection(quill.Attribute.h1);
                          }
                        },
                      ),
                      _FmtButton(
                        icon: PhosphorIconsRegular.textHTwo,
                        tooltip: l.formatH2,
                        active: h2,
                        onTap: () {
                          if (h2) {
                            controller.formatSelection(
                              quill.Attribute.clone(quill.Attribute.h2, null),
                            );
                          } else {
                            controller.formatSelection(quill.Attribute.h2);
                          }
                        },
                      ),
                      const _ToolbarDivider(),
                      _FmtButton(
                        icon: PhosphorIconsRegular.listBullets,
                        tooltip: l.formatBullet,
                        active: bullet,
                        onTap: () => toggle(quill.Attribute.ul, bullet),
                      ),
                      _FmtButton(
                        icon: PhosphorIconsRegular.listNumbers,
                        tooltip: l.formatNumber,
                        active: ordered,
                        onTap: () => toggle(quill.Attribute.ol, ordered),
                      ),
                      _FmtButton(
                        icon: PhosphorIconsRegular.linkSimple,
                        tooltip: l.formatLink,
                        active: link,
                        onTap: onLink,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _AlignButton(
                      icon: PhosphorIconsRegular.textAlignLeft,
                      tooltip: l.alignLeft,
                      active: align == 'left' || align == null,
                      onTap: () => setAlign(
                        quill.Attribute.leftAlignment,
                        align == 'left' || align == null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _AlignButton(
                      icon: PhosphorIconsRegular.textAlignCenter,
                      tooltip: l.alignCenter,
                      active: align == 'center',
                      onTap: () => setAlign(
                        quill.Attribute.centerAlignment,
                        align == 'center',
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _AlignButton(
                      icon: PhosphorIconsRegular.textAlignRight,
                      tooltip: l.alignRight,
                      active: align == 'right',
                      onTap: () => setAlign(
                        quill.Attribute.rightAlignment,
                        align == 'right',
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _AlignButton(
                      icon: PhosphorIconsRegular.textAlignJustify,
                      tooltip: l.alignJustify,
                      active: align == 'justify',
                      onTap: () => setAlign(
                        quill.Attribute.justifyAlignment,
                        align == 'justify',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.color,
    required this.label,
    required this.checkColor,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String label;
  final Color checkColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: color,
          shape: CircleBorder(
            side: BorderSide(
              color: selected
                  ? _TextFormatPanel._accent
                  : Colors.white.withValues(alpha: 0.28),
              width: selected ? 2 : 1.2,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 34,
              height: 34,
              child: selected
                  ? Icon(
                      PhosphorIconsRegular.check,
                      size: 17,
                      color: checkColor,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _AlignButton extends StatelessWidget {
  const _AlignButton({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        selected: active,
        label: tooltip,
        child: Material(
          color: active
              ? _TextFormatPanel._accent.withValues(alpha: 0.22)
              : _TextFormatPanel._bar,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 38,
              child: Icon(
                icon,
                size: 19,
                color: active ? _TextFormatPanel._accent : Colors.white70,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolbarDivider extends StatelessWidget {
  const _ToolbarDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      color: Colors.white.withValues(alpha: 0.14),
    );
  }
}

class _FmtButton extends StatelessWidget {
  const _FmtButton({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          selected: active,
          label: tooltip,
          child: Material(
            color: active ? _TextFormatPanel._accent : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  icon,
                  size: 20,
                  color: active ? _TextFormatPanel._panel : Colors.white70,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LinkDialog extends StatefulWidget {
  const _LinkDialog({required this.initial});

  final String initial;

  @override
  State<_LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState extends State<_LinkDialog> {
  late final TextEditingController _url;
  String? _error;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  void _submit() {
    final l = context.l;
    var value = _url.text.trim();
    if (value.isEmpty) {
      Navigator.of(context).pop('');
      return;
    }
    if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*:').hasMatch(value)) {
      value = 'https://$value';
    }
    final uri = Uri.tryParse(value);
    final scheme = uri?.scheme.toLowerCase() ?? '';
    final valid =
        uri != null &&
        const ['http', 'https', 'mailto', 'tel'].contains(scheme) &&
        (scheme == 'mailto' || scheme == 'tel'
            ? uri.path.isNotEmpty || value.length > scheme.length + 1
            : uri.host.contains('.'));
    if (!valid) {
      setState(() => _error = l.linkInvalid);
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text(l.linkDialogTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _url,
            autofocus: true,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              hintText: l.linkHint,
              errorText: _error,
              prefixIcon: const Icon(PhosphorIconsRegular.linkSimple, size: 20),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l.linkDialogHint,
            style: textTheme.bodySmall?.copyWith(color: nc.muted),
          ),
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l.cancel),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(onPressed: _submit, child: Text(l.save)),
            ),
          ],
        ),
      ],
    );
  }
}
