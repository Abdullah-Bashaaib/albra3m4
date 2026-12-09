import 'package:albra3m4/core/database/database_helper.dart';
import 'package:albra3m4/feature/attendance/domain/student_attendance_store.dart';
import 'package:sqflite/sqflite.dart';

class SqliteStudentAttendanceStore implements StudentAttendanceStore {
  const SqliteStudentAttendanceStore(this.helper);

  final DatabaseHelper helper;

  @override
  Future<Map<String, StudentAttendanceRecord>> load({
    required String schoolId,
    required String userId,
    required DateTime date,
  }) async {
    final db = await helper.database;
    final rows = await db.query(
      'student_attendance',
      where: 'school_id = ? AND saved_by = ? AND day = ?',
      whereArgs: [schoolId, userId, studentAttendanceDateKey(date)],
    );
    return {
      for (final row in rows)
        row['student_id'] as String: StudentAttendanceRecord(
          row['present'] == 1
              ? StudentAttendanceStatus.present
              : StudentAttendanceStatus.absent,
          reason: row['reason'] as String,
        ),
    };
  }

  @override
  Future<void> save({
    required String schoolId,
    required String userId,
    required DateTime date,
    required Map<String, StudentAttendanceRecord> records,
  }) async {
    final db = await helper.database;
    final day = studentAttendanceDateKey(date);
    await db.transaction((tx) async {
      final batch = tx.batch();
      for (final entry in records.entries) {
        final present = entry.value.status == StudentAttendanceStatus.present;
        batch.insert('student_attendance', {
          'school_id': schoolId,
          'saved_by': userId,
          'day': day,
          'student_id': entry.key,
          'present': present ? 1 : 0,
          'reason': present ? '' : entry.value.reason.trim(),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }
}
