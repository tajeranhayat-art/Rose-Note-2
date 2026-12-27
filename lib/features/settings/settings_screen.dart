import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/backup_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isFa = state.locale.languageCode == 'fa';
    return Directionality(
      textDirection: isFa ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(title: Text(isFa ? 'تنظیمات' : 'Settings')),
        body: ListView(
          children: [
            _section(isFa ? 'ظاهر' : 'Appearance'),
            ListTile(
              title: Text(isFa ? 'تم' : 'Theme'),
              subtitle: Text(_themeLabel(state.settings['theme_mode'], isFa)),
              trailing: SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                      value: 'light', label: Text(isFa ? 'روشن' : 'Light')),
                  ButtonSegment(
                      value: 'dark', label: Text(isFa ? 'تاریک' : 'Dark')),
                  ButtonSegment(
                      value: 'system', label: Text(isFa ? 'سیستم' : 'System')),
                ],
                selected: {state.settings['theme_mode'] ?? 'system'},
                onSelectionChanged: (s) =>
                    state.setSetting('theme_mode', s.first),
              ),
            ),
            ListTile(
              title: Text(isFa ? 'رنگ اصلی' : 'Primary color'),
              trailing:
                  CircleAvatar(backgroundColor: state.primaryColor, radius: 14),
              onTap: () async {
                final colors = [
                  0xFFE91E63,
                  0xFF9C27B0,
                  0xFF2196F3,
                  0xFF4CAF50,
                  0xFFFF9800,
                  0xFF795548,
                  0xFF607D8B,
                ];
                final c = await showModalBottomSheet<int>(
                  context: context,
                  builder: (ctx) => Padding(
                    padding: const EdgeInsets.all(16),
                    child: Wrap(
                      spacing: 12,
                      children: colors
                          .map((c) => GestureDetector(
                                onTap: () => Navigator.pop(ctx, c),
                                child: CircleAvatar(
                                    backgroundColor: Color(c), radius: 20),
                              ))
                          .toList(),
                    ),
                  ),
                );
                if (c != null)
                  await state.setSetting('primary_color',
                      '0x${c.toRadixString(16).toUpperCase()}');
              },
            ),
            ListTile(
              title: Text(isFa ? 'نمایش یادداشت‌ها' : 'Note view'),
              trailing: SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'grid', icon: Icon(Icons.grid_view)),
                  ButtonSegment(value: 'list', icon: Icon(Icons.view_list)),
                ],
                selected: {state.noteView},
                onSelectionChanged: (s) =>
                    state.setSetting('note_view', s.first),
              ),
            ),
            ListTile(
              title: Text(isFa ? 'مرتب‌سازی' : 'Sort'),
              subtitle: Text(_sortLabel(state.noteSort, isFa)),
              onTap: () async {
                final v = await showModalBottomSheet<String>(
                  context: context,
                  builder: (ctx) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                          title:
                              Text(isFa ? 'جدیدترین ویرایش' : 'Last updated'),
                          onTap: () => Navigator.pop(ctx, 'updated_desc')),
                      ListTile(
                          title: Text(
                              isFa ? 'قدیمی‌ترین ویرایش' : 'Oldest updated'),
                          onTap: () => Navigator.pop(ctx, 'updated_asc')),
                      ListTile(
                          title:
                              Text(isFa ? 'جدیدترین ایجاد' : 'Newest created'),
                          onTap: () => Navigator.pop(ctx, 'created_desc')),
                      ListTile(
                          title: Text(isFa ? 'عنوان' : 'Title'),
                          onTap: () => Navigator.pop(ctx, 'title_asc')),
                    ],
                  ),
                );
                if (v != null) await state.setSetting('note_sort', v);
              },
            ),
            _section(isFa ? 'زبان و تقویم' : 'Language & Calendar'),
            ListTile(
              title: Text(isFa ? 'زبان' : 'Language'),
              trailing: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'fa', label: Text('فارسی')),
                  ButtonSegment(value: 'en', label: Text('English')),
                ],
                selected: {state.locale.languageCode},
                onSelectionChanged: (s) => state.setSetting('locale', s.first),
              ),
            ),
            ListTile(
              title: Text(isFa ? 'تقویم پیش‌فرض' : 'Default calendar'),
              trailing: SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                      value: 'jalali', label: Text(isFa ? 'شمسی' : 'Jalali')),
                  ButtonSegment(
                      value: 'gregorian',
                      label: Text(isFa ? 'میلادی' : 'Gregorian')),
                ],
                selected: {state.calendarType},
                onSelectionChanged: (s) =>
                    state.setSetting('calendar_type', s.first),
              ),
            ),
            _section(isFa ? 'پشتیبان‌گیری' : 'Backup'),
            SwitchListTile(
              secondary: const Icon(Icons.cloud_sync_outlined),
              title: Text(isFa ? 'پشتیبان‌گیری خودکار' : 'Automatic backup'),
              subtitle: Text(isFa ? 'در اولین اجرای برنامه پس از هر ۲۴ ساعت' : 'On first app launch after each 24-hour interval'),
              value: state.settings['auto_backup_enabled'] != 'false',
              onChanged: (v) => state.setSetting('auto_backup_enabled', v.toString()),
            ),
            ListTile(
              leading: const Icon(Icons.backup_outlined),
              title: Text(isFa ? 'ایجاد نسخه پشتیبان' : 'Create backup'),
              subtitle: Text(isFa
                  ? 'دیتابیس، تصاویر و تنظیمات'
                  : 'Database, images & settings'),
              onTap: () => _backup(context, isFa),
            ),
            ListTile(
              leading: const Icon(Icons.restore_outlined),
              title: Text(isFa ? 'بازیابی' : 'Restore'),
              subtitle: Text(isFa
                  ? 'ابتدا اعتبارسنجی می‌شود؛ داده فعلی پاک نمی‌شود مگر موفقیت'
                  : 'Validated first; current data kept unless restore succeeds'),
              onTap: () => _restore(context, state, isFa),
            ),
            _section(isFa ? 'درباره' : 'About'),
            ListTile(
              title: Text(AppConstants.appName),
              subtitle: Text('${AppConstants.slogan}\nv2.0.0'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Text(title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
      );

  String _themeLabel(String? m, bool isFa) {
    switch (m) {
      case 'light':
        return isFa ? 'روشن' : 'Light';
      case 'dark':
        return isFa ? 'تاریک' : 'Dark';
      default:
        return isFa ? 'سیستم' : 'System';
    }
  }

  String _sortLabel(String s, bool isFa) {
    switch (s) {
      case 'updated_asc':
        return isFa ? 'قدیمی‌ترین ویرایش' : 'Oldest updated';
      case 'created_desc':
        return isFa ? 'جدیدترین ایجاد' : 'Newest created';
      case 'title_asc':
        return isFa ? 'عنوان' : 'Title';
      default:
        return isFa ? 'جدیدترین ویرایش' : 'Last updated';
    }
  }

  Future<void> _backup(BuildContext context, bool isFa) async {
    try {
      final file = await BackupService().createBackup();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(isFa
                  ? 'پشتیبان ذخیره شد:\n${file.path}'
                  : 'Backup saved:\n${file.path}')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _restore(BuildContext context, AppState state, bool isFa) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result == null || result.files.single.path == null) return;
    final file = File(result.files.single.path!);
    final service = BackupService();
    try {
      await service.validateBackup(file);
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(isFa ? 'بازیابی؟' : 'Restore?'),
          content: Text(isFa
              ? 'قبل از بازیابی از داده فعلی نسخه ایمنی گرفته می‌شود. ادامه؟'
              : 'A safety copy of current data will be made first. Continue?'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(isFa ? 'لغو' : 'Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(isFa ? 'بازیابی' : 'Restore')),
          ],
        ),
      );
      if (ok != true) return;
      await service.restore(file);
      await state.init();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isFa ? 'بازیابی موفق' : 'Restore complete')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(isFa
                  ? 'بازیابی ناموفق — داده فعلی حفظ شد\n$e'
                  : 'Restore failed — current data kept\n$e')),
        );
      }
    }
  }
}
