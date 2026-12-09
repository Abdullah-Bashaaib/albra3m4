import 'package:albra3m4/feature/attendance/domain/student_attendance_store.dart';
import 'package:albra3m4/feature/attendance/presentation/pages/students_attendance.dart';
import 'package:albra3m4/feature/auth/domain/entities/user.dart';
import 'package:albra3m4/feature/student_management/domain/entities/student_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAttendanceStore implements StudentAttendanceStore {
  final entries =
      <(String, String, String), Map<String, StudentAttendanceRecord>>{};
  var failSave = false;

  @override
  Future<Map<String, StudentAttendanceRecord>> load({
    required String schoolId,
    required String userId,
    required DateTime date,
  }) async =>
      Map.of(entries[(schoolId, userId, studentAttendanceDateKey(date))] ?? {});

  @override
  Future<void> save({
    required String schoolId,
    required String userId,
    required DateTime date,
    required Map<String, StudentAttendanceRecord> records,
  }) async {
    if (failSave) throw StateError('local write failed');
    entries
        .putIfAbsent((
          schoolId,
          userId,
          studentAttendanceDateKey(date),
        ), () => {})
        .addAll(records);
  }
}

void main() {
  final date = DateTime(2026, 11, 4);
  final manager = UserEntity(
    uid: 'manager',
    schoolId: 'school',
    fullName: 'مديرة',
    email: 'manager@example.invalid',
    role: UserRole.manager,
    isVerified: true,
    isActive: true,
    createdAt: date,
  );
  final student = StudentEntity(
    id: 'student',
    fullName: 'طالب تجريبي',
    gender: StudentGender.male,
    birthDate: DateTime(2020),
    classroom: KindergartenClass.kg2,
    createdAt: date,
  );

  Widget page(FakeAttendanceStore store, UserEntity session, {DateTime? day}) =>
      MaterialApp(
        home: StudentsAttendance(
          key: ValueKey((session.role, day)),
          user: session,
          currentUser: () => session,
          loadRoster: () async => [student],
          store: store,
          initialDate: day ?? date,
        ),
      );

  Future<void> mark(WidgetTester tester, String status) async {
    await tester.tap(find.byKey(const ValueKey('mark-student')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(status).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ التحضير'));
    await tester.pumpAndSettle();
  }

  test('attendance keys preserve the selected local calendar day', () {
    expect(studentAttendanceDateKey(date), '2026-11-04');
  });

  testWidgets('saving and correcting one day uses the same record', (
    tester,
  ) async {
    final store = FakeAttendanceStore();
    await tester.pumpWidget(page(store, manager));
    await tester.pumpAndSettle();
    expect(find.text('لم يُحضّر'), findsOneWidget);
    await mark(tester, 'غائب');
    await mark(tester, 'حاضر');
    expect(store.entries.length, 1);
    expect(store.entries.values.single.length, 1);
    expect(
      store.entries.values.single['student']!.status,
      StudentAttendanceStatus.present,
    );

    await tester.pumpWidget(page(store, manager, day: DateTime(2026, 11, 5)));
    await tester.pumpAndSettle();
    expect(find.text('لم يُحضّر'), findsOneWidget);
    await tester.pumpWidget(page(store, manager));
    await tester.pumpAndSettle();
    expect(find.text('حاضر'), findsOneWidget);
  });

  testWidgets('does not claim success when saving fails or allow a teacher', (
    tester,
  ) async {
    final store = FakeAttendanceStore()..failSave = true;
    await tester.pumpWidget(page(store, manager));
    await tester.pumpAndSettle();
    await mark(tester, 'غائب');
    expect(find.text('لم يُحفظ الحضور. حاول مرة أخرى.'), findsOneWidget);
    expect(store.entries, isEmpty);
    await tester.pumpWidget(
      page(store, manager.copyWith(role: UserRole.teacher)),
    );
    await tester.pumpAndSettle();
    expect(find.text('طالب تجريبي'), findsNothing);
  });
}
