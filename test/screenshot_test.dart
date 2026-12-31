// Renders the real app screens into PNGs under assets/screenshot.
//
// These are host-side widget renders (no emulator/ADB needed):
//   $env:GENERATE_SCREENSHOTS='1'; flutter test test/screenshot_test.dart
//
// Without GENERATE_SCREENSHOTS=1 every test is skipped, so the normal
// `flutter test` run does not rewrite the committed images.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart'
    show FlutterQuillLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:note/core/recurrence.dart';
import 'package:note/core/theme.dart';
import 'package:note/data/app_controller.dart';
import 'package:note/data/database.dart';
import 'package:note/data/models.dart';
import 'package:note/l10n/gen/app_localizations.dart';
import 'package:note/services/auth_service.dart';
import 'package:note/services/calendar_service.dart';
import 'package:note/services/notification_service.dart';
import 'package:note/services/update_service.dart';
import 'package:note/ui/screens/archive_screen.dart';
import 'package:note/ui/screens/auth_screen.dart';
import 'package:note/ui/screens/folder_screen.dart';
import 'package:note/ui/screens/labels_screen.dart';
import 'package:note/ui/screens/note_editor_screen.dart';
import 'package:note/ui/screens/setup_screen.dart';
import 'package:note/ui/screens/shell.dart';
import 'package:note/ui/screens/trash_screen.dart';
import 'package:note/ui/screens/update_screen.dart';
import 'package:path/path.dart' as p;
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const Size _phoneSize = Size(1080, 2340);
const double _phoneDpr = 2.5;
const String _shotDir = 'assets/screenshot';

final GlobalKey _boundaryKey = GlobalKey();
late final File _sampleImage;

final bool _generate = Platform.environment['GENERATE_SCREENSHOTS'] == '1';

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final bytes = await File(path).readAsBytes();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await load('PlusJakartaSans', [
    'assets/fonts/PlusJakartaSans-Regular.ttf',
    'assets/fonts/PlusJakartaSans-Italic.ttf',
    'assets/fonts/PlusJakartaSans-Medium.ttf',
    'assets/fonts/PlusJakartaSans-MediumItalic.ttf',
    'assets/fonts/PlusJakartaSans-SemiBold.ttf',
    'assets/fonts/PlusJakartaSans-Bold.ttf',
    'assets/fonts/PlusJakartaSans-ExtraBold.ttf',
  ]);
  const phosphor = 'build/unit_test_assets/packages/phosphor_glyphs/fonts';
  await load('packages/phosphor_glyphs/Phosphor-Regular', [
    '$phosphor/Phosphor-Regular.ttf',
  ]);
  await load('packages/phosphor_glyphs/Phosphor-Fill', [
    '$phosphor/Phosphor-Fill.ttf',
  ]);
  await load('packages/phosphor_glyphs/Phosphor-Bold', [
    '$phosphor/Phosphor-Bold.ttf',
  ]);
  await load('MaterialIcons', [
    'build/unit_test_assets/fonts/MaterialIcons-Regular.otf',
  ]);
}

/// Paints a small illustration so note images render in the screenshots
/// without network access or the gallery.
Future<File> _makeSampleImage() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, 480, 360));
  const rect = Rect.fromLTWH(0, 0, 480, 360);
  final sky = Paint()
    ..shader = const LinearGradient(
      colors: [Color(0xFFBBD8FF), Color(0xFFE8F1FF)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ).createShader(rect);
  canvas.drawRect(rect, sky);
  canvas.drawCircle(
    const Offset(372, 86),
    46,
    Paint()..color = const Color(0xFFC6F16D),
  );
  final hillBack = Path()
    ..moveTo(0, 250)
    ..quadraticBezierTo(120, 170, 260, 250)
    ..quadraticBezierTo(370, 300, 480, 230)
    ..lineTo(480, 360)
    ..lineTo(0, 360)
    ..close();
  canvas.drawPath(hillBack, Paint()..color = const Color(0xFF7FB8F5));
  final hillFront = Path()
    ..moveTo(0, 304)
    ..quadraticBezierTo(160, 244, 330, 304)
    ..quadraticBezierTo(420, 328, 480, 296)
    ..lineTo(480, 360)
    ..lineTo(0, 360)
    ..close();
  canvas.drawPath(hillFront, Paint()..color = const Color(0xFF3F7FD0));
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(86, 112, 158, 138),
      const Radius.circular(18),
    ),
    Paint()..color = Colors.white,
  );
  final line = Paint()
    ..color = const Color(0xFF141B34)
    ..strokeWidth = 10
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(const Offset(112, 152), const Offset(218, 152), line);
  canvas.drawLine(
    const Offset(112, 184),
    const Offset(192, 184),
    Paint()
      ..color = const Color(0xFF5A6680)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawLine(const Offset(112, 216), const Offset(172, 216), line);
  final picture = recorder.endRecording();
  final image = await picture.toImage(480, 360);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  final dir = Directory.systemTemp.createTempSync('note_shots_');
  final file = File(p.join(dir.path, 'study.png'));
  await file.writeAsBytes(data!.buffer.asUint8List(), flush: true);
  return file;
}

String _delta(String plain) => jsonEncode([
  {'insert': plain.endsWith('\n') ? plain : '$plain\n'},
]);

class _Fixture {
  _Fixture(this.c, this.db, this.folders, this.labels, this.notes);

  final AppController c;
  final AppDatabase db;
  final Map<String, FolderModel> folders;
  final Map<String, LabelModel> labels;
  final Map<String, NoteModel> notes;
}

const _updateInfo = UpdateInfo(
  tagName: 'v1.0.7',
  versionName: '1.0.7',
  buildNumber: 8,
  notes:
      '- Faster sync and smarter recurring reminders\n'
      '- Refreshed editor toolbar and higher contrast dark theme\n'
      '- More reliable image loading on slow connections\n'
      '- Bug fixes and performance improvements',
  downloadUrl: 'https://github.com/chrstbell/note/releases/download/v1.0.7/app-release.apk',
  sizeBytes: 67507005,
);

Future<AppController> _newController({bool signedIn = true}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final db = await AppDatabase.open(path: inMemoryDatabasePath);
  final auth = AuthService();
  final c = AppController(
    db: db,
    auth: auth,
    notifications: NotificationService(prefs),
    calendar: CalendarService(auth: auth),
    prefs: prefs,
    listenConnectivity: false,
  );
  c.initializing = false;
  c.online = true;
  c.appVersion = '1.0.6 (7)';
  if (signedIn) {
    c.user = const AppUser(
      id: 'shot-user',
      email: 'bella@example.com',
      name: 'Bella',
    );
  }
  await c.reload();
  return c;
}

Future<void> _setNoteTime(
  AppController c,
  String noteId,
  int updatedAt, {
  int? createdAt,
  int? trashedAt,
}) async {
  await c.db.db.update(
    'notes',
    {
      'updated_at': updatedAt,
      'created_at': createdAt ?? updatedAt,
      'trashed_at': ?trashedAt,
    },
    where: 'id = ?',
    whereArgs: [noteId],
  );
}

Future<_Fixture> _seed() async {
  final c = await _newController();
  final db = c.db;
  final now = DateTime.now();
  int ts(int daysAgo, int hour, int minute) => DateTime(
    now.year,
    now.month,
    now.day - daysAgo,
    hour,
    minute,
  ).millisecondsSinceEpoch;

  final fBelanja = (await c.createFolder(name: 'Belanja', color: 'mint'))!;
  final fPribadi = (await c.createFolder(name: 'Pribadi', color: 'lavender'))!;
  final fKuliah = (await c.createFolder(name: 'Kuliah', color: 'sky'))!;
  final lPenting = (await c.createLabel(name: 'Penting', color: 'pink'))!;
  final lIde = (await c.createLabel(name: 'Ide', color: 'yellow'))!;
  final lTugas = (await c.createLabel(name: 'Tugas', color: 'sky'))!;

  Future<NoteModel> addNote({
    String? folderId,
    required String title,
    required String bodyPlain,
    String? bodyDelta,
    String color = 'default',
    List<(String, bool)> checklist = const [],
    List<String> labelIds = const [],
    bool pinned = false,
  }) async {
    final note = (await c.createNote(folderId: folderId))!;
    await c.saveNoteContent(
      note.id,
      title: title,
      bodyDelta: bodyDelta ?? _delta(bodyPlain),
      bodyPlain: bodyPlain,
    );
    for (final (text, checked) in checklist) {
      await c.addChecklistItem(note.id);
      final item = c.checklistFor(note.id).last;
      await c.updateChecklistItem(item.id, text: text, checked: checked);
    }
    for (final labelId in labelIds) {
      await c.toggleNoteLabel(note.id, labelId);
    }
    if (pinned) await c.togglePin(note.id);
    if (color != 'default') await c.setNoteColor(note.id, color);
    return c.noteById(note.id)!;
  }

  final resep = await addNote(
    title: 'Resep kopi susu',
    bodyPlain: 'Gula aren, susu segar, dan es batu.',
    checklist: [
      ('Beli susu', true),
      ('Rendam gula aren', false),
      ('Beli es batu', false),
    ],
    labelIds: [lPenting.id],
    pinned: true,
  );
  final liburan = await addNote(
    title: 'Ide liburan akhir pekan',
    bodyPlain:
        'Cari tempat camping dekat kota yang ada api unggun dan danau. '
        'Jangan lupa bawa kamera dan jaket.',
    color: 'peach',
    labelIds: [lIde.id],
  );
  final film = await addNote(
    title: 'Daftar film',
    bodyPlain: '1. Interstellar\n2. Arrival\n3. The Grand Budapest Hotel',
    labelIds: [lIde.id],
  );
  final rapat = await addNote(
    title: 'Rangkuman rapat',
    bodyPlain:
        'Desain ulang beranda disetujui. Lanjut ke prototipe minggu depan.',
    color: 'mint',
    labelIds: [lPenting.id],
  );

  final deltaTugas = jsonEncode([
    {'insert': 'Basis data: normalisasi dan ERD.\n'},
    {'insert': 'Jaringan: subnetting.\n\n'},
    {'insert': 'Deadline: '},
    {
      'insert': 'Jumat, 23.59',
      'attributes': {'bold': true},
    },
    {'insert': '\nBaca bab 3'},
    {
      'insert': '\n',
      'attributes': {'list': 'bullet'},
    },
    {'insert': 'Kerjakan latihan 2'},
    {
      'insert': '\n',
      'attributes': {'list': 'bullet'},
    },
  ]);
  final tugas = await addNote(
    folderId: fKuliah.id,
    title: 'Tugas kuliah',
    bodyPlain:
        'Basis data: normalisasi dan ERD.\nJaringan: subnetting.\n\n'
        'Deadline: Jumat, 23.59\nBaca bab 3\nKerjakan latihan 2',
    bodyDelta: deltaTugas,
    checklist: [('Kerjakan makalah', true), ('Review materi UAS', false)],
    labelIds: [lPenting.id, lTugas.id],
    pinned: true,
  );
  final jadwal = await addNote(
    folderId: fKuliah.id,
    title: 'Jadwal uas',
    bodyPlain: 'Senin: basis data.\nRabu: jaringan.',
    labelIds: [lTugas.id],
  );
  final vitamin = await addNote(
    folderId: fPribadi.id,
    title: 'Minum vitamin',
    bodyPlain: 'Setiap pagi setelah sarapan.',
  );
  final belanja = await addNote(
    folderId: fBelanja.id,
    title: 'Daftar belanja',
    bodyPlain: 'Telur, sayur, dan buah untuk akhir pekan.',
  );

  final arsip1 = await addNote(
    title: 'Arsip lama',
    bodyPlain: 'Sudah selesai.',
    labelIds: [lIde.id],
  );
  await c.toggleArchive(arsip1.id);
  final arsip2 = await addNote(
    title: 'Catatan lama',
    bodyPlain: 'Ide yang sudah tidak dipakai.',
    color: 'sky',
  );
  await c.toggleArchive(arsip2.id);

  final trash1 = await addNote(
    title: 'Coretan buangan',
    bodyPlain: 'Hapus aku.',
  );
  await c.trashNote(trash1.id);
  final trash2 = await addNote(
    title: 'Draft lama',
    bodyPlain: 'Belum selesai.',
  );
  await c.trashNote(trash2.id);

  // Reminders: one due, two upcoming.
  await c.saveReminder(
    vitamin.id,
    start: now.subtract(const Duration(days: 1)),
    unit: ReminderUnit.day,
    interval: 1,
  );
  final tomorrowMorning = DateTime(now.year, now.month, now.day + 1, 9);
  await c.saveReminder(
    tugas.id,
    start: tomorrowMorning,
    unit: ReminderUnit.week,
    interval: 1,
  );
  final nextWeek = DateTime(now.year, now.month, now.day + 4, 7, 30);
  await c.saveReminder(
    jadwal.id,
    start: nextWeek,
    unit: ReminderUnit.week,
    interval: 2,
  );

  // A sample image attached to the folder note.
  await db.upsert(
    'note_images',
    NoteImageModel(
      id: 'img-tugas',
      userId: 'shot-user',
      noteId: tugas.id,
      localPath: _sampleImage.path,
      sortOrder: 0,
      createdAt: ts(1, 10, 0),
      updatedAt: ts(1, 10, 0),
    ).toDb(),
  );

  // Fixed timestamps keep the ordering of cards deterministic.
  await _setNoteTime(c, resep.id, ts(0, 8, 15), createdAt: ts(0, 8, 0));
  await _setNoteTime(c, liburan.id, ts(0, 7, 30), createdAt: ts(0, 7, 20));
  await _setNoteTime(c, film.id, ts(1, 20, 10), createdAt: ts(1, 20, 0));
  await _setNoteTime(c, rapat.id, ts(2, 14, 5), createdAt: ts(2, 13, 50));
  await _setNoteTime(c, tugas.id, ts(0, 9, 0), createdAt: ts(0, 8, 45));
  await _setNoteTime(c, jadwal.id, ts(2, 10, 0), createdAt: ts(2, 9, 50));
  await _setNoteTime(c, vitamin.id, ts(0, 6, 0), createdAt: ts(0, 5, 50));
  await _setNoteTime(c, belanja.id, ts(1, 9, 0), createdAt: ts(1, 8, 50));
  await _setNoteTime(c, arsip1.id, ts(8, 10, 0), createdAt: ts(8, 9, 0));
  await _setNoteTime(c, arsip2.id, ts(12, 9, 0), createdAt: ts(12, 8, 0));
  await _setNoteTime(
    c,
    trash1.id,
    ts(1, 11, 0),
    createdAt: ts(1, 10, 0),
    trashedAt: ts(1, 11, 0),
  );
  await _setNoteTime(
    c,
    trash2.id,
    ts(3, 16, 45),
    createdAt: ts(3, 15, 0),
    trashedAt: ts(3, 16, 45),
  );
  // Folder row order on Home: Belanja, Pribadi, Kuliah.
  await db.db.update(
    'folders',
    {'updated_at': ts(0, 8, 0)},
    where: 'id = ?',
    whereArgs: [fBelanja.id],
  );
  await db.db.update(
    'folders',
    {'updated_at': ts(1, 8, 0)},
    where: 'id = ?',
    whereArgs: [fPribadi.id],
  );
  await db.db.update(
    'folders',
    {'updated_at': ts(2, 8, 0)},
    where: 'id = ?',
    whereArgs: [fKuliah.id],
  );

  // Everything is already synced, like a signed-in account after a sync.
  for (final table in [
    'folders',
    'notes',
    'checklist_items',
    'note_images',
    'labels',
    'note_labels',
  ]) {
    await db.db.update(table, {'dirty': 0});
  }
  await db.db.update('notes', {'google_dirty': 0});
  await c.reload();
  c.lastSyncedAt = now.subtract(const Duration(minutes: 12));

  return _Fixture(
    c,
    db,
    {'belanja': fBelanja, 'pribadi': fPribadi, 'kuliah': fKuliah},
    {'penting': lPenting, 'ide': lIde, 'tugas': lTugas},
    {
      'resep': resep,
      'liburan': liburan,
      'film': film,
      'rapat': rapat,
      'tugas': tugas,
      'jadwal': jadwal,
      'vitamin': vitamin,
      'belanja': belanja,
      'arsip1': arsip1,
      'arsip2': arsip2,
      'trash1': trash1,
      'trash2': trash2,
    },
  );
}

void _setPhoneView(WidgetTester tester) {
  tester.view.physicalSize = _phoneSize;
  tester.view.devicePixelRatio = _phoneDpr;
  addTearDown(tester.view.reset);
}

Future<void> _pump(
  WidgetTester tester,
  AppController c,
  Widget home, {
  ThemeMode mode = ThemeMode.light,
  Locale locale = const Locale('en'),
}) async {
  // Start from a clean tree so routes, sheets and tickers from a previous
  // capture never leak into the next one.
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
  // Pump inside runAsync so Image.file widgets can finish loading from disk;
  // otherwise the test's fake async zone leaves file-backed images blank.
  await tester.runAsync(() async {
    await tester.pumpWidget(
      RepaintBoundary(
        key: _boundaryKey,
        child: ChangeNotifierProvider<AppController>.value(
          value: c,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(Brightness.light),
            darkTheme: buildAppTheme(Brightness.dark),
            themeMode: mode,
            locale: locale,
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
        ),
      ),
    );
  });
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String name) async {
  // Give file-backed images and other real async work time to finish, then
  // keep pumping until every visible Image widget has decoded its bitmap.
  final deadline = DateTime.now().add(const Duration(seconds: 3));
  while (true) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
    await tester.pumpAndSettle();
    final pending = tester
        .renderObjectList<RenderImage>(find.byType(RawImage))
        .any((render) => render.image == null);
    if (!pending || DateTime.now().isAfter(deadline)) break;
  }
  final boundary =
      _boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  late Uint8List bytes;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _phoneDpr);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    bytes = data!.buffer.asUint8List();
  });
  final dir = Directory(_shotDir);
  if (!dir.existsSync()) dir.createSync(recursive: true);
  File('$_shotDir/$name.png').writeAsBytesSync(bytes, flush: true);
  // ignore: avoid_print
  print('saved $_shotDir/$name.png (${bytes.length} bytes)');
}

Future<void> _close(WidgetTester tester, _Fixture fx) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpAndSettle();
  fx.c.dispose();
  await fx.db.close();
}

Future<void> _withBlurredShadows(Future<void> Function() body) async {
  debugDisableShadows = false;
  try {
    await body();
  } finally {
    debugDisableShadows = true;
  }
}

Future<void> _scrollTo(
  WidgetTester tester,
  Finder target, {
  double delta = 220,
}) async {
  await tester.scrollUntilVisible(
    target,
    delta,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    await _loadFonts();
    _sampleImage = await _makeSampleImage();
  });

  tearDownAll(() {
    try {
      _sampleImage.parent.deleteSync(recursive: true);
    } catch (_) {}
  });

  testWidgets(
    'onboarding and setup screens',
    (tester) async => _withBlurredShadows(() async {
      _setPhoneView(tester);
      final c = await _newController(signedIn: false);
      await _pump(tester, c, const AuthScreen());
      await _capture(tester, 'onboarding');
      await _pump(tester, c, const SetupScreen());
      await _capture(tester, 'setup');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      c.dispose();
      await c.db.close();
    }),
    skip: !_generate,
  );

  testWidgets(
    'home light, dark and update banner',
    (tester) async => _withBlurredShadows(() async {
      _setPhoneView(tester);
      final fx = await _seed();
      await _pump(tester, fx.c, const Shell());
      await _capture(tester, 'home_light');

      await _pump(tester, fx.c, const Shell(), mode: ThemeMode.dark);
      await _capture(tester, 'home_dark');

      fx.c.updateInfo = _updateInfo;
      fx.c.updateDismissed = false;
      fx.c.updateUpToDate = false;
      await _pump(tester, fx.c, const Shell());
      await _capture(tester, 'home_update');
      await _close(tester, fx);
    }),
    skip: !_generate,
  );

  testWidgets(
    'search results, dark theme and label filter',
    (tester) async => _withBlurredShadows(() async {
      _setPhoneView(tester);
      final fx = await _seed();

      await _pump(tester, fx.c, const Shell());
      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'a');
      await tester.pumpAndSettle();
      await _capture(tester, 'search_light');

      await _pump(tester, fx.c, const Shell(), mode: ThemeMode.dark);
      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'a');
      await tester.pumpAndSettle();
      await _capture(tester, 'search_dark');

      await _pump(tester, fx.c, const Shell());
      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Penting'));
      await tester.pumpAndSettle();
      await _capture(tester, 'search_label');
      await _close(tester, fx);
    }),
    skip: !_generate,
  );

  testWidgets(
    'reminders light, dark and connected calendar',
    (tester) async => _withBlurredShadows(() async {
      _setPhoneView(tester);
      final fx = await _seed();

      await _pump(tester, fx.c, const Shell());
      await tester.tap(find.byTooltip('Reminders'));
      await tester.pumpAndSettle();
      await _capture(tester, 'reminders_light');

      await _pump(tester, fx.c, const Shell(), mode: ThemeMode.dark);
      await tester.tap(find.byTooltip('Reminders'));
      await tester.pumpAndSettle();
      await _capture(tester, 'reminders_dark');

      fx.c.calendarEnabled = true;
      fx.c.calendarNeedsAuth = false;
      fx.c.calendarBusy = false;
      fx.c.pendingCalendar = 0;
      await _pump(tester, fx.c, const Shell());
      await tester.tap(find.byTooltip('Reminders'));
      await tester.pumpAndSettle();
      await _capture(tester, 'reminders_calendar');
      await _close(tester, fx);
    }),
    skip: !_generate,
  );

  testWidgets(
    'settings light, dark and bottom section',
    (tester) async => _withBlurredShadows(() async {
      _setPhoneView(tester);
      final fx = await _seed();
      fx.c.calendarEnabled = true;
      fx.c.calendarNeedsAuth = false;
      fx.c.calendarBusy = false;
      fx.c.pendingCalendar = 0;

      await _pump(tester, fx.c, const Shell());
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await _capture(tester, 'settings_light');

      await _pump(tester, fx.c, const Shell(), mode: ThemeMode.dark);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await _capture(tester, 'settings_dark');

      fx.c.updateInfo = _updateInfo;
      fx.c.updateUpToDate = false;
      await _pump(tester, fx.c, const Shell());
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('Sign out'), delta: 300);
      await _capture(tester, 'settings_bottom');
      await _close(tester, fx);
    }),
    skip: !_generate,
  );

  testWidgets(
    'update screen states',
    (tester) async => _withBlurredShadows(() async {
      _setPhoneView(tester);
      final fx = await _seed();
      final c = fx.c;

      void resetUpdate() {
        c.updateInfo = null;
        c.updateChecking = false;
        c.updateCheckFailed = false;
        c.updateUpToDate = false;
        c.updateDownloading = false;
        c.updateDismissed = false;
        c.updateWaitingPermission = false;
        c.updateReadyPath = null;
        c.updateError = null;
        c.updateReceivedBytes = 0;
        c.updateTotalBytes = null;
      }

      resetUpdate();
      c.updateInfo = _updateInfo;
      await _pump(tester, c, const UpdateScreen());
      await _capture(tester, 'update_available');

      resetUpdate();
      c.updateInfo = _updateInfo;
      c.updateDownloading = true;
      c.updateReceivedBytes = 28400000;
      c.updateTotalBytes = 67507005;
      await _pump(tester, c, const UpdateScreen());
      await _capture(tester, 'update_downloading');

      resetUpdate();
      c.updateInfo = _updateInfo;
      c.updateReadyPath = '/data/user/0/id.chrstbell.note/app_update.apk';
      await _pump(tester, c, const UpdateScreen());
      await _capture(tester, 'update_ready');

      resetUpdate();
      c.updateUpToDate = true;
      await _pump(tester, c, const UpdateScreen());
      await _capture(tester, 'update_up_to_date');
      await _close(tester, fx);
    }),
    skip: !_generate,
  );

  testWidgets(
    'note editor light, dark, colored and new note',
    (tester) async => _withBlurredShadows(() async {
      _setPhoneView(tester);
      final fx = await _seed();
      final tugasId = fx.notes['tugas']!.id;

      await _pump(tester, fx.c, NoteEditorScreen(noteId: tugasId));
      await _capture(tester, 'editor_light');

      await _pump(
        tester,
        fx.c,
        NoteEditorScreen(noteId: tugasId),
        mode: ThemeMode.dark,
      );
      await _capture(tester, 'editor_dark');

      await _pump(
        tester,
        fx.c,
        NoteEditorScreen(noteId: fx.notes['liburan']!.id),
      );
      await _capture(tester, 'editor_colored');

      final blank = (await fx.c.createNote())!;
      await _pump(tester, fx.c, NoteEditorScreen(noteId: blank.id));
      await _capture(tester, 'editor_new');
      await _close(tester, fx);
    }),
    skip: !_generate,
  );

  testWidgets(
    'folder, labels, label notes, archive, trash and confirm dialog',
    (tester) async => _withBlurredShadows(() async {
      _setPhoneView(tester);
      final fx = await _seed();

      await _pump(
        tester,
        fx.c,
        FolderScreen(folderId: fx.folders['kuliah']!.id),
      );
      await _capture(tester, 'folder');

      await _pump(tester, fx.c, const LabelsScreen());
      await _capture(tester, 'labels');

      await _pump(
        tester,
        fx.c,
        LabelNotesScreen(labelId: fx.labels['penting']!.id),
      );
      await _capture(tester, 'label_notes');

      await _pump(tester, fx.c, const ArchiveScreen());
      await _capture(tester, 'archive');

      await _pump(tester, fx.c, const TrashScreen());
      await _capture(tester, 'trash');

      await tester.tap(find.text('Empty Trash'));
      await tester.pumpAndSettle();
      await _capture(tester, 'dialog_confirm_trash');
      await _close(tester, fx);
    }),
    skip: !_generate,
  );

  testWidgets(
    'note actions, pickers and editor sheets',
    (tester) async => _withBlurredShadows(() async {
      _setPhoneView(tester);
      final fx = await _seed();
      final tugasId = fx.notes['tugas']!.id;

      await _pump(tester, fx.c, NoteEditorScreen(noteId: tugasId));
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await _capture(tester, 'sheet_note_actions');

      await _pump(tester, fx.c, NoteEditorScreen(noteId: tugasId));
      await tester.tap(find.text('Kuliah').first);
      await tester.pumpAndSettle();
      await _capture(tester, 'sheet_folder_picker');

      await _pump(tester, fx.c, NoteEditorScreen(noteId: tugasId));
      await tester.tap(find.text('Labels'));
      await tester.pumpAndSettle();
      await _capture(tester, 'sheet_label_picker');

      await _pump(tester, fx.c, const Shell());
      await tester.drag(
        find.byWidgetPredicate(
          (w) =>
              w is SingleChildScrollView &&
              w.scrollDirection == Axis.horizontal,
        ),
        const Offset(-240, 0),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('New folder'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Kantor');
      await tester.pumpAndSettle();
      // The folder row was scrolled to reach its last tile; reset it so the
      // dimmed Home behind the sheet matches the regular Home capture.
      final horizontal = tester
          .stateList<ScrollableState>(find.byType(Scrollable))
          .firstWhere((s) => s.axisDirection == AxisDirection.right);
      horizontal.position.jumpTo(0);
      await tester.pumpAndSettle();
      await _capture(tester, 'sheet_folder_editor');

      await _pump(tester, fx.c, const LabelsScreen());
      await tester.tap(find.text('New label'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Belanja');
      await tester.pumpAndSettle();
      await _capture(tester, 'sheet_label_editor');
      await _close(tester, fx);
    }),
    skip: !_generate,
  );

  testWidgets(
    'reminder, image source sheets and link dialog',
    (tester) async => _withBlurredShadows(() async {
      _setPhoneView(tester);
      final fx = await _seed();
      final tugasId = fx.notes['tugas']!.id;

      await _pump(
        tester,
        fx.c,
        NoteEditorScreen(noteId: fx.notes['liburan']!.id),
      );
      await tester.tap(find.byTooltip('Add reminder'));
      await tester.pumpAndSettle();
      await _capture(tester, 'sheet_reminder');

      await _pump(tester, fx.c, NoteEditorScreen(noteId: tugasId));
      await tester.tap(find.byTooltip('Edit reminder'));
      await tester.pumpAndSettle();
      await _capture(tester, 'sheet_reminder_custom');

      await _pump(tester, fx.c, NoteEditorScreen(noteId: tugasId));
      await tester.tap(find.text('Add image'));
      await tester.pumpAndSettle();
      await _capture(tester, 'sheet_image_source');

      await _pump(tester, fx.c, NoteEditorScreen(noteId: tugasId));
      await tester.tap(find.text('Select all'));
      await tester.pumpAndSettle();
      final linkIcon = find.byIcon(PhosphorIconsRegular.linkSimple);
      await tester.ensureVisible(linkIcon);
      await tester.pumpAndSettle();
      await tester.tap(linkIcon);
      await tester.pumpAndSettle();
      await _capture(tester, 'dialog_link');
      await _close(tester, fx);
    }),
    skip: !_generate,
  );
}
