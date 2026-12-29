import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../routes.dart';
import '../widgets/common.dart';
import '../widgets/note_actions.dart';
import '../widgets/note_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _query = TextEditingController();
  final FocusNode _focus = FocusNode();
  String? _labelId;

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool _matches(
    AppController c,
    NoteModel note,
    String query,
    String? labelId,
  ) {
    if (note.trashedAt != null) return false;
    if (labelId != null) {
      final hasLabel = c.noteLabels.any(
        (link) => link.noteId == note.id && link.labelId == labelId,
      );
      if (!hasLabel) return false;
    }
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    if (note.title.toLowerCase().contains(q)) return true;
    if (note.bodyPlain.toLowerCase().contains(q)) return true;
    for (final item in c.checklistFor(note.id)) {
      if (item.text.toLowerCase().contains(q)) return true;
    }
    for (final label in c.labelsFor(note.id)) {
      if (label.name.toLowerCase().contains(q)) return true;
    }
    for (final folder in c.folders) {
      if (folder.id == note.folderId && folder.name.toLowerCase().contains(q)) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final query = _query.text.trim();
    // Ignore a label filter that was deleted meanwhile.
    final activeLabelId = _labelId != null && c.labelById(_labelId!) != null
        ? _labelId
        : null;
    final filtering = query.isNotEmpty || activeLabelId != null;
    final results = filtering
        ? c.notes
              .where((note) => _matches(c, note, query, activeLabelId))
              .toList()
        : const <NoteModel>[];

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.searchTitle,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _query,
                  focusNode: _focus,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: l.searchHint,
                    prefixIcon: const Icon(
                      PhosphorIconsRegular.magnifyingGlass,
                      size: 20,
                    ),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: l.close,
                            onPressed: () {
                              _query.clear();
                              setState(() {});
                            },
                            icon: const Icon(PhosphorIconsRegular.x, size: 18),
                          ),
                  ),
                ),
                if (c.labels.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      children: [
                        ChoicePill(
                          label: l.searchFilterAll,
                          selected: activeLabelId == null,
                          onTap: () => setState(() => _labelId = null),
                        ),
                        for (final label in c.labels) ...[
                          const SizedBox(width: 8),
                          ChoicePill(
                            label: label.name,
                            selected: activeLabelId == label.id,
                            onTap: () => setState(
                              () => _labelId = activeLabelId == label.id
                                  ? null
                                  : label.id,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: !filtering
                ? Center(
                    child: SingleChildScrollView(
                      child: EmptyState(
                        icon: PhosphorIconsRegular.magnifyingGlass,
                        title: l.searchEmptyTitle,
                        body: l.searchEmptyBody,
                      ),
                    ),
                  )
                : results.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      child: EmptyState(
                        icon: PhosphorIconsRegular.magnifyingGlass,
                        title: l.searchNoResultTitle,
                        body: l.searchNoResultBody,
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                        child: Text(
                          l.notesCount(results.length),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: nc.muted),
                        ),
                      ),
                      Expanded(
                        child: NoteMasonryGrid(
                          notes: results,
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 140),
                          shrinkWrap: false,
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          onTapNote: (note) {
                            FocusScope.of(context).unfocus();
                            openNoteEditor(context, note.id);
                          },
                          onLongPressNote: (note) {
                            FocusScope.of(context).unfocus();
                            showNoteActionsSheet(context, note);
                          },
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
