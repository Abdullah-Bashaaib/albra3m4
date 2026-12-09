enum StudentAttendanceStatus {
  present('حاضر'),
  absent('غائب');

  const StudentAttendanceStatus(this.label);
  final String label;
}

class StudentAttendanceRecord {
  const StudentAttendanceRecord(this.status, {this.reason = ''});

  final StudentAttendanceStatus status;
  final String reason;
}

String studentAttendanceDateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

abstract interface class StudentAttendanceStore {
  Future<Map<String, StudentAttendanceRecord>> load({
    required String schoolId,
    required String userId,
    required DateTime date,
  });

  Future<void> save({
    required String schoolId,
    required String userId,
    required DateTime date,
    required Map<String, StudentAttendanceRecord> records,
  });
}
