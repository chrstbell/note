import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Local SQLite database. It mirrors the Supabase schema plus local-only
/// columns (`dirty`, and `note_images.local_path`).
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static Future<AppDatabase> open({
    String? path,
    bool singleInstance = true,
  }) async {
    final dbPath = path ?? p.join(await getDatabasesPath(), 'note.db');
    final db = await openDatabase(
      dbPath,
      version: 1,
      singleInstance: singleInstance,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE folders (
            id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            name TEXT NOT NULL,
            color TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            dirty INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE notes (
            id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            folder_id TEXT,
            title TEXT NOT NULL DEFAULT '',
            body_delta TEXT NOT NULL DEFAULT '[]',
            body_plain TEXT NOT NULL DEFAULT '',
            color TEXT NOT NULL DEFAULT 'default',
            pinned INTEGER NOT NULL DEFAULT 0,
            archived INTEGER NOT NULL DEFAULT 0,
            trashed_at INTEGER,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            dirty INTEGER NOT NULL DEFAULT 1,
            reminder_enabled INTEGER NOT NULL DEFAULT 0,
            reminder_at INTEGER,
            reminder_unit TEXT,
            reminder_interval INTEGER,
            reminder_done_until INTEGER,
            google_event_id TEXT,
            google_dirty INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE checklist_items (
            id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            note_id TEXT NOT NULL,
            text TEXT NOT NULL DEFAULT '',
            checked INTEGER NOT NULL DEFAULT 0,
            sort_order INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            dirty INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE note_images (
            id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            note_id TEXT NOT NULL,
            local_path TEXT NOT NULL DEFAULT '',
            remote_path TEXT,
            sort_order INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            dirty INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE labels (
            id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            name TEXT NOT NULL,
            color TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            dirty INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE note_labels (
            note_id TEXT NOT NULL,
            label_id TEXT NOT NULL,
            user_id TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            dirty INTEGER NOT NULL DEFAULT 1,
            PRIMARY KEY (note_id, label_id)
          )
        ''');
        await db.execute('CREATE INDEX idx_notes_user ON notes(user_id)');
        await db.execute('CREATE INDEX idx_folders_user ON folders(user_id)');
        await db.execute(
          'CREATE INDEX idx_checklist_note ON checklist_items(note_id)',
        );
        await db.execute(
          'CREATE INDEX idx_images_note ON note_images(note_id)',
        );
        await db.execute('CREATE INDEX idx_labels_user ON labels(user_id)');
        await db.execute(
          'CREATE INDEX idx_note_labels_note ON note_labels(note_id)',
        );
      },
    );
    return AppDatabase._(db);
  }

  Future<void> upsert(String table, Map<String, dynamic> values) async {
    await db.insert(
      table,
      values,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Updates an existing note only while it is still active (not in the
  /// Trash and not deleted) and reports whether a row changed.
  ///
  /// Autosave and quick actions use this instead of a full-row [upsert] so a
  /// slow in-flight save can never write `trashed_at = NULL` back over a note
  /// the user just deleted, which would bring it back to Home and folders.
  Future<bool> updateActiveNote(
    String noteId,
    Map<String, dynamic> values,
  ) async {
    final count = await db.update(
      'notes',
      values,
      where: 'id = ? AND trashed_at IS NULL AND deleted = 0',
      whereArgs: [noteId],
    );
    return count > 0;
  }

  /// Moves an active note to the Trash in place, touching only the columns
  /// that belong to trashing so concurrent edits to its content are kept.
  Future<bool> trashNoteRow(
    String noteId, {
    required int now,
    required bool googleDirty,
    bool clearFolder = false,
  }) async {
    final count = await db.update(
      'notes',
      {
        'trashed_at': now,
        'updated_at': now,
        'dirty': 1,
        'google_dirty': googleDirty ? 1 : 0,
        if (clearFolder) 'folder_id': null,
      },
      where: 'id = ? AND trashed_at IS NULL AND deleted = 0',
      whereArgs: [noteId],
    );
    return count > 0;
  }

  Future<void> upsertAll(String table, List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    final batch = db.batch();
    for (final row in rows) {
      batch.insert(table, row, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> rowsForUser(String table, String userId) {
    return db.query(table, where: 'user_id = ?', whereArgs: [userId]);
  }

  Future<List<Map<String, dynamic>>> dirtyRows(String table, String userId) {
    return db.query(
      table,
      where: 'user_id = ? AND dirty = 1',
      whereArgs: [userId],
    );
  }

  /// Clears the dirty flag for a single-id table only if the row was not
  /// modified again while the sync request was in flight.
  Future<void> clearDirty(
    String table,
    String userId,
    Map<String, int> idToUpdatedAt,
  ) async {
    if (idToUpdatedAt.isEmpty) return;
    final batch = db.batch();
    idToUpdatedAt.forEach((id, updatedAt) {
      batch.update(
        table,
        {'dirty': 0},
        where: 'id = ? AND user_id = ? AND updated_at = ?',
        whereArgs: [id, userId, updatedAt],
      );
    });
    await batch.commit(noResult: true);
  }

  Future<void> clearDirtyLink(
    String userId,
    String noteId,
    String labelId,
    int updatedAt,
  ) async {
    await db.update(
      'note_labels',
      {'dirty': 0},
      where: 'note_id = ? AND label_id = ? AND user_id = ? AND updated_at = ?',
      whereArgs: [noteId, labelId, userId, updatedAt],
    );
  }

  Future<void> deleteRow(String table, String where, List<Object?> args) async {
    await db.delete(table, where: where, whereArgs: args);
  }

  /// Updates Google Calendar bookkeeping on a note without touching its
  /// content timestamp. The row is marked dirty so the event id reaches
  /// Supabase on the next push.
  Future<void> updateNoteGoogle(
    String noteId,
    String? eventId, {
    required bool googleDirty,
  }) async {
    await db.update(
      'notes',
      {
        'google_event_id': eventId,
        'google_dirty': googleDirty ? 1 : 0,
        'dirty': 1,
      },
      where: 'id = ?',
      whereArgs: [noteId],
    );
  }

  /// Marks every note that may have (or need) a calendar event for sync.
  Future<void> markGoogleDirtyForAll(String userId) async {
    await db.update(
      'notes',
      {'google_dirty': 1, 'dirty': 1},
      where: 'user_id = ? AND (reminder_enabled = 1 OR google_event_id IS NOT NULL)',
      whereArgs: [userId],
    );
  }

  Future<void> updateImageLocalPath(String id, String localPath) async {
    await db.update(
      'note_images',
      {'local_path': localPath},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<NoteModel>> googleDirtyNotes(String userId) async {
    final rows = await db.query(
      'notes',
      where: 'user_id = ? AND google_dirty = 1',
      whereArgs: [userId],
    );
    return rows.map(NoteModel.fromDb).toList();
  }

  Future<int> pendingChangeCount(String userId) async {
    var total = 0;
    for (final table in kSyncTables) {
      final result = await db.rawQuery(
        'SELECT COUNT(*) AS c FROM $table WHERE user_id = ? AND dirty = 1',
        [userId],
      );
      total += (result.first['c'] as int?) ?? 0;
    }
    return total;
  }

  Future<void> close() => db.close();
}

const List<String> kSyncTables = [
  'folders',
  'labels',
  'notes',
  'checklist_items',
  'note_images',
  'note_labels',
];
