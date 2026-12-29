const Object _unset = Object();

int _asInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is bool) return v ? 1 : 0;
  return int.tryParse('$v') ?? 0;
}

int? _asIntOrNull(dynamic v) => v == null ? null : _asInt(v);

bool _asBool(dynamic v) => v == true || v == 1 || v == '1' || v == 'true';

String _asString(dynamic v) => v?.toString() ?? '';

T _cast<T>(Object? value) => value as T;

/// Keys for note/folder/label colors. `default` is only used by notes.
const List<String> kColorKeys = [
  'default',
  'lime',
  'yellow',
  'peach',
  'pink',
  'sky',
  'lavender',
  'mint',
];

const List<String> kAccentColorKeys = [
  'lime',
  'yellow',
  'peach',
  'pink',
  'sky',
  'lavender',
  'mint',
];

class FolderModel {
  const FolderModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
    this.deleted = false,
    this.dirty = false,
  });

  final String id;
  final String userId;
  final String name;
  final String color;
  final int createdAt;
  final int updatedAt;
  final bool deleted;
  final bool dirty;

  FolderModel copyWith({
    String? name,
    String? color,
    int? updatedAt,
    bool? deleted,
    bool? dirty,
  }) => FolderModel(
    id: id,
    userId: userId,
    name: name ?? this.name,
    color: color ?? this.color,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deleted: deleted ?? this.deleted,
    dirty: dirty ?? this.dirty,
  );

  Map<String, dynamic> toDb() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'color': color,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted': deleted ? 1 : 0,
    'dirty': dirty ? 1 : 0,
  };

  Map<String, dynamic> toRemote() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'color': color,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted': deleted,
  };

  factory FolderModel.fromDb(Map<String, dynamic> m) => FolderModel(
    id: _asString(m['id']),
    userId: _asString(m['user_id']),
    name: _asString(m['name']),
    color: _asString(m['color']).isEmpty ? 'lime' : _asString(m['color']),
    createdAt: _asInt(m['created_at']),
    updatedAt: _asInt(m['updated_at']),
    deleted: _asBool(m['deleted']),
    dirty: _asBool(m['dirty']),
  );

  factory FolderModel.fromRemote(Map<String, dynamic> m) =>
      FolderModel.fromDb({...m, 'dirty': false});
}

class NoteModel {
  const NoteModel({
    required this.id,
    required this.userId,
    this.folderId,
    this.title = '',
    this.bodyDelta = '[]',
    this.bodyPlain = '',
    this.color = 'default',
    this.pinned = false,
    this.archived = false,
    this.trashedAt,
    required this.createdAt,
    required this.updatedAt,
    this.deleted = false,
    this.dirty = false,
    this.reminderEnabled = false,
    this.reminderAt,
    this.reminderUnit,
    this.reminderInterval,
    this.reminderDoneUntil,
    this.googleEventId,
    this.googleDirty = false,
  });

  final String id;
  final String userId;
  final String? folderId;
  final String title;
  final String bodyDelta;
  final String bodyPlain;
  final String color;
  final bool pinned;
  final bool archived;
  final int? trashedAt;
  final int createdAt;
  final int updatedAt;
  final bool deleted;
  final bool dirty;

  final bool reminderEnabled;
  final int? reminderAt;
  final String? reminderUnit;
  final int? reminderInterval;
  final int? reminderDoneUntil;
  final String? googleEventId;
  final bool googleDirty;

  bool get hasReminderSettings =>
      reminderAt != null && reminderUnit != null && reminderInterval != null;

  NoteModel copyWith({
    Object? folderId = _unset,
    String? title,
    String? bodyDelta,
    String? bodyPlain,
    String? color,
    bool? pinned,
    bool? archived,
    Object? trashedAt = _unset,
    int? updatedAt,
    bool? deleted,
    bool? dirty,
    bool? reminderEnabled,
    Object? reminderAt = _unset,
    Object? reminderUnit = _unset,
    Object? reminderInterval = _unset,
    Object? reminderDoneUntil = _unset,
    Object? googleEventId = _unset,
    bool? googleDirty,
  }) => NoteModel(
    id: id,
    userId: userId,
    folderId: identical(folderId, _unset)
        ? this.folderId
        : _cast<String?>(folderId),
    title: title ?? this.title,
    bodyDelta: bodyDelta ?? this.bodyDelta,
    bodyPlain: bodyPlain ?? this.bodyPlain,
    color: color ?? this.color,
    pinned: pinned ?? this.pinned,
    archived: archived ?? this.archived,
    trashedAt: identical(trashedAt, _unset)
        ? this.trashedAt
        : _cast<int?>(trashedAt),
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deleted: deleted ?? this.deleted,
    dirty: dirty ?? this.dirty,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    reminderAt: identical(reminderAt, _unset)
        ? this.reminderAt
        : _cast<int?>(reminderAt),
    reminderUnit: identical(reminderUnit, _unset)
        ? this.reminderUnit
        : _cast<String?>(reminderUnit),
    reminderInterval: identical(reminderInterval, _unset)
        ? this.reminderInterval
        : _cast<int?>(reminderInterval),
    reminderDoneUntil: identical(reminderDoneUntil, _unset)
        ? this.reminderDoneUntil
        : _cast<int?>(reminderDoneUntil),
    googleEventId: identical(googleEventId, _unset)
        ? this.googleEventId
        : _cast<String?>(googleEventId),
    googleDirty: googleDirty ?? this.googleDirty,
  );

  Map<String, dynamic> toDb() => {
    'id': id,
    'user_id': userId,
    'folder_id': folderId,
    'title': title,
    'body_delta': bodyDelta,
    'body_plain': bodyPlain,
    'color': color,
    'pinned': pinned ? 1 : 0,
    'archived': archived ? 1 : 0,
    'trashed_at': trashedAt,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted': deleted ? 1 : 0,
    'dirty': dirty ? 1 : 0,
    'reminder_enabled': reminderEnabled ? 1 : 0,
    'reminder_at': reminderAt,
    'reminder_unit': reminderUnit,
    'reminder_interval': reminderInterval,
    'reminder_done_until': reminderDoneUntil,
    'google_event_id': googleEventId,
    'google_dirty': googleDirty ? 1 : 0,
  };

  Map<String, dynamic> toRemote() => {
    'id': id,
    'user_id': userId,
    'folder_id': folderId,
    'title': title,
    'body_delta': bodyDelta,
    'body_plain': bodyPlain,
    'color': color,
    'pinned': pinned,
    'archived': archived,
    'trashed_at': trashedAt,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted': deleted,
    'reminder_enabled': reminderEnabled,
    'reminder_at': reminderAt,
    'reminder_unit': reminderUnit,
    'reminder_interval': reminderInterval,
    'reminder_done_until': reminderDoneUntil,
    'google_event_id': googleEventId,
    'google_dirty': googleDirty,
  };

  factory NoteModel.fromDb(Map<String, dynamic> m) => NoteModel(
    id: _asString(m['id']),
    userId: _asString(m['user_id']),
    folderId: m['folder_id'] == null ? null : _asString(m['folder_id']),
    title: _asString(m['title']),
    bodyDelta: _asString(m['body_delta']).isEmpty
        ? '[]'
        : _asString(m['body_delta']),
    bodyPlain: _asString(m['body_plain']),
    color: _asString(m['color']).isEmpty ? 'default' : _asString(m['color']),
    pinned: _asBool(m['pinned']),
    archived: _asBool(m['archived']),
    trashedAt: _asIntOrNull(m['trashed_at']),
    createdAt: _asInt(m['created_at']),
    updatedAt: _asInt(m['updated_at']),
    deleted: _asBool(m['deleted']),
    dirty: _asBool(m['dirty']),
    reminderEnabled: _asBool(m['reminder_enabled']),
    reminderAt: _asIntOrNull(m['reminder_at']),
    reminderUnit: m['reminder_unit'] == null
        ? null
        : _asString(m['reminder_unit']),
    reminderInterval: _asIntOrNull(m['reminder_interval']),
    reminderDoneUntil: _asIntOrNull(m['reminder_done_until']),
    googleEventId: m['google_event_id'] == null
        ? null
        : _asString(m['google_event_id']),
    googleDirty: _asBool(m['google_dirty']),
  );

  factory NoteModel.fromRemote(Map<String, dynamic> m) =>
      NoteModel.fromDb({...m, 'dirty': false});
}

class ChecklistItemModel {
  const ChecklistItemModel({
    required this.id,
    required this.userId,
    required this.noteId,
    this.text = '',
    this.checked = false,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
    this.deleted = false,
    this.dirty = false,
  });

  final String id;
  final String userId;
  final String noteId;
  final String text;
  final bool checked;
  final int sortOrder;
  final int createdAt;
  final int updatedAt;
  final bool deleted;
  final bool dirty;

  ChecklistItemModel copyWith({
    String? text,
    bool? checked,
    int? sortOrder,
    int? updatedAt,
    bool? deleted,
    bool? dirty,
  }) => ChecklistItemModel(
    id: id,
    userId: userId,
    noteId: noteId,
    text: text ?? this.text,
    checked: checked ?? this.checked,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deleted: deleted ?? this.deleted,
    dirty: dirty ?? this.dirty,
  );

  Map<String, dynamic> toDb() => {
    'id': id,
    'user_id': userId,
    'note_id': noteId,
    'text': text,
    'checked': checked ? 1 : 0,
    'sort_order': sortOrder,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted': deleted ? 1 : 0,
    'dirty': dirty ? 1 : 0,
  };

  Map<String, dynamic> toRemote() => {
    'id': id,
    'user_id': userId,
    'note_id': noteId,
    'text': text,
    'checked': checked,
    'sort_order': sortOrder,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted': deleted,
  };

  factory ChecklistItemModel.fromDb(Map<String, dynamic> m) =>
      ChecklistItemModel(
        id: _asString(m['id']),
        userId: _asString(m['user_id']),
        noteId: _asString(m['note_id']),
        text: _asString(m['text']),
        checked: _asBool(m['checked']),
        sortOrder: _asInt(m['sort_order']),
        createdAt: _asInt(m['created_at']),
        updatedAt: _asInt(m['updated_at']),
        deleted: _asBool(m['deleted']),
        dirty: _asBool(m['dirty']),
      );

  factory ChecklistItemModel.fromRemote(Map<String, dynamic> m) =>
      ChecklistItemModel.fromDb({...m, 'dirty': false});
}

class NoteImageModel {
  const NoteImageModel({
    required this.id,
    required this.userId,
    required this.noteId,
    required this.localPath,
    this.remotePath,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
    this.deleted = false,
    this.dirty = false,
  });

  final String id;
  final String userId;
  final String noteId;
  final String localPath;
  final String? remotePath;
  final int sortOrder;
  final int createdAt;
  final int updatedAt;
  final bool deleted;
  final bool dirty;

  NoteImageModel copyWith({
    String? localPath,
    Object? remotePath = _unset,
    int? sortOrder,
    int? updatedAt,
    bool? deleted,
    bool? dirty,
  }) => NoteImageModel(
    id: id,
    userId: userId,
    noteId: noteId,
    localPath: localPath ?? this.localPath,
    remotePath: identical(remotePath, _unset)
        ? this.remotePath
        : _cast<String?>(remotePath),
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deleted: deleted ?? this.deleted,
    dirty: dirty ?? this.dirty,
  );

  Map<String, dynamic> toDb() => {
    'id': id,
    'user_id': userId,
    'note_id': noteId,
    'local_path': localPath,
    'remote_path': remotePath,
    'sort_order': sortOrder,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted': deleted ? 1 : 0,
    'dirty': dirty ? 1 : 0,
  };

  Map<String, dynamic> toRemote() => {
    'id': id,
    'user_id': userId,
    'note_id': noteId,
    'remote_path': remotePath,
    'sort_order': sortOrder,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted': deleted,
  };

  factory NoteImageModel.fromDb(Map<String, dynamic> m) => NoteImageModel(
    id: _asString(m['id']),
    userId: _asString(m['user_id']),
    noteId: _asString(m['note_id']),
    localPath: _asString(m['local_path']),
    remotePath: m['remote_path'] == null ? null : _asString(m['remote_path']),
    sortOrder: _asInt(m['sort_order']),
    createdAt: _asInt(m['created_at']),
    updatedAt: _asInt(m['updated_at']),
    deleted: _asBool(m['deleted']),
    dirty: _asBool(m['dirty']),
  );

  factory NoteImageModel.fromRemote(Map<String, dynamic> m) =>
      NoteImageModel.fromDb({...m, 'local_path': '', 'dirty': false});
}

class LabelModel {
  const LabelModel({
    required this.id,
    required this.userId,
    required this.name,
    this.color = 'lime',
    required this.createdAt,
    required this.updatedAt,
    this.deleted = false,
    this.dirty = false,
  });

  final String id;
  final String userId;
  final String name;
  final String color;
  final int createdAt;
  final int updatedAt;
  final bool deleted;
  final bool dirty;

  LabelModel copyWith({
    String? name,
    String? color,
    int? updatedAt,
    bool? deleted,
    bool? dirty,
  }) => LabelModel(
    id: id,
    userId: userId,
    name: name ?? this.name,
    color: color ?? this.color,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deleted: deleted ?? this.deleted,
    dirty: dirty ?? this.dirty,
  );

  Map<String, dynamic> toDb() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'color': color,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted': deleted ? 1 : 0,
    'dirty': dirty ? 1 : 0,
  };

  Map<String, dynamic> toRemote() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'color': color,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted': deleted,
  };

  factory LabelModel.fromDb(Map<String, dynamic> m) => LabelModel(
    id: _asString(m['id']),
    userId: _asString(m['user_id']),
    name: _asString(m['name']),
    color: _asString(m['color']).isEmpty ? 'lime' : _asString(m['color']),
    createdAt: _asInt(m['created_at']),
    updatedAt: _asInt(m['updated_at']),
    deleted: _asBool(m['deleted']),
    dirty: _asBool(m['dirty']),
  );

  factory LabelModel.fromRemote(Map<String, dynamic> m) =>
      LabelModel.fromDb({...m, 'dirty': false});
}

class NoteLabelModel {
  const NoteLabelModel({
    required this.noteId,
    required this.labelId,
    required this.userId,
    required this.createdAt,
    required this.updatedAt,
    this.deleted = false,
    this.dirty = false,
  });

  final String noteId;
  final String labelId;
  final String userId;
  final int createdAt;
  final int updatedAt;
  final bool deleted;
  final bool dirty;

  NoteLabelModel copyWith({int? updatedAt, bool? deleted, bool? dirty}) =>
      NoteLabelModel(
        noteId: noteId,
        labelId: labelId,
        userId: userId,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deleted: deleted ?? this.deleted,
        dirty: dirty ?? this.dirty,
      );

  Map<String, dynamic> toDb() => {
    'note_id': noteId,
    'label_id': labelId,
    'user_id': userId,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted': deleted ? 1 : 0,
    'dirty': dirty ? 1 : 0,
  };

  Map<String, dynamic> toRemote() => {
    'note_id': noteId,
    'label_id': labelId,
    'user_id': userId,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted': deleted,
  };

  factory NoteLabelModel.fromDb(Map<String, dynamic> m) => NoteLabelModel(
    noteId: _asString(m['note_id']),
    labelId: _asString(m['label_id']),
    userId: _asString(m['user_id']),
    createdAt: _asInt(m['created_at']),
    updatedAt: _asInt(m['updated_at']),
    deleted: _asBool(m['deleted']),
    dirty: _asBool(m['dirty']),
  );

  factory NoteLabelModel.fromRemote(Map<String, dynamic> m) =>
      NoteLabelModel.fromDb({...m, 'dirty': false});
}

/// Signed-in user shown in the UI.
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    this.name,
    this.photoUrl,
  });

  final String id;
  final String email;
  final String? name;
  final String? photoUrl;
}
