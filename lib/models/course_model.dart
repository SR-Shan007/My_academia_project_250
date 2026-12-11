import '../core/constants.dart';

class CourseMaterial {
  const CourseMaterial({
    required this.title,
    required this.type,
    required this.url,
  });

  final String title;
  final String type;
  final String url;

  factory CourseMaterial.fromMap(Map<String, dynamic> map) {
    return CourseMaterial(
      title: (map['title'] as String? ?? '').trim(),
      type: (map['type'] as String? ?? MaterialTypes.book).trim(),
      url: (map['url'] as String? ?? '').trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title.trim(),
      'type': type,
      'url': url.trim(),
    };
  }
}

class CourseModel {
  const CourseModel({
    required this.id,
    required this.name,
    required this.code,
    required this.credit,
    required this.teacherId,
    this.classroomCode = '',
    this.resultUrl = '',
    this.materials = const [],
  });

  final String id;
  final String name;
  final String code;
  final double credit;
  final String teacherId;
  final String classroomCode;
  final String resultUrl;
  final List<CourseMaterial> materials;

  factory CourseModel.fromMap(String id, Map<String, dynamic> map) {
    final rawCredit = map['credit'];
    final credit = rawCredit is num ? rawCredit.toDouble() : 0.0;

    final rawMaterials = map['materials'];
    final materials = <CourseMaterial>[];
    if (rawMaterials is List) {
      for (final item in rawMaterials) {
        if (item is Map<String, dynamic>) {
          materials.add(CourseMaterial.fromMap(item));
        } else if (item is Map) {
          materials.add(
            CourseMaterial.fromMap(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return CourseModel(
      id: id,
      name: (map['name'] as String? ?? '').trim(),
      code: (map['code'] as String? ?? '').trim(),
      credit: credit,
      teacherId: (map['teacherId'] as String? ?? '').trim(),
      classroomCode: (map['classroomCode'] as String? ?? '').trim(),
      resultUrl: (map['resultUrl'] as String? ?? '').trim(),
      materials: materials,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'code': code.trim(),
      'credit': credit,
      'teacherId': teacherId.trim(),
      'classroomCode': classroomCode.trim(),
      'resultUrl': resultUrl.trim(),
      'materials': materials.map((m) => m.toMap()).toList(),
    };
  }

  String get formattedCredit {
    return credit == credit.truncateToDouble()
        ? credit.toInt().toString()
        : credit.toStringAsFixed(1);
  }
}
