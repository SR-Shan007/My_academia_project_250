class CourseModel {
  const CourseModel({
    required this.id,
    required this.code,
    required this.name,
    required this.credit,
    required this.semesterId,
    required this.teacherId,
    this.batch = '',
    this.classroomCode = '',
    this.department = '',
    this.offered = true,
    required this.createdBy,
  });

  final String id;
  final String code;
  final String name;
  final double credit;
  final String semesterId;
  final String teacherId;
  final String batch;
  final String classroomCode;
  final String department;
  final bool offered;
  final String createdBy;

  factory CourseModel.fromMap(String id, Map<String, dynamic> map) {
    final rawCredit = map['credit'];
    final credit = rawCredit is num ? rawCredit.toDouble() : 0.0;

    return CourseModel(
      id: id,
      code: (map['code'] as String? ?? '').trim(),
      name: (map['name'] as String? ?? '').trim(),
      credit: credit,
      semesterId: (map['semesterId'] as String? ?? '').trim(),
      teacherId: (map['teacherId'] as String? ?? '').trim(),
      batch: (map['batch'] as String? ?? '').trim(),
      classroomCode: (map['classroomCode'] as String? ?? '').trim(),
      department: (map['department'] as String? ?? '').trim(),
      offered: map['offered'] as bool? ?? true,
      createdBy: (map['createdBy'] as String? ?? '').trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code.trim(),
      'name': name.trim(),
      'credit': credit,
      'semesterId': semesterId.trim(),
      'teacherId': teacherId.trim(),
      'batch': batch.trim(),
      'classroomCode': classroomCode.trim(),
      'department': department.trim(),
      'offered': offered,
      'createdBy': createdBy.trim(),
    };
  }

  String get formattedCredit {
    return credit == credit.truncateToDouble()
        ? credit.toInt().toString()
        : credit.toStringAsFixed(1);
  }
}
