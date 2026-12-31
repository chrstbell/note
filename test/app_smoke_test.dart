import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart'
    show FlutterQuillLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:note/core/format.dart';
import 'package:note/core/recurrence.dart';
import 'package:note/core/theme.dart';
import 'package:note/data/app_controller.dart';
import 'package:note/data/database.dart';
import 'package:note/data/models.dart';
import 'package:note/l10n/gen/app_localizations.dart';
import 'package:note/services/auth_service.dart';
import 'package:note/services/home_widget_service.dart';
import 'package:note/services/notification_service.dart';
import 'package:note/services/sync_service.dart';
import 'package:note/services/update_service.dart';
import 'package:note/ui/screens/archive_screen.dart';
import 'package:note/ui/screens/folder_screen.dart';
import 'package:note/ui/screens/labels_screen.dart';
import 'package:note/ui/screens/note_editor_screen.dart';
import 'package:note/ui/screens/settings_screen.dart';
import 'package:note/ui/screens/shell.dart';
import 'package:note/ui/screens/trash_screen.dart';
import 'package:note/ui/screens/update_screen.dart';
import 'package:note/ui/widgets/note_card.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthClientOptions, SupabaseClient;

/// Wraps [home] with the app's theme, localizations and controller.
Widget _app(AppController controller, Widget home, {ThemeData? theme}) {
  return ChangeNotifierProvider<AppController>.value(
    value: controller,
    child: MaterialApp(
      theme: theme ?? buildAppTheme(Brightness.light),
      locale: const Locale('en'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        FlutterQuillLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('id')],
      home: home,
    ),
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    // Runs SQLite in the test isolate so widget tests do not depend on real
    // isolate scheduling while time is faked by the tester.
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  testWidgets('shell renders data and walks through the main tabs and editor', (
    tester,
  ) async {
    // A phone-sized viewport (about 432 x 936 logical pixels).
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    final controller = AppController(
      db: db,
      auth: AuthService(),
      notifications: NotificationService(prefs),
      prefs: prefs,
      listenConnectivity: false,
    );
    // Skip controller.init(): package_info_plus / connectivity_plus need real
    // platform channels that widget tests do not provide. Set the same state.
    controller.initializing = false;
    controller.online = true;
    controller.user = const AppUser(
      id: 'user-1',
      email: 'bella@example.com',
      name: 'Bella',
    );
    await controller.reload();

    // Seed a folder, a label and notes in every state.
    final folder = (await controller.createFolder(
      name: 'Kuliah',
      color: 'lime',
    ))!;
    final label = (await controller.createLabel(
      name: 'Penting',
      color: 'pink',
    ))!;

    final pinned = (await controller.createNote(folderId: folder.id))!;
    await controller.saveNoteContent(
      pinned.id,
      title: 'Resep kopi susu',
      bodyDelta: '[{"insert":"Gula aren dan susu segar\\n"}]',
      bodyPlain: 'Gula aren dan susu segar',
    );
    await controller.addChecklistItem(pinned.id);
    final item = controller.checklistFor(pinned.id).last;
    await controller.updateChecklistItem(
      item.id,
      text: 'Beli susu',
      checked: true,
    );
    await controller.togglePin(pinned.id);
    await controller.toggleNoteLabel(pinned.id, label.id);
    await controller.setNoteColor(pinned.id, 'lime');

    final due = (await controller.createNote())!;
    await controller.saveNoteContent(
      due.id,
      title: 'Minum vitamin',
      bodyDelta: '[{"insert":"Setiap pagi\\n"}]',
      bodyPlain: 'Setiap pagi',
    );
    await controller.saveReminder(
      due.id,
      start: DateTime.now().subtract(const Duration(days: 1)),
      unit: ReminderUnit.day,
      interval: 1,
    );

    final archived = (await controller.createNote())!;
    await controller.saveNoteContent(
      archived.id,
      title: 'Arsip lama',
      bodyDelta: '[{"insert":"Sudah selesai\\n"}]',
      bodyPlain: 'Sudah selesai',
    );
    await controller.toggleArchive(archived.id);

    final trashed = (await controller.createNote())!;
    await controller.saveNoteContent(
      trashed.id,
      title: 'Coretan buangan',
      bodyDelta: '[{"insert":"Hapus aku\\n"}]',
      bodyPlain: 'Hapus aku',
    );
    await controller.trashNote(trashed.id);
    await tester.pumpWidget(_app(controller, const Shell()));
    await tester.pumpAndSettle();

    // Home: greeting header, search button, "My folders" illustration row,
    // Recent notes heading, Today card and standalone notes only.
    expect(find.text('Hello, Bella'), findsOneWidget);
    expect(find.byTooltip('Search notes...'), findsOneWidget);
    expect(find.text('My folders'), findsOneWidget);
    expect(find.text('Recent notes'), findsOneWidget);
    expect(find.byTooltip('New folder'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Kuliah'), findsOneWidget);
    // The folder note "Resep kopi susu" (and its checklist item "Beli susu")
    // stays inside the folder: it never shows under Recent notes or Today.
    expect(find.text('Resep kopi susu'), findsNothing);
    expect(find.text('Beli susu'), findsNothing);
    // Standalone note "Minum vitamin" is listed on Home; it has no checklist
    // text yet, so Today offers "Add item" on that same standalone note.
    expect(find.text('Minum vitamin'), findsOneWidget);
    expect(find.text('Add item'), findsOneWidget);
    expect(find.byType(NoteCard), findsOneWidget);
    // Trashed and archived notes are not on Home.
    expect(find.text('Coretan buangan'), findsNothing);
    expect(find.text('Arsip lama'), findsNothing);

    // Open the folder: its note and checklist live there.
    await tester.tap(find.text('Kuliah').first);
    await tester.pumpAndSettle();
    expect(find.byType(FolderScreen), findsOneWidget);
    expect(find.text('Resep kopi susu'), findsOneWidget);
    expect(find.text('Beli susu'), findsOneWidget);

    // Open the note editor, type a character and go back (autosaves).
    await tester.tap(find.text('Resep kopi susu'));
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    // Editor reference layout: back pill, dark "Select all" pill, date row
    // and a compact dark text format bar with colour swatches at the bottom.
    expect(find.text('Select all'), findsOneWidget);
    final formatPanel = find.byKey(const ValueKey('text_format_panel'));
    expect(formatPanel, findsOneWidget);
    expect(tester.getSize(formatPanel).height, lessThan(80));
    expect(find.byTooltip('Default color'), findsOneWidget);
    expect(find.byTooltip('Bold'), findsOneWidget);
    expect(find.byTooltip('Align right'), findsOneWidget);
    // Scrolling the note must not dismiss the keyboard.
    final editorScrolls = tester.widgetList<SingleChildScrollView>(
      find.descendant(
        of: find.byType(NoteEditorScreen),
        matching: find.byType(SingleChildScrollView),
      ),
    );
    expect(
      editorScrolls.every(
        (view) =>
            view.keyboardDismissBehavior !=
            ScrollViewKeyboardDismissBehavior.onDrag,
      ),
      isTrue,
    );

    // Reminder sheet: open, switch to a custom interval and dismiss it.
    await tester.tap(find.byTooltip('Add reminder'));
    await tester.pumpAndSettle();
    expect(find.text('Save reminder'), findsOneWidget);
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    expect(find.text('Every 1 month'), findsOneWidget);
    await tester.tap(find.byTooltip('+'));
    await tester.pumpAndSettle();
    expect(find.text('Every 2 months'), findsOneWidget);
    // Tap the barrier above the sheet to close it without saving.
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.text('Save reminder'), findsNothing);
    expect(controller.noteById(pinned.id)!.reminderEnabled, isFalse);

    // Type a new title and go back (autosaves).
    await tester.enterText(
      find.byType(EditableText).first,
      'Resep kopi susu baru',
    );
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsNothing);
    // Back on the folder screen the edited folder note is still there.
    expect(find.text('Resep kopi susu baru'), findsOneWidget);
    // Return to Home: the folder note still does not appear on Home.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Resep kopi susu baru'), findsNothing);
    expect(find.text('Minum vitamin'), findsOneWidget);
    // Search tab (dock items are circular icon buttons with tooltips).
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'vitamin');
    await tester.pumpAndSettle();
    expect(find.text('Minum vitamin'), findsOneWidget);
    expect(find.text('Resep kopi susu baru'), findsNothing);
    // Reminders tab: the due reminder can be acknowledged.
    await tester.tap(find.byTooltip('Reminders'));
    await tester.pumpAndSettle();
    expect(find.text('Minum vitamin'), findsOneWidget);
    expect(find.text('Mark done'), findsOneWidget);
    await tester.tap(find.text('Mark done'));
    await tester.pumpAndSettle();
    expect(
      isReminderDue(controller.noteById(due.id)!, DateTime.now()),
      isFalse,
    );
    // Settings tab: theme choice persists in the controller.
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Google Calendar'), findsWidgets);
    // The Appearance card sits below the fold; scroll the Settings list first.
    await tester.scrollUntilVisible(
      find.text('Dark'),
      150,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(controller.themeMode, ThemeMode.dark);
    expect(prefs.getString('theme_mode'), 'dark');

    // System back on a non-Home tab returns to Home instead of exiting.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Recent notes'), findsOneWidget);

    // New note FAB creates a note and opens the editor.
    await tester.tap(find.byTooltip('New note'));
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(controller.notes.length, 5);
    // System back pops the pushed screen back to the shell; because the new
    // note was never filled in, it is discarded automatically.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsNothing);
    expect(find.text('Recent notes'), findsOneWidget);
    expect(controller.notes.length, 4);

    // Let pending timers and async work finish before tearing the tree down.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    controller.dispose();
    await db.close();
  }, timeout: const Timeout(Duration(seconds: 120)));

  testWidgets('note actions, folder delete, labels, trash and archive flows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    final c = AppController(
      db: db,
      auth: AuthService(),
      notifications: NotificationService(prefs),
      prefs: prefs,
      listenConnectivity: false,
    );
    c.initializing = false;
    c.online = true;
    c.user = const AppUser(
      id: 'user-2',
      email: 'bella@example.com',
      name: 'Bella',
    );
    await c.reload();

    final folder = (await c.createFolder(name: 'Kuliah', color: 'lime'))!;
    final label = (await c.createLabel(name: 'Penting', color: 'pink'))!;

    final main = (await c.createNote())!;
    await c.saveNoteContent(
      main.id,
      title: 'Resep kopi susu',
      bodyDelta: '[{"insert":"Gula aren dan susu segar\\n"}]',
      bodyPlain: 'Gula aren dan susu segar',
    );
    await c.toggleNoteLabel(main.id, label.id);

    final inFolder = (await c.createNote(folderId: folder.id))!;
    await c.saveNoteContent(
      inFolder.id,
      title: 'Catatan kuliah',
      bodyDelta: '[{"insert":"Bab satu\\n"}]',
      bodyPlain: 'Bab satu',
    );

    final archived = (await c.createNote())!;
    await c.saveNoteContent(
      archived.id,
      title: 'Arsip lama',
      bodyDelta: '[{"insert":"Sudah selesai\\n"}]',
      bodyPlain: 'Sudah selesai',
    );
    await c.toggleArchive(archived.id);

    for (final title in ['Coretan satu', 'Coretan dua']) {
      final note = (await c.createNote())!;
      await c.saveNoteContent(
        note.id,
        title: title,
        bodyDelta: '[{"insert":"Hapus aku\\n"}]',
        bodyPlain: 'Hapus aku',
      );
      await c.trashNote(note.id);
    }

    await tester.pumpWidget(_app(c, const Shell()));
    await tester.pumpAndSettle();

    // Long-press opens the note actions sheet; pin the note.
    await tester.longPress(find.text('Resep kopi susu'));
    await tester.pumpAndSettle();
    expect(find.text('Pin'), findsOneWidget);
    expect(find.text('Move to folder'), findsOneWidget);
    await tester.tap(find.text('Pin'));
    await tester.pumpAndSettle();
    expect(c.noteById(main.id)!.pinned, isTrue);

    // Move the note into the folder through the folder picker sheet.
    await tester.longPress(find.text('Resep kopi susu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to folder'));
    await tester.pumpAndSettle();
    expect(find.text('No folder'), findsOneWidget);
    await tester.tap(find.text('Kuliah').last);
    await tester.pumpAndSettle();
    expect(c.noteById(main.id)!.folderId, folder.id);
    // Now that it lives in the folder, the note is no longer on Home.
    expect(find.text('Resep kopi susu'), findsNothing);
    expect(find.text('Nothing here yet'), findsOneWidget);

    // Delete the folder from its sheet: the notes inside move to Trash and
    // the folder screen pops itself.
    await tester.tap(find.text('Kuliah').first);
    await tester.pumpAndSettle();
    expect(find.byType(FolderScreen), findsOneWidget);
    expect(find.text('Catatan kuliah'), findsOneWidget);
    await tester.tap(find.byTooltip('Rename folder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete folder'));
    await tester.pumpAndSettle();
    expect(find.text('Delete folder "Kuliah"?'), findsOneWidget);
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(find.byType(FolderScreen), findsNothing);
    expect(c.folders, isEmpty);
    expect(c.noteById(main.id)!.trashedAt, isNotNull);
    expect(c.noteById(inFolder.id)!.trashedAt, isNotNull);
    expect(c.noteById(main.id)!.folderId, isNull);
    expect(c.trashedNotes.length, 4);

    // Labels: open a label, then create a new one.
    await tester.pumpWidget(_app(c, const LabelsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Penting'), findsOneWidget);
    await tester.tap(find.text('Penting'));
    await tester.pumpAndSettle();
    expect(find.byType(LabelNotesScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('New label'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Kuliah');
    await tester.tap(find.text('Create label'));
    await tester.pumpAndSettle();
    expect(c.labels.map((l) => l.name), containsAll(['Penting', 'Kuliah']));

    // Trash: restore one note, delete one forever, then empty the trash.
    await tester.pumpWidget(_app(c, const TrashScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Restore'), findsNWidgets(4));
    await tester.tap(find.text('Restore').first);
    await tester.pumpAndSettle();
    expect(c.trashedNotes.length, 3);
    await tester.tap(find.text('Delete forever').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete forever').last);
    await tester.pumpAndSettle();
    expect(c.trashedNotes.length, 2);
    await tester.tap(find.text('Empty Trash'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Empty Trash').last);
    await tester.pumpAndSettle();
    expect(c.trashedNotes, isEmpty);
    expect(find.text('Trash is empty'), findsOneWidget);

    // Archive: archived note is listed and opens in the editor.
    await tester.pumpWidget(_app(c, const ArchiveScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Arsip lama'), findsOneWidget);
    await tester.tap(find.text('Arsip lama'));
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    c.dispose();
    await db.close();
  }, timeout: const Timeout(Duration(seconds: 120)));

  testWidgets('Home keeps folder notes out of Recent notes and Today', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    final c = AppController(
      db: db,
      auth: AuthService(),
      notifications: NotificationService(prefs),
      prefs: prefs,
      listenConnectivity: false,
    );
    c.initializing = false;
    c.online = true;
    c.user = const AppUser(
      id: 'user-3',
      email: 'bella@example.com',
      name: 'Bella',
    );
    await c.reload();

    final folder = (await c.createFolder(name: 'shiro', color: 'blue'))!;

    // Standalone checklist note: feeds Home's Today card.
    final standalone = (await c.createNote())!;
    await c.saveNoteContent(
      standalone.id,
      title: 'Belanja mingguan',
      bodyDelta: '[{"insert":"\\n"}]',
      bodyPlain: '',
    );
    for (final text in ['Beli susu', 'Bayar listrik']) {
      await c.addChecklistItem(standalone.id);
      await c.updateChecklistItem(
        c.checklistFor(standalone.id).last.id,
        text: text,
      );
    }

    // Folder checklist note, edited AFTER the standalone note so it is the
    // most recently updated note overall. It must still stay off Home and
    // never take over the Today card.
    final folderNote = (await c.createNote(folderId: folder.id))!;
    await c.saveNoteContent(
      folderNote.id,
      title: 'Tugas kuliah',
      bodyDelta: '[{"insert":"\\n"}]',
      bodyPlain: '',
    );
    await c.addChecklistItem(folderNote.id);
    await c.updateChecklistItem(
      c.checklistFor(folderNote.id).last.id,
      text: 'Kerjakan makalah',
    );

    final plain = (await c.createNote())!;
    await c.saveNoteContent(
      plain.id,
      title: 'Ide aplikasi',
      bodyDelta: '[{"insert":"Catat ide\\n"}]',
      bodyPlain: 'Catat ide',
    );

    await tester.pumpWidget(_app(c, const Shell()));
    await tester.pumpAndSettle();

    // Today lists the standalone checklist; each item also appears on its
    // note card under Recent notes, hence twice.
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Beli susu'), findsNWidgets(2));
    expect(find.text('Bayar listrik'), findsNWidgets(2));
    // Folder note and its checklist are nowhere on Home, even though that
    // note was edited most recently.
    expect(find.text('Tugas kuliah'), findsNothing);
    expect(find.text('Kerjakan makalah'), findsNothing);
    // Recent notes lists only the two standalone notes.
    expect(find.text('Belanja mingguan'), findsOneWidget);
    expect(find.text('Ide aplikasi'), findsOneWidget);
    expect(find.byType(NoteCard), findsNWidgets(2));

    // Inside the folder, the folder note and its checklist are visible.
    await tester.tap(find.text('shiro').first);
    await tester.pumpAndSettle();
    expect(find.byType(FolderScreen), findsOneWidget);
    expect(find.text('Tugas kuliah'), findsOneWidget);
    expect(find.text('Kerjakan makalah'), findsOneWidget);
    expect(find.text('Belanja mingguan'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Today rows toggle their standalone checklist item directly.
    await tester.tap(find.text('Beli susu').first);
    await tester.pumpAndSettle();
    final toggled = c
        .checklistFor(standalone.id)
        .firstWhere((item) => item.text == 'Beli susu');
    expect(toggled.checked, isTrue);
    expect(find.byType(NoteEditorScreen), findsNothing);
    // The folder note's checklist was not touched.
    expect(c.checklistFor(folderNote.id).single.checked, isFalse);

    // The ticked row sinks out of the open list: it is not deleted, it still
    // shows on its note card, and the card now offers to reveal it.
    expect(find.byTooltip('Show completed'), findsOneWidget);
    expect(find.text('Bayar listrik'), findsNWidgets(2));
    expect(find.text('Beli susu'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    // The arrow reveals every completed item, still checked.
    await tester.tap(find.byTooltip('Show completed'));
    await tester.pumpAndSettle();
    expect(find.text('Completed'), findsOneWidget);
    expect(find.byTooltip('Hide completed'), findsOneWidget);
    expect(find.text('Beli susu'), findsNWidgets(2));
    expect(find.text('Bayar listrik'), findsOneWidget);
    await tester.tap(find.byTooltip('Hide completed'));
    await tester.pumpAndSettle();

    // Ticking off the last open item leaves an "all done" row instead of
    // deleting or showing the completed item again.
    await tester.tap(find.text('Bayar listrik').first);
    await tester.pumpAndSettle();
    expect(find.text('All done for today'), findsOneWidget);
    expect(find.text('Bayar listrik'), findsOneWidget);
    expect(c.checklistFor(standalone.id).every((item) => item.checked), isTrue);

    // Revealing again lists both completed items. Tapping one puts it back
    // into the open list; the other stays completed.
    await tester.tap(find.byTooltip('Show completed'));
    await tester.pumpAndSettle();
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Beli susu'), findsNWidgets(2));
    expect(find.text('Bayar listrik'), findsNWidgets(2));
    await tester.tap(find.text('Bayar listrik').first);
    await tester.pumpAndSettle();
    expect(find.text('Completed'), findsOneWidget);
    expect(
      c
          .checklistFor(standalone.id)
          .firstWhere((item) => item.text == 'Bayar listrik')
          .checked,
      isFalse,
    );

    // Unchecking the last completed item closes the completed view and both
    // items are open again, nothing lost.
    await tester.tap(find.text('Beli susu').first);
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Completed'), findsNothing);
    expect(find.text('Beli susu'), findsNWidgets(2));
    expect(find.text('Bayar listrik'), findsNWidgets(2));
    expect(
      c.checklistFor(standalone.id).every((item) => !item.checked),
      isTrue,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    c.dispose();
    await db.close();
  }, timeout: const Timeout(Duration(seconds: 120)));

  testWidgets(
    'deleting a folder note removes it from folder and Home cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = await AppDatabase.open(path: inMemoryDatabasePath);
      final c = AppController(
        db: db,
        auth: AuthService(),
        notifications: NotificationService(prefs),
        prefs: prefs,
        listenConnectivity: false,
      );
      c.initializing = false;
      c.online = true;
      c.user = const AppUser(
        id: 'user-4',
        email: 'bella@example.com',
        name: 'Bella',
      );
      await c.reload();

      final folder = (await c.createFolder(name: 'shiro', color: 'blue'))!;
      final folderNote = (await c.createNote(folderId: folder.id))!;
      await c.saveNoteContent(
        folderNote.id,
        title: 'Catatan shiro',
        bodyDelta: '[{"insert":"\\n"}]',
        bodyPlain: '',
      );
      await c.addChecklistItem(folderNote.id);
      await c.updateChecklistItem(
        c.checklistFor(folderNote.id).last.id,
        text: 'Item folder',
      );
      final standalone = (await c.createNote())!;
      await c.saveNoteContent(
        standalone.id,
        title: 'Catatan beranda',
        bodyDelta: '[{"insert":"\\n"}]',
        bodyPlain: '',
      );

      await tester.pumpWidget(_app(c, const Shell()));
      await tester.pumpAndSettle();
      expect(find.text('Catatan shiro'), findsNothing);
      expect(find.text('Item folder'), findsNothing);
      expect(find.text('Catatan beranda'), findsOneWidget);

      // Open the folder, long-press the note and delete it.
      await tester.tap(find.text('shiro').first);
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Catatan shiro'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      // One delete is enough: the folder is empty right away and the note is
      // only in the Trash.
      expect(find.text('Note moved to Trash'), findsOneWidget);
      expect(find.text('Catatan shiro'), findsNothing);
      expect(find.text('Item folder'), findsNothing);
      expect(find.text('This folder is empty'), findsOneWidget);
      expect(c.noteById(folderNote.id)!.trashedAt, isNotNull);
      expect(c.notesInFolder(folder.id), isEmpty);
      expect(c.homeNotes.any((n) => n.id == folderNote.id), isFalse);
      expect(c.trashedNotes.map((n) => n.id), contains(folderNote.id));

      // Back on Home the deleted note does not linger in Recent notes and its
      // checklist item is gone from the Today card.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Catatan shiro'), findsNothing);
      expect(find.text('Item folder'), findsNothing);
      expect(find.text('Catatan beranda'), findsOneWidget);
      expect(find.text('shiro'), findsOneWidget); // folder tile still there

      // Undo restores it inside the folder, still not on Home.
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(c.noteById(folderNote.id)!.trashedAt, isNull);
      expect(c.notesInFolder(folder.id).map((n) => n.id), [folderNote.id]);
      expect(find.text('Catatan shiro'), findsNothing);
      expect(find.text('Item folder'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      c.dispose();
      await db.close();
    },
    timeout: const Timeout(Duration(seconds: 120)),
  );

  test('late autosaves cannot resurrect a trashed folder note', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    final c = AppController(
      db: db,
      auth: AuthService(),
      notifications: NotificationService(prefs),
      prefs: prefs,
      listenConnectivity: false,
    );
    c.initializing = false;
    c.online = true;
    c.user = const AppUser(
      id: 'user-5',
      email: 'bella@example.com',
      name: 'Bella',
    );
    await c.reload();

    final folder = (await c.createFolder(name: 'shiro', color: 'blue'))!;
    final note = (await c.createNote(folderId: folder.id))!;
    await c.saveNoteContent(
      note.id,
      title: 'Catatan shiro',
      bodyDelta: '[{"insert":"Isi awal\\n"}]',
      bodyPlain: 'Isi awal',
    );
    final staleSnapshot = c.noteById(note.id)!;

    // The user deletes the folder note.
    await c.trashNote(note.id);
    expect(c.noteById(note.id)!.trashedAt, isNotNull);
    expect(c.notesInFolder(folder.id), isEmpty);
    expect(c.homeNotes.any((n) => n.id == note.id), isFalse);

    // A content save that lands after the delete (editor dispose flush) is
    // dropped instead of writing trashed_at = NULL back.
    await c.saveNoteContent(
      note.id,
      title: 'Judul telat',
      bodyDelta: '[{"insert":"Telat\\n"}]',
      bodyPlain: 'Telat',
    );
    final afterLateSave = c.noteById(note.id)!;
    expect(afterLateSave.trashedAt, isNotNull);
    expect(afterLateSave.title, 'Catatan shiro');
    expect(afterLateSave.bodyPlain, 'Isi awal');

    // Even a row written from an older in-memory snapshot is refused at the
    // database level while the note sits in the Trash.
    final staleRow = staleSnapshot.toDb()
      ..remove('id')
      ..['title'] = 'Judul basi'
      ..['trashed_at'] = null;
    expect(await db.updateActiveNote(note.id, staleRow), isFalse);
    final row = (await db.db.query(
      'notes',
      where: 'id = ?',
      whereArgs: [note.id],
    )).single;
    expect(row['trashed_at'], isNotNull);
    expect(row['title'], 'Catatan shiro');

    // Trashing it a second time is a no-op and it stays in the Trash.
    final trashedAt = row['trashed_at'] as int;
    await c.trashNote(note.id);
    expect(c.noteById(note.id)!.trashedAt, trashedAt);
    expect(c.trashedNotes.map((n) => n.id), contains(note.id));
    expect(c.notesInFolder(folder.id), isEmpty);

    // Restoring returns it to its folder, never to Home.
    await c.restoreNote(note.id);
    expect(c.notesInFolder(folder.id).map((n) => n.id), [note.id]);
    expect(c.homeNotes, isEmpty);

    c.dispose();
    await db.close();
  });

  test('widget snapshot mirrors Home and excludes folder notes', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    final c = AppController(
      db: db,
      auth: AuthService(),
      notifications: NotificationService(prefs),
      prefs: prefs,
      listenConnectivity: false,
    );
    c.initializing = false;
    c.online = true;
    c.user = const AppUser(
      id: 'user-6',
      email: 'bella@example.com',
      name: 'Bella',
    );
    await c.reload();

    final folder = (await c.createFolder(name: 'shiro', color: 'blue'))!;
    final folderNote = (await c.createNote(folderId: folder.id))!;
    await c.saveNoteContent(
      folderNote.id,
      title: 'Rahasia folder',
      bodyDelta: '[{"insert":"Isi folder\\n"}]',
      bodyPlain: 'Isi folder',
    );
    await c.addChecklistItem(folderNote.id);
    await c.updateChecklistItem(
      c.checklistFor(folderNote.id).last.id,
      text: 'Tugas folder',
    );

    final pinned = (await c.createNote())!;
    await c.saveNoteContent(
      pinned.id,
      title: 'Catatan penting',
      bodyDelta: '[{"insert":"Jangan lupa\\n"}]',
      bodyPlain: 'Jangan lupa',
    );
    await c.togglePin(pinned.id);

    final checklist = (await c.createNote())!;
    await c.saveNoteContent(
      checklist.id,
      title: 'Checklist harian',
      bodyDelta: '[{"insert":"\\n"}]',
      bodyPlain: '',
    );
    for (final text in ['Minum obat', 'Olahraga']) {
      await c.addChecklistItem(checklist.id);
      await c.updateChecklistItem(
        c.checklistFor(checklist.id).last.id,
        text: text,
      );
    }

    final snapshot = HomeWidgetService.buildWidgetSnapshot(c);
    expect(snapshot['signedIn'], isTrue);
    expect(snapshot['todayNoteId'], checklist.id);
    final today = snapshot['today'] as List<Map<String, Object?>>;
    expect(today.map((item) => item['text']), ['Minum obat', 'Olahraga']);
    expect(today.every((item) => item['noteId'] == checklist.id), isTrue);
    expect(today.every((item) => (item['id'] as String).isNotEmpty), isTrue);
    expect(today.any((item) => item['text'] == 'Tugas folder'), isFalse);

    final recent = snapshot['recent'] as List<Map<String, Object?>>;
    // Pinned standalone note first, then the checklist note; the folder note
    // is never exposed to the widgets.
    expect(recent.map((note) => note['id']), [pinned.id, checklist.id]);
    expect(recent.first['preview'], 'Jangan lupa');
    expect(recent.any((note) => note['id'] == folderNote.id), isFalse);

    // Folders travel separately with their active note count; the note
    // inside the folder only counts toward its folder, never as a recent note.
    final folders = snapshot['folders'] as List<Map<String, Object?>>;
    expect(folders.map((f) => f['id']), [folder.id]);
    expect(folders.single['name'], 'shiro');
    expect(folders.single['count'], 1);

    // Trashing the checklist note removes it from widgets too; Today falls
    // back to the remaining standalone note (no checklist text).
    await c.trashNote(checklist.id);
    final afterTrash = HomeWidgetService.buildWidgetSnapshot(c);
    expect(afterTrash['todayNoteId'], pinned.id);
    expect(afterTrash['today'], isEmpty);
    final recentAfter = afterTrash['recent'] as List<Map<String, Object?>>;
    expect(recentAfter.map((note) => note['id']), [pinned.id]);

    c.dispose();
    await db.close();
  });

  test('widget snapshot keeps completed to-dos after open ones', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    final c = AppController(
      db: db,
      auth: AuthService(),
      notifications: NotificationService(prefs),
      prefs: prefs,
      listenConnectivity: false,
    );
    c.initializing = false;
    c.online = true;
    c.user = const AppUser(
      id: 'user-8',
      email: 'bella@example.com',
      name: 'Bella',
    );
    await c.reload();

    final note = (await c.createNote())!;
    for (final text in [
      'Satu',
      'Dua',
      'Tiga',
      'Empat',
      'Lima',
      'Enam',
      'Tujuh',
      'Delapan',
      'Sembilan',
      'Sepuluh',
      'Sebelas',
      'Dua Belas',
      'Tiga Belas',
      'Empat Belas',
    ]) {
      await c.addChecklistItem(note.id);
      await c.updateChecklistItem(c.checklistFor(note.id).last.id, text: text);
    }
    final items = c.checklistFor(note.id);
    await c.updateChecklistItem(items[0].id, checked: true);
    await c.updateChecklistItem(items[2].id, checked: true);
    await c.updateChecklistItem(items[7].id, checked: true);

    // All fourteen items are sent (no 12-item cut, since the widget list
    // scrolls), open ones first in their stored order, completed ones after
    // them. Completed items are still stored in the checklist; the widget
    // just hides them until asked.
    final snapshot = HomeWidgetService.buildWidgetSnapshot(c);
    final today = snapshot['today'] as List<Map<String, Object?>>;
    expect(today.map((item) => item['text']), [
      'Dua',
      'Empat',
      'Lima',
      'Enam',
      'Tujuh',
      'Sembilan',
      'Sepuluh',
      'Sebelas',
      'Dua Belas',
      'Tiga Belas',
      'Empat Belas',
      'Satu',
      'Tiga',
      'Delapan',
    ]);
    expect(today.map((item) => item['checked']), [
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      true,
      true,
      true,
    ]);
    expect(today.every((item) => item['noteId'] == note.id), isTrue);
    expect(today.every((item) => (item['id'] as String).isNotEmpty), isTrue);
    expect(c.checklistFor(note.id).length, 14);
    expect(c.checklistFor(note.id).where((item) => item.checked).length, 3);

    // Ticking every item off keeps all of them in the snapshot (flagged as
    // completed) so the widget's completed view can still list them.
    for (final item in c.checklistFor(note.id)) {
      if (!item.checked) await c.updateChecklistItem(item.id, checked: true);
    }
    final allDone = HomeWidgetService.buildWidgetSnapshot(c);
    final allToday = allDone['today'] as List<Map<String, Object?>>;
    expect(allToday.length, 14);
    expect(allToday.every((item) => item['checked'] == true), isTrue);

    c.dispose();
    await db.close();
  });

  testWidgets('widget taps create, open and return Home', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    final c = AppController(
      db: db,
      auth: AuthService(),
      notifications: NotificationService(prefs),
      prefs: prefs,
      listenConnectivity: false,
    );
    c.initializing = false;
    c.online = true;
    c.user = const AppUser(
      id: 'user-7',
      email: 'bella@example.com',
      name: 'Bella',
    );
    await c.reload();

    final folder = (await c.createFolder(name: 'shiro', color: 'blue'))!;
    final existing = (await c.createNote())!;
    await c.saveNoteContent(
      existing.id,
      title: 'Catatan widget',
      bodyDelta: '[{"insert":"Isi\\n"}]',
      bodyPlain: 'Isi',
    );

    await tester.pumpWidget(_app(c, const Shell()));
    await tester.pumpAndSettle();
    expect(find.byType(NoteCard), findsOneWidget);

    // Quick add / New note widget: creates a standalone note and opens it.
    await c.handleWidgetAction({'action': 'new_note', 'noteId': null});
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(c.notes.length, 2);
    final created = c.notes.firstWhere((n) => n.id != existing.id);
    expect(created.folderId, isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsNothing);
    // Backing out of a blank new note discards it.
    expect(c.notes.length, 1);

    // Today item / recent note widget: opens that note in the editor.
    await c.handleWidgetAction({'action': 'open_note', 'noteId': existing.id});
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(find.text('Catatan widget'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Recent header widget: switches back to the Home tab from Settings.
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Recent notes'), findsNothing);
    await c.handleWidgetAction({'action': 'open_home', 'noteId': null});
    await tester.pumpAndSettle();
    expect(find.text('Recent notes'), findsOneWidget);
    expect(find.byType(NoteCard), findsOneWidget);

    // Folders & notes widget: a folder chip / row opens that folder.
    await c.handleWidgetAction({
      'action': 'open_folder',
      'noteId': null,
      'folderId': folder.id,
    });
    await tester.pumpAndSettle();
    expect(find.byType(FolderScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    c.dispose();
    await db.close();
  }, timeout: const Timeout(Duration(seconds: 120)));

  test(
    'background worker connection closes without closing the app DB',
    () async {
      final dir = await Directory.systemTemp.createTemp('note_db_');
      final path = p.join(dir.path, 'note.db');
      final appDb = await AppDatabase.open(path: path);
      // The reminder top-up worker uses its own connection (singleInstance:
      // false) and closes it; the app's shared connection must stay usable.
      final workerDb = await AppDatabase.open(
        path: path,
        singleInstance: false,
      );
      await workerDb.close();
      expect(await appDb.rowsForUser('notes', 'user-1'), isEmpty);
      await appDb.close();
      await dir.delete(recursive: true);
    },
  );

  group('in-app updates', () {
    Map<String, Object?> releaseJson({
      String tag = 'v1.2.0',
      String? assetUrl = 'https://example.com/app-release.apk',
      int size = 2048,
      String body = 'Small fixes',
    }) {
      return {
        'tag_name': tag,
        'draft': false,
        'prerelease': false,
        'body': body,
        'assets': [
          if (assetUrl != null)
            {
              'name': 'app-release.apk',
              'browser_download_url': assetUrl,
              'size': size,
            },
          {
            'name': 'note-android-apk.zip',
            'browser_download_url': 'https://example.com/artifact.zip',
            'size': 10,
          },
        ],
      };
    }

    test('formatByteSize renders megabytes and kilobytes per locale', () {
      expect(
        formatByteSize(64 * 1024 * 1024 + 210 * 1024, const Locale('en')),
        '64.2 MB',
      );
      expect(
        formatByteSize(64 * 1024 * 1024 + 210 * 1024, const Locale('id')),
        '64,2 MB',
      );
      expect(formatByteSize(2504, const Locale('en')), '2.4 KB');
      expect(formatByteSize(0, const Locale('en')), '');
    });

    test('compareAppVersions orders tags with or without build numbers', () {
      expect(compareAppVersions('1.0.0', '1.0.1'), lessThan(0));
      expect(compareAppVersions('v1.2.0', '1.2.0'), 0);
      expect(compareAppVersions('1.10.0', '1.9.9'), greaterThan(0));
      expect(compareAppVersions('1.0.0+2', '1.0.0+3'), lessThan(0));
      expect(compareAppVersions('1.0.0', '1.0.0+2'), lessThan(0));
      expect(compareAppVersions('1.0.0+2', '1.0.0'), greaterThan(0));
      expect(compareAppVersions('v2.0.0-rc1', '2.0.0'), 0);
    });

    test('UpdateService reads the latest GitHub release APK', () async {
      late http.Request seen;
      final service = UpdateService(
        repo: 'acme/note',
        currentVersion: () async => '1.0.0+1',
        client: MockClient((request) async {
          seen = request;
          return http.Response(
            jsonEncode(releaseJson()),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final info = await service.checkForUpdate();
      expect(seen.url.toString(), contains('/repos/acme/note/releases/latest'));
      expect(seen.headers['User-Agent'], isNotEmpty);
      expect(info, isNotNull);
      expect(info!.tagName, 'v1.2.0');
      expect(info.versionName, '1.2.0');
      expect(info.buildNumber, 0);
      expect(info.notes, 'Small fixes');
      expect(info.downloadUrl, 'https://example.com/app-release.apk');
      expect(info.sizeBytes, 2048);
      expect(info.fileName, 'note-update-v1.2.0.apk');
    });

    test(
      'UpdateService reports nothing when up to date or unpublished',
      () async {
        Future<UpdateInfo?> check(http.Response response, String current) {
          return UpdateService(
            repo: 'acme/note',
            currentVersion: () async => current,
            client: MockClient((_) async => response),
          ).checkForUpdate();
        }

        // Same version (with build number) or older release: no update.
        expect(
          await check(
            http.Response(jsonEncode(releaseJson(tag: 'v1.0.0+1')), 200),
            '1.0.0+1',
          ),
          isNull,
        );
        expect(
          await check(
            http.Response(jsonEncode(releaseJson(tag: 'v0.9.0')), 200),
            '1.0.0+1',
          ),
          isNull,
        );
        // No release published yet, or a release without an APK asset.
        expect(await check(http.Response('{}', 404), '1.0.0+1'), isNull);
        expect(
          await check(
            http.Response(jsonEncode(releaseJson(assetUrl: null)), 200),
            '1.0.0+1',
          ),
          isNull,
        );
        // Server errors surface as UpdateException so the UI can say so.
        expect(
          () => check(http.Response('oops', 500), '1.0.0+1'),
          throwsA(isA<UpdateException>()),
        );
        // Drafts and pre-releases are never offered.
        final draft = releaseJson()..['draft'] = true;
        expect(
          await check(http.Response(jsonEncode(draft), 200), '1.0.0+1'),
          isNull,
        );
      },
    );

    test('UpdateService downloads the APK, checking it is complete', () async {
      final dir = await Directory.systemTemp.createTemp('note_update_');
      addTearDown(() => dir.delete(recursive: true));
      final apk = <int>[0x50, 0x4B, 0x03, 0x04, ...List<int>.filled(2500, 7)];
      final info = UpdateInfo(
        tagName: 'v1.2.0',
        versionName: '1.2.0',
        buildNumber: 0,
        notes: '',
        downloadUrl: 'https://example.com/app-release.apk',
        sizeBytes: apk.length,
      );
      final progress = <int>[];
      final service = UpdateService(
        repo: 'acme/note',
        currentVersion: () async => '1.0.0+1',
        client: MockClient.streaming((request, bodyStream) async {
          return http.StreamedResponse(
            Stream.fromIterable([apk.sublist(0, 1000), apk.sublist(1000)]),
            200,
            contentLength: apk.length,
          );
        }),
      );
      final file = await service.downloadApk(
        info,
        directory: dir,
        onProgress: (received, total) {
          expect(total, apk.length);
          progress.add(received);
        },
      );
      expect(await file.exists(), isTrue);
      expect(await file.length(), apk.length);
      expect(file.path.endsWith('note-update-v1.2.0.apk'), isTrue);
      expect((await file.readAsBytes()).sublist(0, 4), [
        0x50,
        0x4B,
        0x03,
        0x04,
      ]);
      expect(progress.last, apk.length);
      // No partial file is left behind after a complete download.
      expect(await File('${file.path}.part').exists(), isFalse);

      // An HTML error page that claims success is rejected and cleaned up.
      final html = utf8.encode('<html>${'x' * 3000}</html>');
      final htmlInfo = UpdateInfo(
        tagName: 'v1.3.0',
        versionName: '1.3.0',
        buildNumber: 0,
        notes: '',
        downloadUrl: 'https://example.com/app-release.apk',
        sizeBytes: html.length,
      );
      final broken = UpdateService(
        repo: 'acme/note',
        currentVersion: () async => '1.0.0+1',
        client: MockClient((_) async => http.Response.bytes(html, 200)),
      );
      await expectLater(
        broken.downloadApk(htmlInfo, directory: dir),
        throwsA(isA<UpdateException>()),
      );
      expect(await File(p.join(dir.path, htmlInfo.fileName)).exists(), isFalse);
      expect(
        await File(p.join(dir.path, '${htmlInfo.fileName}.part')).exists(),
        isFalse,
      );

      // A cut-off transfer (size mismatch) is rejected too.
      final cutInfo = UpdateInfo(
        tagName: 'v1.4.0',
        versionName: '1.4.0',
        buildNumber: 0,
        notes: '',
        downloadUrl: 'https://example.com/app-release.apk',
        sizeBytes: apk.length + 10,
      );
      final cut = UpdateService(
        repo: 'acme/note',
        currentVersion: () async => '1.0.0+1',
        client: MockClient((_) async => http.Response.bytes(apk, 200)),
      );
      await expectLater(
        cut.downloadApk(cutInfo, directory: dir),
        throwsA(isA<UpdateException>()),
      );
      expect(await File(p.join(dir.path, cutInfo.fileName)).exists(), isFalse);
    });

    test('controller checks, downloads and launches the installer', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = await AppDatabase.open(path: inMemoryDatabasePath);
      final dir = await Directory.systemTemp.createTemp('note_update_ctrl_');
      addTearDown(() => dir.delete(recursive: true));
      final apk = <int>[0x50, 0x4B, 0x03, 0x04, ...List<int>.filled(2500, 9)];
      final installer = _FakeInstaller(dir.path);
      final service = UpdateService(
        repo: 'acme/note',
        currentVersion: () async => '1.0.0+1',
        client: MockClient((request) async {
          if (request.url.path.endsWith('/releases/latest')) {
            return http.Response(
              jsonEncode(releaseJson(size: apk.length)),
              200,
            );
          }
          return http.Response.bytes(apk, 200);
        }),
      );
      final c = AppController(
        db: db,
        auth: AuthService(),
        notifications: NotificationService(prefs),
        prefs: prefs,
        updates: service,
        updateInstaller: installer,
        listenConnectivity: false,
      );
      c.initializing = false;
      addTearDown(() async {
        c.dispose();
        await db.close();
      });

      expect(
        await c.checkForUpdates(manual: true),
        UpdateCheckOutcome.available,
      );
      expect(c.updateInfo?.versionName, '1.2.0');
      expect(c.updateBannerVisible, isTrue);
      expect(c.updateUpToDate, isFalse);

      // Dismissing hides the Home banner for this release only.
      await c.dismissUpdateBanner();
      expect(c.updateBannerVisible, isFalse);
      expect(c.updateInfo, isNotNull);

      // Download goes into the folder reported by the native side.
      await c.downloadUpdate();
      expect(c.updateDownloading, isFalse);
      expect(c.updateReadyPath, isNotNull);
      expect(await File(c.updateReadyPath!).length(), apk.length);
      expect(c.updateProgress, 1.0);
      expect(c.updateError, isNull);

      // Not allowed to install yet: opens the system settings screen instead.
      await c.installUpdate();
      expect(installer.openedSettings, 1);
      expect(c.updateWaitingPermission, isTrue);
      expect(installer.installed, isEmpty);

      // Returning from Settings after granting the permission finishes the
      // install automatically.
      installer.allowed = true;
      c.onAppResumed();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(installer.installed, [c.updateReadyPath]);
      expect(c.updateWaitingPermission, isFalse);
      expect(c.updateError, isNull);

      // A fresh check on the same release keeps the downloaded APK.
      expect(
        await c.checkForUpdates(manual: true),
        UpdateCheckOutcome.available,
      );
      expect(c.updateReadyPath, isNotNull);
    });

    test(
      'controller reports up-to-date, failed and missing-APK states',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final db = await AppDatabase.open(path: inMemoryDatabasePath);
        var status = 404;
        final installer = _FakeInstaller('');
        final service = UpdateService(
          repo: 'acme/note',
          currentVersion: () async => '1.0.0+1',
          client: MockClient((_) async => http.Response('{}', status)),
        );
        final c = AppController(
          db: db,
          auth: AuthService(),
          notifications: NotificationService(prefs),
          prefs: prefs,
          updates: service,
          updateInstaller: installer,
          listenConnectivity: false,
        );
        c.initializing = false;
        addTearDown(() async {
          c.dispose();
          await db.close();
        });

        expect(
          await c.checkForUpdates(manual: true),
          UpdateCheckOutcome.upToDate,
        );
        expect(c.updateInfo, isNull);
        expect(c.updateUpToDate, isTrue);
        expect(c.updateError, isNull);
        expect(c.updateBannerVisible, isFalse);

        status = 500;
        expect(
          await c.checkForUpdates(manual: true),
          UpdateCheckOutcome.failed,
        );
        expect(c.updateError, AppController.updateErrorCheck);
        expect(c.updateCheckFailed, isTrue);
      },
    );

    testWidgets('update banner on Home and the Settings card drive the flow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = await AppDatabase.open(path: inMemoryDatabasePath);
      // Real file I/O and the update check need the event loop, which the
      // widget tester only runs inside runAsync.
      late final Directory dir;
      await tester.runAsync(() async {
        dir = await Directory.systemTemp.createTemp('note_update_ui_');
      });
      addTearDown(() => dir.delete(recursive: true));
      final apk = <int>[0x50, 0x4B, 0x03, 0x04, ...List<int>.filled(2500, 5)];
      final installer = _FakeInstaller(dir.path);
      final service = UpdateService(
        repo: 'acme/note',
        currentVersion: () async => '1.0.0+1',
        client: MockClient((request) async {
          if (request.url.path.endsWith('/releases/latest')) {
            return http.Response(
              jsonEncode(releaseJson(size: apk.length)),
              200,
            );
          }
          return http.Response.bytes(apk, 200);
        }),
      );
      final c = AppController(
        db: db,
        auth: AuthService(),
        notifications: NotificationService(prefs),
        prefs: prefs,
        updates: service,
        updateInstaller: installer,
        listenConnectivity: false,
      );
      c.initializing = false;
      c.online = true;
      c.appVersion = '1.0.0';
      c.user = const AppUser(
        id: 'user-9',
        email: 'bella@example.com',
        name: 'Bella',
      );
      await tester.runAsync(() async {
        await c.reload();
        // A finished download from an earlier session is picked up again.
        await File(p.join(dir.path, 'note-update-v1.2.0.apk'))
            .writeAsBytes(apk, flush: true);
        expect(
          await c.checkForUpdates(manual: true),
          UpdateCheckOutcome.available,
        );
      });
      expect(c.updateReadyPath, isNotNull);

      await tester.pumpWidget(_app(c, const Shell()));
      await tester.pumpAndSettle();

      // Home announces the update with an in-app install button.
      expect(find.text('Update ready to install'), findsOneWidget);
      expect(find.text('Install update'), findsOneWidget);
      expect(find.text('Download update'), findsNothing);

      // Dismissing hides the Home banner for this release.
      await tester.tap(find.byTooltip('Dismiss update notice'));
      await tester.pumpAndSettle();
      expect(find.text('Update ready to install'), findsNothing);

      // Settings has one boxed update button showing the live status.
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      final settingsScroll = find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('App updates'),
        150,
        scrollable: settingsScroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('Ready to install'), findsOneWidget);

      // Tapping it opens the dedicated update page with the file size, version
      // details and the install action.
      final readyPath = c.updateReadyPath;
      await tester.tap(find.text('App updates'));
      await tester.pumpAndSettle();
      expect(find.byType(UpdateScreen), findsOneWidget);
      expect(find.text('Update ready to install'), findsWidgets);
      expect(find.text('Install update'), findsOneWidget);
      expect(find.text('File size'), findsOneWidget);
      expect(find.text('Installed version'), findsOneWidget);
      expect(find.text('New version'), findsOneWidget);
      expect(find.text('2.4 KB'), findsWidgets);

      // Installing asks for the unknown-sources permission first. The tap
      // checks that the APK still exists, so give real file I/O a moment.
      await tester.tap(find.text('Install update'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
      expect(installer.openedSettings, 1);
      expect(find.text('Open settings'), findsOneWidget);

      // Coming back after granting the permission finishes the install.
      installer.allowed = true;
      await tester.runAsync(() async {
        c.onAppResumed();
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
      expect(installer.installed, [readyPath]);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      c.dispose();
      await db.close();
    }, timeout: const Timeout(Duration(seconds: 120)));
  });

  testWidgets('new note is discarded when left blank and kept when edited', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    final c = AppController(
      db: db,
      auth: AuthService(),
      notifications: NotificationService(prefs),
      prefs: prefs,
      listenConnectivity: false,
    );
    c.initializing = false;
    c.online = true;
    c.user = const AppUser(
      id: 'user-10',
      email: 'bella@example.com',
      name: 'Bella',
    );
    await c.reload();
    final folder = (await c.createFolder(name: 'Kuliah', color: 'lime'))!;

    await tester.pumpWidget(_app(c, const Shell()));
    await tester.pumpAndSettle();
    expect(c.notes, isEmpty);

    // A fresh blank note closed right away is discarded automatically.
    await tester.tap(find.byTooltip('New note'));
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(c.notes.length, 1);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(NoteEditorScreen), findsNothing);
    expect(c.notes, isEmpty);

    // Typing anything keeps the new note.
    await tester.tap(find.byTooltip('New note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, 'Catatan baru');
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsNothing);
    expect(c.notes.length, 1);
    expect(c.notes.single.title, 'Catatan baru');

    // A blank new note created inside a folder is discarded too.
    await tester.tap(find.text('Kuliah').first);
    await tester.pumpAndSettle();
    expect(find.byType(FolderScreen), findsOneWidget);
    await tester.tap(find.byTooltip('New note'));
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(c.notes.length, 2);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(FolderScreen), findsOneWidget);
    expect(c.notes.length, 1);
    expect(c.notesInFolder(folder.id), isEmpty);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    c.dispose();
    await db.close();
  }, timeout: const Timeout(Duration(seconds: 120)));

  test('discardBlankNewNote keeps notes with user intent', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    final c = AppController(
      db: db,
      auth: AuthService(),
      notifications: NotificationService(prefs),
      prefs: prefs,
      listenConnectivity: false,
    );
    c.initializing = false;
    c.online = true;
    c.user = const AppUser(
      id: 'user-11',
      email: 'bella@example.com',
      name: 'Bella',
    );
    await c.reload();
    final folder = (await c.createFolder(name: 'Kuliah', color: 'lime'))!;

    // Untouched notes are removed, whether created standalone or in a folder.
    final blank = (await c.createNote())!;
    await c.discardBlankNewNote(blank.id, initialFolderId: null);
    expect(c.noteById(blank.id), isNull);

    final inFolder = (await c.createNote(folderId: folder.id))!;
    await c.discardBlankNewNote(inFolder.id, initialFolderId: folder.id);
    expect(c.noteById(inFolder.id), isNull);

    // Moving, pinning or adding checklist text keeps the note.
    final moved = (await c.createNote())!;
    await c.moveNoteToFolder(moved.id, folder.id);
    await c.discardBlankNewNote(moved.id, initialFolderId: null);
    expect(c.noteById(moved.id), isNotNull);

    final pinned = (await c.createNote())!;
    await c.togglePin(pinned.id);
    await c.discardBlankNewNote(pinned.id, initialFolderId: null);
    expect(c.noteById(pinned.id), isNotNull);

    final withItem = (await c.createNote())!;
    await c.addChecklistItem(withItem.id);
    await c.updateChecklistItem(
      c.checklistFor(withItem.id).single.id,
      text: 'Beli susu',
    );
    await c.discardBlankNewNote(withItem.id, initialFolderId: null);
    expect(c.noteById(withItem.id), isNotNull);

    c.dispose();
    await db.close();
  });

  testWidgets('automatic sync is throttled to the auto sync interval', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    final fakeSync = _CountingSync(db);
    final c = AppController(
      db: db,
      auth: AuthService(),
      notifications: NotificationService(prefs),
      prefs: prefs,
      sync: fakeSync,
      listenConnectivity: false,
    );
    c.initializing = false;
    c.online = true;
    c.user = const AppUser(
      id: 'user-12',
      email: 'bella@example.com',
      name: 'Bella',
    );
    await c.reload();
    await tester.pumpWidget(const SizedBox());

    // The very first change syncs after the short debounce.
    final note = (await c.createNote())!;
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 50));
    expect(fakeSync.calls, 1);

    // More edits do not sync every few seconds; the throttle holds them for
    // hours instead of firing again after 3 seconds.
    await c.saveNoteContent(
      note.id,
      title: 'Satu',
      bodyDelta: '[{"insert":"Halo\\n"}]',
      bodyPlain: 'Halo',
    );
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 50));
    expect(fakeSync.calls, 1);

    await c.togglePin(note.id);
    await tester.pump(const Duration(minutes: 30));
    await tester.pump(const Duration(milliseconds: 50));
    expect(fakeSync.calls, 1);

    // Returning to the app inside the interval does not force a sync.
    c.onAppResumed();
    await tester.pump(const Duration(milliseconds: 50));
    expect(fakeSync.calls, 1);

    // The retained timer fires once the interval has elapsed.
    await tester.pump(const Duration(hours: 3));
    await tester.pump(const Duration(milliseconds: 100));
    expect(fakeSync.calls, 2);

    // Manual sync is still immediate and not throttled.
    await c.syncNow();
    expect(fakeSync.calls, 3);

    // Returning to the app right after a manual sync stays throttled too.
    c.onAppResumed();
    await tester.pump(const Duration(milliseconds: 50));
    expect(fakeSync.calls, 3);

    await tester.pumpWidget(const SizedBox());
    c.dispose();
    await db.close();
  });

  test('light and dark text tokens meet WCAG AA contrast', () {
    double contrast(Color a, Color b) {
      final la = a.computeLuminance();
      final lb = b.computeLuminance();
      return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
    }

    void check(Color fg, Color bg, String label) {
      expect(
        contrast(fg, bg),
        greaterThanOrEqualTo(4.5),
        reason: '$label should be at least 4.5:1',
      );
    }

    for (final dark in [false, true]) {
      final nc = dark ? NoteColors.dark : NoteColors.light;
      final name = dark ? 'dark' : 'light';
      final brightness = dark ? Brightness.dark : Brightness.light;
      check(nc.ink, nc.canvas, '$name ink/canvas');
      check(nc.ink, nc.surface, '$name ink/surface');
      check(nc.ink, nc.surfaceAlt, '$name ink/surfaceAlt');
      check(nc.muted, nc.canvas, '$name muted/canvas');
      check(nc.muted, nc.surface, '$name muted/surface');
      check(nc.muted, nc.surfaceAlt, '$name muted/surfaceAlt');
      check(nc.onLime, nc.lime, '$name onLime/lime');
      check(nc.onInk, nc.ink, '$name onInk/ink');
      check(nc.onBlue, nc.blue, '$name onBlue/blue');
      check(nc.danger, nc.surface, '$name danger/surface');
      check(nc.danger, nc.canvas, '$name danger/canvas');
      check(nc.danger, nc.dangerSoft, '$name danger/dangerSoft');
      check(nc.blueInk, nc.surface, '$name blueInk/surface');
      check(nc.blueInk, nc.canvas, '$name blueInk/canvas');
      check(nc.blueInk, nc.blueSoft, '$name blueInk/blueSoft');
      for (final key in kColorKeys) {
        final noteBg = noteColorFor(key, brightness);
        check(nc.ink, noteBg, '$name ink/note-$key');
        check(nc.muted, noteBg, '$name muted/note-$key');
      }
    }
  });

  testWidgets('reminder done button stays legible in dark theme', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    final c = AppController(
      db: db,
      auth: AuthService(),
      notifications: NotificationService(prefs),
      prefs: prefs,
      listenConnectivity: false,
    );
    c.initializing = false;
    c.online = true;
    c.user = const AppUser(
      id: 'user-13',
      email: 'bella@example.com',
      name: 'Bella',
    );
    await c.reload();
    final due = (await c.createNote())!;
    await c.saveNoteContent(
      due.id,
      title: 'Minum vitamin',
      bodyDelta: '[{"insert":"Pagi\\n"}]',
      bodyPlain: 'Pagi',
    );
    await c.saveReminder(
      due.id,
      start: DateTime.now().subtract(const Duration(days: 1)),
      unit: ReminderUnit.day,
      interval: 1,
    );

    await tester.pumpWidget(
      _app(c, const Shell(), theme: buildAppTheme(Brightness.dark)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reminders'));
    await tester.pumpAndSettle();
    expect(find.text('Mark done'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Mark done'),
        matching: find.byWidgetPredicate((w) => w is FilledButton),
      ),
    );
    expect(
      button.style?.backgroundColor?.resolve(<WidgetState>{}),
      NoteColors.dark.lime,
    );
    expect(
      button.style?.foregroundColor?.resolve(<WidgetState>{}),
      NoteColors.dark.onLime,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    c.dispose();
    await db.close();
  }, timeout: const Timeout(Duration(seconds: 120)));
}

/// Stand-in for the native updater channel used by the update tests.
class _CountingSync extends SyncService {
  _CountingSync(AppDatabase db)
    : super(
        db: db,
        client: SupabaseClient(
          'https://example.supabase.co',
          'test-anon-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );

  int calls = 0;

  @override
  Future<void> sync(String userId) async {
    calls++;
  }
}

class _FakeInstaller extends UpdateInstaller {
  _FakeInstaller(this.directory);

  final String directory;
  bool allowed = false;
  int openedSettings = 0;
  final List<String> installed = [];

  @override
  Future<String?> updatesDirectory() async => directory;

  @override
  Future<bool> canRequestPackageInstalls() async => allowed;

  @override
  Future<bool> openInstallPermissionSettings() async {
    openedSettings++;
    return true;
  }

  @override
  Future<String> installApk(String path) async {
    if (!allowed) return 'permission';
    installed.add(path);
    return 'ok';
  }
}
