import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config.dart';
import '../data/database.dart';
import '../data/models.dart';

/// Syncs the local SQLite database with Supabase.
///
/// Strategy: push every locally modified row first (parents before children),
/// then pull the full dataset and resolve conflicts using last-write-wins on
/// `updated_at` (with dirty local rows winning ties).
class SyncService {
  SyncService({required this.db, required this.client});

  final AppDatabase db;
  final SupabaseClient client;

  static const int _pageSize = 500;
  static const int _chunkSize = 100;

  Future<void> sync(String userId) async {
    await _push(userId);
    await _pull(userId);
  }

  // ---------------------------------------------------------------------------
  // Push
  // ---------------------------------------------------------------------------

  Future<void> _push(String userId) async {
    await _pushFolders(userId);
    await _pushLabels(userId);
    await _pushNotes(userId);
    await _pushChecklistItems(userId);
    await _pushImages(userId);
    await _pushNoteLabels(userId);
  }

  Future<void> _pushFolders(String userId) async {
    final rows = await db.dirtyRows('folders', userId);
    final models = rows.map(FolderModel.fromDb).toList();
    await _upsertModels(
      table: 'folders',
      userId: userId,
      models: models,
      idOf: (m) => m.id,
      updatedAtOf: (m) => m.updatedAt,
      toRemote: (m) => m.toRemote(),
    );
  }

  Future<void> _pushLabels(String userId) async {
    final rows = await db.dirtyRows('labels', userId);
    final models = rows.map(LabelModel.fromDb).toList();
    await _upsertModels(
      table: 'labels',
      userId: userId,
      models: models,
      idOf: (m) => m.id,
      updatedAtOf: (m) => m.updatedAt,
      toRemote: (m) => m.toRemote(),
    );
  }

  Future<void> _pushNotes(String userId) async {
    final rows = await db.dirtyRows('notes', userId);
    final models = rows.map(NoteModel.fromDb).toList();
    await _upsertModels(
      table: 'notes',
      userId: userId,
      models: models,
      idOf: (m) => m.id,
      updatedAtOf: (m) => m.updatedAt,
      toRemote: (m) => m.toRemote(),
    );
  }

  Future<void> _pushChecklistItems(String userId) async {
    final rows = await db.dirtyRows('checklist_items', userId);
    final models = rows.map(ChecklistItemModel.fromDb).toList();
    await _upsertModels(
      table: 'checklist_items',
      userId: userId,
      models: models,
      idOf: (m) => m.id,
      updatedAtOf: (m) => m.updatedAt,
      toRemote: (m) => m.toRemote(),
    );
  }

  Future<void> _pushNoteLabels(String userId) async {
    final rows = await db.dirtyRows('note_labels', userId);
    if (rows.isEmpty) return;
    final models = rows.map(NoteLabelModel.fromDb).toList();
    for (var i = 0; i < models.length; i += _chunkSize) {
      final slice = models.sublist(i, math.min(i + _chunkSize, models.length));
      await client
          .from('note_labels')
          .upsert(
            slice.map((m) => m.toRemote()).toList(),
            onConflict: 'note_id,label_id',
          );
      for (final m in slice) {
        await db.clearDirtyLink(userId, m.noteId, m.labelId, m.updatedAt);
      }
    }
  }

  Future<void> _upsertModels<T>({
    required String table,
    required String userId,
    required List<T> models,
    required String Function(T) idOf,
    required int Function(T) updatedAtOf,
    required Map<String, dynamic> Function(T) toRemote,
  }) async {
    if (models.isEmpty) return;
    for (var i = 0; i < models.length; i += _chunkSize) {
      final slice = models.sublist(i, math.min(i + _chunkSize, models.length));
      await client.from(table).upsert(slice.map(toRemote).toList());
      await db.clearDirty(table, userId, {
        for (final m in slice) idOf(m): updatedAtOf(m),
      });
    }
  }

  Future<void> _pushImages(String userId) async {
    final rows = await db.dirtyRows('note_images', userId);
    if (rows.isEmpty) return;
    final bucket = client.storage.from(AppConfig.imageBucket);
    for (final row in rows.map(NoteImageModel.fromDb)) {
      var image = row;
      if (!image.deleted && image.remotePath == null) {
        final file = File(image.localPath);
        if (image.localPath.isEmpty || !await file.exists()) {
          // File not available on this device yet; keep dirty and retry later.
          continue;
        }
        final ext = p.extension(image.localPath).isEmpty
            ? '.jpg'
            : p.extension(image.localPath).toLowerCase();
        final remotePath = '$userId/${image.id}$ext';
        await bucket.uploadBinary(
          remotePath,
          await file.readAsBytes(),
          fileOptions: FileOptions(
            upsert: true,
            contentType: _contentType(ext),
          ),
        );
        image = image.copyWith(remotePath: remotePath);
        await db.db.update(
          'note_images',
          {'remote_path': remotePath},
          where: 'id = ?',
          whereArgs: [image.id],
        );
      }
      await client.from('note_images').upsert(image.toRemote());
      await db.clearDirty('note_images', userId, {image.id: image.updatedAt});
      if (image.deleted && image.remotePath != null) {
        try {
          await bucket.remove([image.remotePath!]);
        } catch (_) {
          // The database row is already synced; a leftover file is harmless.
        }
      }
    }
  }

  static String _contentType(String ext) {
    switch (ext) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.gif':
        return 'image/gif';
      case '.heic':
        return 'image/heic';
      case '.heif':
        return 'image/heif';
      default:
        return 'image/jpeg';
    }
  }

  // ---------------------------------------------------------------------------
  // Pull
  // ---------------------------------------------------------------------------

  Future<void> _pull(String userId) async {
    for (final table in kSyncTables) {
      await _pullTable(table, userId);
    }
  }

  Future<List<Map<String, dynamic>>> _fetchAll(
    String table,
    String userId,
  ) async {
    final orderColumn = table == 'note_labels' ? 'note_id' : 'id';
    final all = <Map<String, dynamic>>[];
    var from = 0;
    while (true) {
      final rows = await client
          .from(table)
          .select()
          .eq('user_id', userId)
          .order('updated_at', ascending: true)
          .order(orderColumn, ascending: true)
          .range(from, from + _pageSize - 1);
      all.addAll(rows);
      if (rows.length < _pageSize) break;
      from += _pageSize;
    }
    return all;
  }

  Future<void> _pullTable(String table, String userId) async {
    final remoteRows = await _fetchAll(table, userId);
    if (remoteRows.isEmpty) return;
    final localRows = await db.rowsForUser(table, userId);
    final localByKey = <String, Map<String, dynamic>>{
      for (final row in localRows) _keyOf(table, row): row,
    };

    final writes = <Map<String, dynamic>>[];
    for (final remote in remoteRows) {
      final normalized = _normalizeRemote(table, remote);
      final local = localByKey[_keyOf(table, normalized)];
      if (local == null) {
        writes.add({...normalized, 'dirty': 0});
        continue;
      }
      final localDirty = _truthy(local['dirty']);
      final localUpdated = (local['updated_at'] as num?)?.toInt() ?? 0;
      final remoteUpdated = (normalized['updated_at'] as num?)?.toInt() ?? 0;
      if (localDirty && localUpdated >= remoteUpdated) {
        // Local change is newer (or not pushed yet): keep it.
        continue;
      }
      final merged = <String, dynamic>{...normalized, 'dirty': 0};
      if (table == 'note_images') {
        // Local files are device-specific and never come from the server.
        merged['local_path'] = local['local_path'] ?? '';
      }
      writes.add(merged);
    }

    if (writes.isEmpty) return;
    await db.db.transaction((txn) async {
      for (final row in writes) {
        await txn.insert(
          table,
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  static String _keyOf(String table, Map<String, dynamic> row) {
    if (table == 'note_labels') {
      return '${row['note_id']}::${row['label_id']}';
    }
    return '${row['id']}';
  }

  static bool _truthy(dynamic value) =>
      value == true || value == 1 || value == '1' || value == 'true';

  static Map<String, dynamic> _normalizeRemote(
    String table,
    Map<String, dynamic> row,
  ) {
    switch (table) {
      case 'folders':
        return FolderModel.fromRemote(row).toDb();
      case 'labels':
        return LabelModel.fromRemote(row).toDb();
      case 'notes':
        return NoteModel.fromRemote(row).toDb();
      case 'checklist_items':
        return ChecklistItemModel.fromRemote(row).toDb();
      case 'note_images':
        return NoteImageModel.fromRemote(row).toDb();
      case 'note_labels':
        return NoteLabelModel.fromRemote(row).toDb();
    }
    throw ArgumentError.value(table, 'table');
  }

  /// Downloads a note image from the private storage bucket.
  Future<Uint8List> downloadImage(String remotePath) {
    return client.storage.from(AppConfig.imageBucket).download(remotePath);
  }
}
