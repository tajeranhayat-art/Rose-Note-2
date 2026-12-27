class Category {
  final String id;
  final String name;
  final String color;
  final int sortOrder;
  final int createdAt;
  final int updatedAt;

  const Category({
    required this.id,
    required this.name,
    this.color = '#E91E63',
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Category.fromMap(Map<String, dynamic> map) => Category(
        id: map['id'] as String,
        name: map['name'] as String,
        color: map['color'] as String? ?? '#E91E63',
        sortOrder: map['sort_order'] as int? ?? 0,
        createdAt: map['created_at'] as int,
        updatedAt: map['updated_at'] as int,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'color': color,
        'sort_order': sortOrder,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  Category copyWith(
          {String? name, String? color, int? sortOrder, int? updatedAt}) =>
      Category(
        id: id,
        name: name ?? this.name,
        color: color ?? this.color,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
