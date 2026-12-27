# Changelog

## 2.0.0 — ROSE NOTE V2

### Added
- Ordered note blocks for text, images and file attachments; reorder and delete blocks.
- TXT import as editable text; PDF/DOCX stored as note attachments and opened by compatible apps.
- Additive SQLite migration from schema 1 to 2; no destructive table rebuild.
- Task parent/child relations, note links, reminder preferences and completion timestamps.
- Named recurrence patterns with active/inactive state, editing and assignment to tasks.
- Automatic generation of the next recurring task after completion.
- Two task notifications: before due time and at due time; cancel notifications on completion/deletion.
- Monthly, weekly and daily calendar views with task markers and selected-day list.
- Today/upcoming/overdue/completed task groups and a compact dashboard.
- Automatic daily backup on app launch and 30-day trash cleanup.
- Backup now includes note attachments.

### Preserved
- Android applicationId `com.rosenote.rose_note`.
- Existing SQLite note/task records and legacy priority column.
- ROSE NOTE theme, fonts, RTL and offline-first storage.

### Known follow-up work
- Encrypted note lock/biometric unlock, in-app PDF/DOCX viewing, PDF/Word/Excel export,
  Jalali date picker in task forms, OCR and full recurrence limits need additional implementation
  and device-level validation before public release.
