import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:note/core/format.dart';
import 'package:note/core/recurrence.dart';
import 'package:note/core/theme.dart';
import 'package:note/data/models.dart';
import 'package:note/l10n/gen/app_localizations.dart';
import 'package:note/ui/widgets/common.dart';
import 'package:note/ui/widgets/note_actions.dart';

void main() {
  test('share text includes title, body and checklist state', () {
    final l = lookupAppLocalizations(const Locale('en'));
    final note = NoteModel(
      id: 'n1',
      userId: 'u1',
      title: 'Groceries',
      bodyPlain: 'For the week',
      createdAt: 0,
      updatedAt: 0,
    );
    final items = [
      ChecklistItemModel(
        id: 'c1',
        userId: 'u1',
        noteId: 'n1',
        text: 'Milk',
        checked: true,
        createdAt: 0,
        updatedAt: 0,
      ),
      ChecklistItemModel(
        id: 'c2',
        userId: 'u1',
        noteId: 'n1',
        text: 'Eggs',
        createdAt: 0,
        updatedAt: 0,
      ),
      ChecklistItemModel(
        id: 'c3',
        userId: 'u1',
        noteId: 'n1',
        text: '  ',
        createdAt: 0,
        updatedAt: 0,
      ),
    ];
    expect(
      buildNoteShareText(note: note, items: items, l: l),
      'Groceries\n\nFor the week\n\n[x] Milk\n[ ] Eggs',
    );
    expect(
      buildNoteShareText(
        note: note.copyWith(title: '', bodyPlain: ''),
        items: const [],
        l: l,
      ),
      'Untitled',
    );
  });

  testWidgets('Indonesian locale renders Indonesian strings', (tester) async {
    final l = lookupAppLocalizations(const Locale('id'));
    expect(l.signInWithGoogle, 'Lanjutkan dengan Google');
    expect(l.navHome, 'Beranda');
    expect(lookupAppLocalizations(const Locale('en')).navHome, 'Home');

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        locale: const Locale('id'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('id')],
        home: Builder(
          builder: (context) => Scaffold(
            body: EmptyState(
              icon: Icons.note,
              title: context.l.noNotesTitle,
              body: context.l.noNotesBody,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Belum ada catatan'), findsOneWidget);
  });

  test('schedule wording handles English plurals', () {
    final en = lookupAppLocalizations(const Locale('en'));
    expect(scheduleLineFull(en, ReminderUnit.month, 1), 'Every 1 month');
    expect(scheduleLineFull(en, ReminderUnit.month, 3), 'Every 3 months');
    final id = lookupAppLocalizations(const Locale('id'));
    expect(scheduleLineFull(id, ReminderUnit.month, 3), 'Setiap 3 bulan');
  });
}
