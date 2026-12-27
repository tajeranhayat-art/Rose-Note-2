class Tag {
  final String id;
  final String name;
  final String color;
  final int createdAt;

  const Tag({
    required this.id,
    required this.name,
    this.color = '#607D8B',
    required this.createdAt,
  });

  factory Tag.fromMap(Map<String, dynamic> map) => Tag(
        id: map['id'] as String,
        name: map['name'] as String,
        color: map['color'] as String? ?? '#607D8B',
        createdAt: map['created_at'] as int,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'color': color,
        'created_at': createdAt,
      };
}
