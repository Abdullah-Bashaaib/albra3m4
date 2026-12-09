import 'package:albra3m4/feature/attendance/domain/student_attendance_store.dart';
import 'package:albra3m4/feature/auth/domain/entities/user.dart';
import 'package:albra3m4/feature/student_management/domain/entities/student_entity.dart';
import 'package:flutter/material.dart';

class StudentsAttendance extends StatefulWidget {
  const StudentsAttendance({
    super.key,
    required this.user,
    required this.currentUser,
    required this.loadRoster,
    required this.store,
    this.initialDate,
  });

  final UserEntity user;
  final UserEntity? Function() currentUser;
  final Future<List<StudentEntity>> Function() loadRoster;
  final StudentAttendanceStore store;
  final DateTime? initialDate;

  @override
  State<StudentsAttendance> createState() => _StudentsAttendanceState();
}

class _StudentsAttendanceState extends State<StudentsAttendance> {
  late DateTime _date = DateUtils.dateOnly(
    widget.initialDate ?? DateTime.now(),
  );
  var _busy = true;
  var _students = <StudentEntity>[];
  var _records = <String, StudentAttendanceRecord>{};
  final _changed = <String>{};
  String? _error;

  String get _school => widget.user.schoolId!.trim();

  bool get _mayTakeAttendance {
    final session = widget.currentUser();
    return session != null &&
        session.isActive &&
        session.role == UserRole.manager &&
        session.uid == widget.user.uid &&
        session.schoolId?.trim() == widget.user.schoolId?.trim() &&
        (session.schoolId?.trim().isNotEmpty ?? false);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!_mayTakeAttendance) {
      setState(() => _busy = false);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _students = [];
      _records = {};
      _changed.clear();
    });
    try {
      final roster = await widget.loadRoster();
      if (!mounted || !_mayTakeAttendance) return;
      final records = await widget.store.load(
        schoolId: _school,
        userId: widget.user.uid,
        date: _date,
      );
      if (!mounted || !_mayTakeAttendance) return;
      setState(() {
        _students = roster;
        _records = Map.of(records);
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'تعذّر تحميل سجل الحضور على هذا الجهاز.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickDate() async {
    if (!_mayTakeAttendance || _busy) return;
    if (_changed.isNotEmpty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('تغييرات غير محفوظة'),
          content: const Text('هل تريد تغيير التاريخ دون حفظ التعديلات؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('البقاء'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('تغيير التاريخ'),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
    }
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateUtils.dateOnly(DateTime.now()),
    );
    if (selected == null || selected == _date || !mounted) return;
    setState(() => _date = selected);
    await _load();
  }

  void _mark(StudentEntity student, StudentAttendanceStatus status) {
    if (_busy || !_mayTakeAttendance) return;
    setState(() {
      final previous = _records[student.id];
      _records[student.id] = StudentAttendanceRecord(
        status,
        reason: status == StudentAttendanceStatus.absent
            ? (previous?.reason ?? '')
            : '',
      );
      _changed.add(student.id);
    });
  }

  Future<void> _editReason(StudentEntity student) async {
    if (_busy || !_mayTakeAttendance) return;
    var reason = _records[student.id]?.reason ?? '';
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('سبب الغياب'),
        content: TextFormField(
          initialValue: reason,
          maxLength: 200,
          maxLines: 2,
          onChanged: (value) => reason = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, reason.trim()),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (saved == null || !mounted || !_mayTakeAttendance) return;
    setState(() {
      _records[student.id] = StudentAttendanceRecord(
        StudentAttendanceStatus.absent,
        reason: saved,
      );
      _changed.add(student.id);
    });
  }

  Future<void> _save() async {
    if (_busy || !_mayTakeAttendance || _changed.isEmpty) return;
    setState(() => _busy = true);
    try {
      await widget.store.save(
        schoolId: _school,
        userId: widget.user.uid,
        date: _date,
        records: {for (final id in _changed) id: _records[id]!},
      );
      if (!mounted || !_mayTakeAttendance) return;
      setState(_changed.clear);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('تم حفظ الحضور على هذا الجهاز.')),
        );
    } catch (_) {
      if (mounted && _mayTakeAttendance) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لم يُحفظ الحضور. حاول مرة أخرى.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_mayTakeAttendance) {
      return Scaffold(
        appBar: AppBar(title: const Text('حضور الطلاب')),
        body: const Center(
          child: Text('يلزم حساب مديرة نشط مرتبط بروضة لعرض التحضير.'),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('حضور الطلاب')),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: _busy || _changed.isEmpty ? null : _save,
            child: const Text('حفظ التحضير'),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'يُحفظ التحضير محليًا في هذا الجهاز لهذا الحساب. لا تتم مزامنته مع أجهزة أخرى.',
                textAlign: TextAlign.center,
              ),
            ),
            TextButton.icon(
              onPressed: _busy ? null : _pickDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(studentAttendanceDateKey(_date)),
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_error != null)
              TextButton(onPressed: _load, child: Text('$_error أعد المحاولة'))
            else if (_students.isEmpty && !_busy)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'لا يوجد طلاب محفوظون على هذا الجهاز. افتحي إدارة الطلاب أولًا لتحميل القائمة.',
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: _students.length,
                  itemBuilder: (context, index) {
                    final student = _students[index];
                    return ListTile(
                      title: Text(student.fullName),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(student.classroom.shortLabel),
                          if (_records[student.id]?.status ==
                              StudentAttendanceStatus.absent)
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => _editReason(student),
                              child: Text(
                                _records[student.id]!.reason.isEmpty
                                    ? 'إضافة سبب الغياب'
                                    : _records[student.id]!.reason,
                              ),
                            ),
                        ],
                      ),
                      trailing: DropdownButton<StudentAttendanceStatus>(
                        key: ValueKey('mark-${student.id}'),
                        value: _records[student.id]?.status,
                        hint: const Text('لم يُحضّر'),
                        items: [
                          for (final status in StudentAttendanceStatus.values)
                            DropdownMenuItem(
                              value: status,
                              child: Text(status.label),
                            ),
                        ],
                        onChanged: _busy
                            ? null
                            : (status) {
                                if (status != null) _mark(student, status);
                              },
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
