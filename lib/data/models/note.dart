import 'note_block.dart';

class Note {
  final String id;
  final String title;
  final NoteContent content;
  final String plainText;
  final int color;
  final String? categoryId;
  final bool isPinned;
  final bool isArchived;
  final bool isDeleted;
  final int? deletedAt;
  final String? linkedDate;
  final int sortOrder;
  final int createdAt;
  final int updatedAt;
  final List<String> tagIds;

  const Note({
    required this.id,
    this.title = '',
    this.content = const NoteContent(),
    this.plainText = '',
    this.color = 0xFFFFFFFF,
    this.categoryId,
    this.isPinned = false,
    this.isArchived = false,
    this.isDeleted = false,
    this.deletedAt,
    this.linkedDate,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
    this.tagIds = const [],
  });

  factory Note.fromMap(Map<String, dynamic> map,
      {List<String> tagIds = const []}) {
    return Note(
      id: map['id'] as String,
      title: map['title'] as String? ?? '',
      content: NoteContent.fromJsonString(map['content_json'] as String? ?? ''),
      plainText: map['plain_text'] as String? ?? '',
      color: map['color'] as int? ?? 0xFFFFFFFF,
      categoryId: map['category_id'] as String?,
      isPinned: (map['is_pinned'] as int? ?? 0) == 1,
      isArchived: (map['is_archived'] as int? ?? 0) == 1,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      deletedAt: map['deleted_at'] as int?,
      linkedDate: map['linked_date'] as String?,
      sortOrder: map['sort_order'] as int? ?? 0,
      createdAt: map['created_at'] as int,
      updatedAt: map['updated_at'] as int,
      tagIds: tagIds,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'content_json': content.toJsonString(),
        'plain_text': plainText,
        'color': color,
        'category_id': categoryId,
        'is_pinned': isPinned ? 1 : 0,
        'is_archived': isArchived ? 1 : 0,
        'is_deleted': isDeleted ? 1 : 0,
        'deleted_at': deletedAt,
        'linked_date': linkedDate,
        'sort_order': sortOrder,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  Note copyWith({
    String? title,
    NoteContent? content,
    String? plainText,
    int? color,
    String? categoryId,
    bool clearCategory = false,
    bool? isPinned,
    bool? isArchived,
    bool? isDeleted,
    int? deletedAt,
    String? linkedDate,
    int? sortOrder,
    int? updatedAt,
    List<String>? tagIds,
  }) {
    final newContent = content ?? this.content;
    return Note(
      id: id,
      title: title ?? this.title,
      content: newContent,
      plainText: plainText ?? newContent.toPlainText(),
      color: color ?? this.color,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
      linkedDate: linkedDate ?? this.linkedDate,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      tagIds: tagIds ?? this.tagIds,
    );
  }
}
