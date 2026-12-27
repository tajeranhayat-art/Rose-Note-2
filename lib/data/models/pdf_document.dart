class PdfDocument {
  final String id;
  final String title;
  final String filePath;
  final String? sourcePath;
  final int fileSize;
  final int lastPage;
  final int pageCount;
  final String searchableText;
  final int createdAt;
  final int updatedAt;

  const PdfDocument({
    required this.id,
    required this.title,
    required this.filePath,
    this.sourcePath,
    this.fileSize = 0,
    this.lastPage = 0,
    this.pageCount = 0,
    this.searchableText = '',
    required this.createdAt,
    required this.updatedAt,
  });

  factory PdfDocument.fromMap(Map<String, dynamic> map) => PdfDocument(
        id: map['id'] as String,
        title: map['title'] as String,
        filePath: map['file_path'] as String,
        sourcePath: map['source_path'] as String?,
        fileSize: map['file_size'] as int? ?? 0,
        lastPage: map['last_page'] as int? ?? 0,
        pageCount: map['page_count'] as int? ?? 0,
        searchableText: map['searchable_text'] as String? ?? '',
        createdAt: map['created_at'] as int,
        updatedAt: map['updated_at'] as int,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'file_path': filePath,
        'source_path': sourcePath,
        'file_size': fileSize,
        'last_page': lastPage,
        'page_count': pageCount,
        'searchable_text': searchableText,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  PdfDocument copyWith({int? lastPage, int? updatedAt}) => PdfDocument(
        id: id,
        title: title,
        filePath: filePath,
        sourcePath: sourcePath,
        fileSize: fileSize,
        lastPage: lastPage ?? this.lastPage,
        pageCount: pageCount,
        searchableText: searchableText,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
