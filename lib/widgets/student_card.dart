import 'dart:io';

import 'package:flutter/material.dart';

import '../utils/student_fields.dart';

class StudentCard extends StatefulWidget {
  final Map<String, dynamic> student;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  const StudentCard({
    super.key,
    required this.student,
    required this.onDelete,
    required this.onTap,
  });

  @override
  State<StudentCard> createState() => _StudentCardState();
}

class _StudentCardState extends State<StudentCard> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    final imagePath = StudentFields.imagePath(widget.student);
    final hasImage = StudentFields.hasImage(widget.student);
    final phone = StudentFields.phone(widget.student);

    return MouseRegion(
      onEnter: (e) => setState(() => _isHovering = true),
      onExit: (e) => setState(() => _isHovering = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: Matrix4.translationValues(0, _isHovering ? -5 : 0, 0),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(20),
          child: Card(
            elevation: _isHovering ? 8 : (Theme.of(context).brightness == Brightness.dark ? 2 : 1),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5), width: 2),
                      image: hasImage ? DecorationImage(image: FileImage(File(imagePath)), fit: BoxFit.cover) : null,
                      color: Theme.of(context).colorScheme.surface,
                    ),
                    child: !hasImage ? Icon(Icons.person, size: 40, color: Theme.of(context).colorScheme.primary) : null,
                  ),
                  const SizedBox(height: 15),
                  Text(
                    widget.student['name']?.toString() ?? 'بدون اسم',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      widget.student['grade']?.toString() ?? 'غير محدد',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (phone.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      phone,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const Spacer(),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      onPressed: widget.onDelete,
                      tooltip: 'حذف الطالب',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
