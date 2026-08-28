import 'dart:convert';
import 'dart:io';

class StudentFields {
  static Map<String, dynamic> extraInfo(Map<String, dynamic> student) {
    final raw = student['extra_info'];
    if (raw == null || raw.toString().isEmpty) return {};
    try {
      final decoded = jsonDecode(raw.toString());
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return {};
  }

  static String imagePath(Map<String, dynamic> student) {
    final fromColumn = student['image_path']?.toString() ?? '';
    if (fromColumn.isNotEmpty) return fromColumn;
    return extraInfo(student)['image_path']?.toString() ?? '';
  }

  static bool hasImage(Map<String, dynamic> student) {
    final path = imagePath(student);
    return path.isNotEmpty && File(path).existsSync();
  }

  static String phone(Map<String, dynamic> student) {
    final fromColumn = student['phone']?.toString() ?? '';
    if (fromColumn.isNotEmpty) return fromColumn;
    final extra = extraInfo(student);
    return extra['parent_phone']?.toString() ?? extra['phone']?.toString() ?? '';
  }

  static String registrationDate(Map<String, dynamic> student) {
    final fromColumn = student['registration_date']?.toString() ?? '';
    if (fromColumn.isNotEmpty) return fromColumn;
    return extraInfo(student)['registration_date']?.toString() ?? '';
  }

  static double courseFee(Map<String, dynamic> student) {
    final value = student['course_fee'];
    if (value is num) return value.toDouble();
    final extra = extraInfo(student)['course_fee'];
    return extra is num ? extra.toDouble() : 0;
  }

  static String notes(Map<String, dynamic> student) {
    final fromColumn = student['notes']?.toString() ?? '';
    if (fromColumn.isNotEmpty) return fromColumn;
    return extraInfo(student)['notes']?.toString() ?? '';
  }
}
