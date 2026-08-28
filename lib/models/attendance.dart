class Attendance {
  static const String statusPresent = 'present';
  static const String statusAbsent = 'absent';
  static const String statusLeave = 'leave';

  final int? id;
  final int studentId;
  final String date;
  final String status;

  const Attendance({
    this.id,
    required this.studentId,
    required this.date,
    required this.status,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'student_id': studentId,
      'date': date,
      'status': status,
    };
  }

  factory Attendance.fromMap(Map<String, dynamic> map) {
    return Attendance(
      id: map['id'] as int?,
      studentId: map['student_id'] as int,
      date: map['date'] as String,
      status: map['status'] as String,
    );
  }

  Attendance copyWith({
    int? id,
    int? studentId,
    String? date,
    String? status,
  }) {
    return Attendance(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      date: date ?? this.date,
      status: status ?? this.status,
    );
  }

  String get statusLabel {
    switch (status) {
      case statusPresent:
        return 'حاضر';
      case statusAbsent:
        return 'غائب';
      case statusLeave:
        return 'إجازة';
      default:
        return status;
    }
  }

  @override
  String toString() {
    return 'Attendance(id: $id, studentId: $studentId, date: $date, status: $status)';
  }
}
