/// Development flag: allows previewing Student/Teacher mobile UI in Chrome.
/// When true, mobile views are centered in a phone-sized column on wide screens.
const bool devPreviewMode = true;

class AppInfo {
  AppInfo._();

  static const String appName = 'Academia Management Automation';
  static const String shortName = 'Academia';
}

class AppCollections {
  AppCollections._();

  static const String users = 'users';
  static const String courses = 'courses';
  static const String enrollments = 'enrollments';
  static const String events = 'events';
  static const String notices = 'notices';
  static const String attendance = 'attendance';
  static const String config = 'config';
  static const String configAppDoc = 'app';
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

  static const List<String> all = [classSession, exam, assignment];

  static String label(String type) {
    switch (type) {
      case exam:
        return 'Exam';
      case assignment:
        return 'Assignment';
      case classSession:
      default:
        return 'Class';
    }
  }
}

class MaterialTypes {
  MaterialTypes._();

  static const String book = 'book';
  static const String slide = 'slide';
  static const String question = 'question';

  static const List<String> all = [book, slide, question];

  static String label(String type) {
    switch (type) {
      case book:
        return 'Books';
      case slide:
        return 'Lecture Slides';
      case question:
        return "Previous Year's Questions";
      default:
        return 'Resources';
    }
  }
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
  static const double adminContentMaxWidth = 1100;
  static const double minTapTarget = 48;
}
