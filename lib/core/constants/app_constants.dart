class AppConstants {
  static const String appName = 'ROSE NOTE';
  static const String slogan = 'Your Notes, Your World';
  static const String dbName = 'rose_note.db';
  static const int dbVersion = 2;
  static const String contentSchemaVersion = '1.0';

  static const List<Map<String, String>> defaultCategories = [
    {'name': 'شخصی', 'color': '#E91E63'},
    {'name': 'کاری', 'color': '#2196F3'},
    {'name': 'ایده‌ها', 'color': '#9C27B0'},
    {'name': 'خرید', 'color': '#4CAF50'},
  ];

  static const List<int> noteColors = [
    0xFFFFFFFF,
    0xFFFFF8E1,
    0xFFE8F5E9,
    0xFFE3F2FD,
    0xFFFCE4EC,
    0xFFF3E5F5,
    0xFFFFEBEE,
    0xFFE0F7FA,
    0xFFFFF3E0,
    0xFFEFEBE9,
  ];
}
