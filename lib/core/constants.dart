/// Development flag: allows previewing Student/Teacher mobile UI in Chrome.
/// MUST be set to false before production release / Hosting deploy.
const bool devPreviewMode = true;

// DEV ONLY - remove before release
const List<String> devTeacherEmails = ['upoma2201@gmail.com'];

class AppCollections {
  AppCollections._();

  static const String users = 'users';
  static const String batches = 'batches';
  static const String semesters = 'semesters';
  static const String courses = 'courses';
  static const String enrollments = 'enrollments';
  static const String routines = 'routines';
  static const String exams = 'exams';
  static const String assignments = 'assignments';
  static const String submissions = 'submissions';
  static const String attendance = 'attendance';
  static const String results = 'results';
  static const String materials = 'materials';
  static const String notices = 'notices';
  static const String notifications = 'notifications';
  static const String activities = 'activities';
}

class AppRoles {
  AppRoles._();

  static const String student = 'student';
  static const String teacher = 'teacher';
  static const String admin = 'admin';

  static const List<String> all = [student, teacher, admin];
}

class EventTypes {
  EventTypes._();

  static const String classSession = 'class';
  static const String exam = 'exam';
  static const String assignment = 'assignment';
  static const String notice = 'notice';

  static String label(String type) {
    switch (type) {
      case exam:
        return 'Exam';
      case assignment:
        return 'Assignment';
      case notice:
        return 'Notice';
      case classSession:
      default:
        return 'Class';
    }
  }
}

class ExamTypes {
  ExamTypes._();

  static const String classTest = 'classtest';
  static const String midterm = 'midterm';
  static const String finalExam = 'final';

  static const List<String> all = [classTest, midterm, finalExam];

  static String label(String type) {
    switch (type) {
      case midterm:
        return 'Midterm';
      case finalExam:
        return 'Final Exam';
      case classTest:
      default:
        return 'Class Test';
    }
  }
}

class MaterialTypes {
  MaterialTypes._();

  static const String slide = 'slide';
  static const String note = 'note';
  static const String book = 'book';
  static const String question = 'question';
  static const String classroom = 'classroom';
  static const String other = 'other';

  static const List<String> all = [
    slide,
    note,
    book,
    question,
    classroom,
    other,
  ];

  static String label(String type) {
    switch (type) {
      case slide:
        return 'Slides';
      case note:
        return 'PDF Notes';
      case book:
        return 'Books';
      case question:
        return 'Previous Year Questions';
      case classroom:
        return 'Classroom';
      case other:
      default:
        return 'Other';
    }
  }
}

class NoticeCategories {
  NoticeCategories._();

  static const String general = 'general';
  static const String exam = 'exam';
  static const String registration = 'registration';
  static const String suspension = 'suspension';
  static const String departmental = 'departmental';

  static const List<String> all = [
    general,
    exam,
    registration,
    suspension,
    departmental,
  ];

  static String label(String category) {
    switch (category) {
      case exam:
        return 'Exam';
      case registration:
        return 'Registration';
      case suspension:
        return 'Suspension';
      case departmental:
        return 'Departmental';
      case general:
      default:
        return 'General';
    }
  }
}

class NoticeAudiences {
  NoticeAudiences._();

  static const String allStudents = 'all_students';
  static const String allTeachers = 'all_teachers';
  static const String batch = 'batch';
  static const String semester = 'semester';
  static const String course = 'course';
  static const String department = 'department';

  static const List<String> all = [
    allStudents,
    allTeachers,
    batch,
    semester,
    course,
    department,
  ];

  static String label(String audience) {
    switch (audience) {
      case allTeachers:
        return 'All Teachers';
      case batch:
        return 'Batch';
      case semester:
        return 'Semester';
      case course:
        return 'Course';
      case department:
        return 'Department';
      case allStudents:
      default:
        return 'All Students';
    }
  }
}

class AttendanceStatus {
  AttendanceStatus._();

  static const String present = 'present';
  static const String absent = 'absent';
  static const String leave = 'leave';

  static const List<String> all = [present, absent, leave];
}

class ResultStatus {
  ResultStatus._();

  static const String draft = 'draft';
  static const String submitted = 'submitted';
  static const String approved = 'approved';
  static const String rejected = 'rejected';
  static const String published = 'published';

  static const List<String> all = [
    draft,
    submitted,
    approved,
    rejected,
    published,
  ];
}

class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
}

class AppRadii {
  AppRadii._();

  static const double card = 12;
  static const double input = 12;
  static const double chip = 20;
}

class AppLayout {
  AppLayout._();

  static const double mobilePreviewMaxWidth = 480;
  static const double adminContentMaxWidth = 1200;
  static const double minTapTarget = 48;
  static const int adminTableRowLimit = 50;
}

const List<String> weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

String weekdayLabel(int dayOfWeek) {
  if (dayOfWeek < 1 || dayOfWeek > 7) return 'Unknown';
  return weekdayNames[dayOfWeek - 1];
}
