import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../routes.dart';
import '../widgets/common.dart';
import 'home_screen.dart';
import 'reminders_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

/// Main signed-in scaffold: four tabs in a floating white pill (active tab
/// tinted sky blue) beside a round dark "new note" button, as in the
/// moodboard's bottom bar.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  Future<void> _createNote() async {
    final c = context.read<AppController>();
    final note = await c.createNote();
    if (note == null || !mounted) return;
    await openNoteEditor(context, note.id, isNew: true);
  }

  /// Acts on requests queued by notification taps or home-screen widgets
  /// (open Home, create a note, open a specific note) after the frame.
  void _handlePendingRequest(AppController c) {
    if (!c.pendingGoHome &&
        !c.pendingCreateNote &&
        c.pendingOpenNoteId == null &&
        c.pendingOpenFolderId == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (c.takePendingGoHome() && _index != 0) {
        setState(() => _index = 0);
      }
      if (c.takePendingCreateNote()) {
        unawaited(_createNote());
        c.takePendingNoteId();
        return;
      }
      final id = c.takePendingNoteId();
      if (id != null) {
        final note = c.noteById(id);
        if (note != null && note.trashedAt == null) {
          unawaited(openNoteEditor(context, id));
        }
        return;
      }
      final folderId = c.takePendingFolderId();
      if (folderId != null && c.folderById(folderId) != null) {
        unawaited(openFolderScreen(context, folderId));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    _handlePendingRequest(c);

    final pages = [
      HomeScreen(onOpenSearch: () => setState(() => _index = 1)),
      const SearchScreen(),
      const RemindersScreen(),
      const SettingsScreen(),
    ];

    void go(int index) {
      if (_index != index) setState(() => _index = index);
    }

    final plusBg = context.isDark ? nc.blue : nc.ink;
    final plusFg = context.isDark ? nc.onBlue : nc.onInk;

    return PopScope(
      // System back on a non-Home tab returns to Home instead of closing the
      // app; on Home it behaves normally.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_index != 0) setState(() => _index = 0);
      },
      child: Scaffold(
        backgroundColor: nc.canvas,
        // Let content scroll behind the floating dock. Toasts and snackbars are
        // then placed above the dock instead of covering it.
        extendBody: true,
        body: IndexedStack(index: _index, children: pages),
        bottomNavigationBar: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          // A Row keeps the dock only as tall as the pill; a Center would
          // stretch to the full Scaffold height and push floating SnackBars
          // off screen.
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 64,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: nc.surface,
                  borderRadius: BorderRadius.circular(kPillRadius),
                  border: Border.all(color: nc.border),
                  boxShadow: [
                    BoxShadow(
                      color: nc.shadow,
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _DockItem(
                          icon: PhosphorIconsRegular.house,
                          activeIcon: PhosphorIconsFill.house,
                          label: l.navHome,
                          selected: _index == 0,
                          onTap: () => go(0),
                        ),
                        _DockItem(
                          icon: PhosphorIconsRegular.magnifyingGlass,
                          activeIcon: PhosphorIconsFill.magnifyingGlass,
                          label: l.navSearch,
                          selected: _index == 1,
                          onTap: () => go(1),
                        ),
                        _DockItem(
                          icon: PhosphorIconsRegular.bell,
                          activeIcon: PhosphorIconsFill.bell,
                          label: l.navReminders,
                          selected: _index == 2,
                          badge: c.reminderDueCount > 0
                              ? c.reminderDueCount
                              : null,
                          onTap: () => go(2),
                        ),
                        _DockItem(
                          icon: PhosphorIconsRegular.gearSix,
                          activeIcon: PhosphorIconsFill.gearSix,
                          label: l.navSettings,
                          selected: _index == 3,
                          onTap: () => go(3),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Tooltip(
                message: l.newNote,
                child: Semantics(
                  button: true,
                  label: l.newNote,
                  child: Material(
                    color: plusBg,
                    shape: const CircleBorder(),
                    elevation: 3,
                    shadowColor: nc.shadow,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: _createNote,
                      child: SizedBox(
                        width: 58,
                        height: 58,
                        child: Icon(
                          PhosphorIconsRegular.plus,
                          size: 26,
                          color: plusFg,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? nc.blueSoft : Colors.transparent,
                  ),
                  child: Icon(
                    selected ? activeIcon : icon,
                    size: 21,
                    color: selected ? nc.blue : nc.muted,
                  ),
                ),
                if (badge != null)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 19,
                        minHeight: 19,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: nc.lime,
                        borderRadius: BorderRadius.circular(kPillRadius),
                        border: Border.all(color: nc.surface, width: 2),
                      ),
                      child: Text(
                        badge! > 9 ? '9+' : '$badge',
                        style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          color: Color(0xFF141B34),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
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
