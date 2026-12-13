# University Class Management System — Build Progress

## Firestore Data Model (13 Collections)
`users`, `batches`, `semesters`, `courses`, `enrollments`, `routines`, `exams`, `attendance`, `results`, `materials`, `notices`, `notifications`, `activities`.

## Admin Module Sections (A–J)
- **A**: Dashboard (`dashboard_page.dart`)
- **B**: Students (`students_page.dart`)
- **C**: Batches (`batches_page.dart`)
- **D**: Teachers (`teachers_page.dart`)
- **E**: Courses & Semesters (`courses_page.dart`, `course_dialogs.dart`)
- **F**: Class Routine — Weekly Grid & List views (`routine_page.dart`)
- **G**: Exams (`exams_page.dart`)
- **H**: Study Materials (`materials_page.dart`)
- **I**: Notices & Results (`notices_page.dart`, `results_page.dart`)
- **J**: Admin Profile (`profile_page.dart`) + Notifications bell/screen

## Completed Phases (1–15)
- [x] **Phase 1 — Setup, Core & Shared Widgets**: `pubspec.yaml` (9 runtime packages; removed `csv`, `file_picker`, `table_calendar`), `main.dart`, `app.dart`, `core/constants.dart` (`devPreviewMode = true`), `core/theme.dart`, `core/utils.dart` (`SustEmailParser`), `core/grading.dart`, `core/overlap.dart` (batch = student group), `core/widgets/*`.
- [x] **Phase 2 — SUST Auth, Role Toggle, Email Verification & Platform Routing**: `auth_service.dart` (`@student.sust.edu` 10-digit parsing + `*iict@sust.edu` teacher sign-up, `sendEmailVerification`, profile creation only after verification), `verify_email_screen.dart`, `login_screen.dart` & `signup_screen.dart` (mobile Student/Teacher `SegmentedButton` toggle controlling hints, fields, and client-side validation while keeping role derived from email suffix; toggle preserved across Login/Signup/Forgot Password; plain Admin login on `kIsWeb` with no toggle, suffix check, or signup link), `forgot_password_screen.dart`, `change_password_screen.dart`, `wrong_platform_screen.dart`, `auth_gate.dart`.
- [x] **Phase 3 — Models & Core Services**: 15 plain Dart models (`lib/models/`) and 16 Firestore services (`lib/services/`), including `batch_model.dart`, `batch_service.dart`, and `EnrollmentService.enrollWholeBatch`.
- [x] **Phase 4 — Student Home & Dashboard**: `student_home.dart`, `home_tab.dart` (upcoming classes, exams, assignments directly from routines/exams/assignments; semester resolved from `batches/{batch}`).
- [x] **Phase 5 — Student Courses & Materials**: `courses_tab.dart`, `course_detail_screen.dart`.
- [x] **Phase 6 — Student Assignments, Results, Notices & Profile**: `assignments_screen.dart`, `results_screen.dart`, `notices_tab.dart` (supports `batch` & batch-derived `semester` audiences), `profile_tab.dart`.
- [x] **Phase 7 — Teacher Home & Courses**: `teacher_home.dart`, `home_tab.dart`, `my_courses_tab.dart` (with `batch` field), `course_manage_screen.dart`.
- [x] **Phase 8 — Teacher Attendance & PDF Reports**: `attendance_tab.dart`, `attendance_sheet_screen.dart`, `attendance_pdf.dart` (all sorted by `studentId`; no calendar work).
- [x] **Phase 9 — Teacher Assignments, Materials, Results & Notices**: `assignments_screen.dart`, `materials_screen.dart`, `results_entry_screen.dart`, `notices_screen.dart`, `profile_tab.dart`.
- [x] **Phase 10 — Admin Shell & Batches**: `admin_shell.dart` (`NavigationRail`, sections A–J), `batches_page.dart`.
- [x] **Phase 11 — Admin Students & Teachers**: `students_page.dart` (batch filter, search, edit dept/phone, deactivate/activate, enroll, academic history), `teachers_page.dart` (search, edit dept/phone, deactivate/activate, assign courses).
- [x] **Phase 12 — Admin Semesters & Courses**: `courses_page.dart` (`Batch` column), `course_dialogs.dart` (`batch` field + "Enroll whole batch" + single enroll/remove).
- [x] **Phase 13 — Admin Routine & Conflict Detection**: `routine_page.dart` (Weekly Grid days×time slots + List view, teacher/room/batch conflicts on save & publish).
- [x] **Phase 14 — Admin Exams, Materials, Notices, Results & Profile**: `exams_page.dart`, `materials_page.dart`, `notices_page.dart`, `results_page.dart`, `profile_page.dart`, plus `firestore.rules` (15 collections) and unit tests (`grading_test.dart`, `overlap_test.dart`, `email_parser_test.dart`).
- [x] **Phase 15 — Admin Dashboard**: `dashboard_page.dart` (6 stat cards via `.count()`, `fl_chart` Bar & Pie charts, recent activities).

## Manual Steps
- Redeploy Firestore rules (`firebase deploy --only firestore:rules`) after all fixes are complete.
- Before release: empty `devTeacherEmails` and remove the allowlist line from `firestore.rules`, then redeploy rules.
- Before release: set `devPreviewMode = false` in `lib/core/constants.dart` before deploying Admin Web to Firebase Hosting.

## Fixes Log
- **Fix 1 (A1 — Remove active semester concept)**:
  - *Decisions*: Removed `isActive` from `SemesterModel`, removed `setActiveSemester` and the "Set Active" button, and replaced the "Active Semesters" stat with "Total Semesters". All semesters are usable simultaneously in every dropdown.
  - *Files changed*: `lib/models/semester_model.dart`, `lib/services/semester_service.dart`, `lib/services/stats_service.dart`, `lib/features/admin/dashboard_page.dart`, `lib/features/admin/courses_page.dart`, `lib/features/admin/course_dialogs.dart`, `lib/features/teacher/my_courses_tab.dart`, `PROGRESS.md`.
- **Fix 2 (A2 — Admin result entry & shared marks table)**:
  - *Decisions*: Extracted shared `ResultEntryTable` widget (Assignment, CT, Midterm, Final, live total/grade/GP, status, Save) reused by both Teacher and Admin. Added "Enter / Edit Results" mode with course selector on Admin Results page (direct status `draft`/`approved`/`published`) while keeping the Review & Publish flow. Made admin `read, write` explicit on `/results/{resultId}` in `firestore.rules`.
  - *Files changed*: `lib/core/widgets/result_entry_table.dart`, `lib/core/widgets/widgets.dart`, `lib/services/result_service.dart`, `lib/features/teacher/results_entry_screen.dart`, `lib/features/admin/results_page.dart`, `firestore.rules`, `PROGRESS.md`.
- **Fix 3 (T1 — Teacher My Courses enrolled students)**:
  - *Decisions*: Root cause was `Provider<UserModel>` living below `MaterialApp` in `AuthGate`, causing `ProviderNotFoundException` on every pushed route (`CourseManageScreen`, etc.). Moved `Provider<UserModel>` above `MaterialApp` in `lib/app.dart`, added loading/error/retry handling and `studentId` sorting (Reg. No., Name, Batch) in `CourseManageScreen`.
  - *Files changed*: `lib/app.dart`, `lib/features/teacher/course_manage_screen.dart`, `PROGRESS.md`.
- **Fix 4 (T2 — Teacher dashboard classes)**:
  - *Decisions*: Added `RoutineService.watchTeacherPublishedRoutines(teacherUid)` (`published == true && teacherId == teacherUid`), handled stream errors with `ErrorState` + Retry, and expanded Upcoming Classes to enumerate all occurrences across the next 7 days (Mon=1..Sun=7 + one-off dates).
  - *Files changed*: `lib/services/routine_service.dart`, `lib/features/teacher/home_tab.dart`, `PROGRESS.md`.
- **Fix 5 (T3 — Spreadsheet attendance grid & PDF)**:
  - *Decisions*: Redesigned `TeacherAttendanceTab` as a spreadsheet grid with pinned left `Reg. No.` & `Name` columns (`ListView.builder` with synced vertical scroll controllers for 100+ students), horizontally scrollable date columns + active date column, tap-to-cycle `P -> A -> L` color-coded cells, "Mark all present", Month filter, `%` column (Leave excluded), Save to `attendance/{courseId_yyyy-MM-dd}`, and Download PDF (landscape) + Print buttons via `AttendancePdf`.
  - *Files changed*: `lib/features/teacher/attendance_tab.dart`, `lib/features/teacher/attendance_sheet_screen.dart`, `lib/features/teacher/attendance_pdf.dart`, `PROGRESS.md`.
- **Fix 6 (T4 — Teacher course hub, extra class & exam)**:
  - *Decisions*: Turned `CourseManageScreen` into a Course Hub with 6 action cards (Add Study Material, Add Assignment with explicit "View submissions", Add Class, Add Exam, Attendance, Results). Teachers can create published one-off extra classes and exams for their own courses with `OverlapChecker` conflict warnings and student notifications. Updated `firestore.rules` so teachers can create/update/delete routines and exams where the course's `teacherId == uid` and `createdBy == uid`.
  - *Files changed*: `lib/features/teacher/course_manage_screen.dart`, `lib/features/teacher/course_schedule_dialogs.dart`, `lib/features/teacher/assignments_screen.dart`, `lib/services/routine_service.dart`, `firestore.rules`, `PROGRESS.md`.
- **Fix 7 (S1 — Student dashboard shortcut cards)**:
  - *Decisions*: Removed the quick-action `Assignments` and `Results & GPA` shortcut cards from `StudentHomeTab`; assignments remain reachable from Active Assignments and course detail, and results remain reachable from course detail and Profile.
  - *Files changed*: `lib/features/student/home_tab.dart`, `PROGRESS.md`.
- **Fix 8 (S2 — Student course result & Profile CGPA link)**:
  - *Decisions*: Added `StudentCourseResultScreen` showing a single course's published marks, total, grade, and GP (or "Result not published yet") using `watchStudentPublishedResults(uid)` (matching `firestore.rules`: `studentId == uid && status == 'published'`). Exposed `StudentResultsScreen` (overall GPA/CGPA) from `StudentProfileTab` and surfaced exact stream errors.
  - *Files changed*: `lib/features/student/results_screen.dart`, `lib/features/student/course_detail_screen.dart`, `lib/features/student/profile_tab.dart`, `PROGRESS.md`.
- **Remove assignments**:
  - *Decisions*: Removed `assignments` and `submissions` collections, models, services, Firestore rules, student/teacher assignment & submission screens, dashboard Active Assignments sections, Course Hub assignment card, and `EventTypes.assignment`. Kept the `assignment` marks field (weight 10) in `ResultModel`/`Grading`/`ResultEntryTable` and labeled its column `Assign marks (10)`.
  - *Files changed*: Deleted `lib/models/assignment_model.dart`, `lib/models/submission_model.dart`, `lib/services/assignment_service.dart`, `lib/features/student/assignments_screen.dart`, `lib/features/teacher/assignments_screen.dart`; updated `lib/core/constants.dart`, `lib/core/theme.dart`, `lib/core/widgets/result_entry_table.dart`, `lib/features/student/home_tab.dart`, `lib/features/student/course_detail_screen.dart`, `lib/features/teacher/home_tab.dart`, `lib/features/teacher/course_manage_screen.dart`, `firestore.rules`, `PROGRESS.md`.
- **Fix 0 (App name — My Academia)**:
  - *Decisions*: Renamed all user-visible app titles, labels, and headings to `My Academia` while keeping Android `applicationId` and Firebase project untouched.
  - *Files changed*: `lib/app.dart`, `lib/main.dart`, `android/app/src/main/AndroidManifest.xml`, `web/index.html`, `web/manifest.json`, `lib/features/auth/login_screen.dart`, `lib/features/auth/auth_gate.dart`, `lib/features/auth/wrong_platform_screen.dart`, `lib/features/admin/admin_shell.dart`, `PROGRESS.md`.
- **Fix 1 (Teacher dashboard classes)**:
  - *Decisions*: Root cause was `watchTeacherPublishedRoutines(teacherUid)` running a composite `.where('published', isEqualTo: true).where('teacherId', isEqualTo: teacherUid)` query without a composite index in `firestore.indexes.json` and missing routines whose `teacherId` was stale relative to `courses/{id}.teacherId`. Switched `TeacherHomeTab._buildClasses` to `watchPublishedRoutines()` (single-field `published == true`, matching `firestore.rules`) and filtered in-memory by `coursesById.containsKey(r.courseId) || r.teacherId == teacherUid`.
  - *Files changed*: `lib/features/teacher/home_tab.dart`, `PROGRESS.md`.
- **Fix 2 (Teacher results entry sticky bar & status)**:
  - *Decisions*: Replaced per-row Save/Submit buttons in `ResultEntryTable` with a sticky bottom bar outside the scrolling table (`Save draft` + `Submit for approval` with confirmation and progress indicator), added course-level status badge (Draft grey, Submitted blue, Approved green, Rejected red with admin note, Published indigo), added `"Unsaved changes"` indicator and `PopScope` leave guard in `TeacherResultsEntryScreen`, and added `ResultService.saveTeacherResultsBatch` / `saveAdminResultsBatch`.
  - *Files changed*: `lib/core/theme.dart`, `lib/services/result_service.dart`, `lib/core/widgets/result_entry_table.dart`, `lib/features/teacher/results_entry_screen.dart`, `PROGRESS.md`.
- **Fix 3 (Admin results entry & error handling)**:
  - *Decisions*: Verified `AdminResultsPage` reuses `ResultEntryTable` (with the sticky bottom bar, status selector for `draft`/`approved`/`published`, and `Save`) alongside the existing Review & Publish flow, and `firestore.rules` allows `isAdmin()` full read/write on `/results/{resultId}` while restricting students to own `published` results. Added explicit `ErrorState` surfacing for course/student streams in `AdminResultsPage`.
  - *Files changed*: `lib/features/admin/results_page.dart`, `PROGRESS.md`.
- **Fix 4 (Remove active semester concept — verification)**:
  - *Decisions*: Verified across `lib/`, `test/`, and `firestore.rules` that `isActive`, `activeSemester`, `Set active`, and `Active Semesters` are completely removed (replaced with `Total Semesters`, all semesters listed in every dropdown).
  - *Files changed*: `PROGRESS.md`.
- **Fix: teacher add class error**:
  - *Decisions*: Root cause was `showTeacherAddClassDialog` / `showTeacherAddExamDialog` disposing `TextEditingController`s immediately after `Navigator.pop()` while the dialog route was still animating out and `finally` called `setState`, plus separate unbatched writes for routine/exam and notification. Refactored both dialogs into `StatefulWidget`s (`_TeacherAddClassDialog`, `_TeacherAddExamDialog`) that dispose controllers in `State.dispose()`, switched conflict checks to one-shot `fetchPublishedRoutines()` / `fetchPublishedExams()`, combined routine/exam + notification into a single `WriteBatch`, and kept `ActivityService.log` best-effort in its own `try/catch`.
  - *Files changed*: `lib/features/teacher/course_schedule_dialogs.dart`, `lib/services/routine_service.dart`, `lib/services/exam_service.dart`, `PROGRESS.md`.
- **UI 1 (Design tokens & dark theme)**:
  - *Decisions*: Standardized `AppSpacing` (4/8/12/16/24/32) and `AppRadii` (12 card/input, 20 chip, 28 bottomSheet); added semantic colors (`success`, `warning`, `danger`, `info`), light scaffold `#F6F7FB` with white surfaces, `AppTheme.tabularFigures`, complete component themes (`AppBar`, `Card`, `InputDecoration`, `FilledButton`, `OutlinedButton`, `NavigationBar`, `Chip`, `BottomSheet`, `Dialog`, `DataTable`, `SnackBar`), and `AppTheme.dark()` following `ThemeMode.system`.
  - *Files changed*: `lib/core/constants.dart`, `lib/core/theme.dart`, `lib/app.dart`, `lib/main.dart`, `PROGRESS.md`.
- **UI 2 (Shared widgets)**:
  - *Decisions*: Added `StickyBottomBar` and `InfoRow` to `lib/core/widgets/`, added optional `onSeeAll` / `seeAllLabel` to `SectionHeader`, added optional `title` / `hint` / `actionLabel` / `onAction` to `EmptyState`, exported all in `widgets.dart`, and replaced duplicated `_infoRow` in `admin/profile_page.dart`.
  - *Files changed*: `lib/core/widgets/sticky_bottom_bar.dart`, `lib/core/widgets/info_row.dart`, `lib/core/widgets/section_header.dart`, `lib/core/widgets/empty_state.dart`, `lib/core/widgets/widgets.dart`, `lib/features/admin/profile_page.dart`, `PROGRESS.md`.
- **UI 3 (Loading, empty and error states)**:
  - *Decisions*: Added `LoadingView.list()` shimmer-style animated placeholder (zero packages), updated `ErrorState` to log raw exceptions with `debugPrint` via `error:` instead of exposing them to users, updated all `ErrorState` calls that interpolated `.error`, and added icons to floating success/error SnackBars in `AppUtils`.
  - *Files changed*: `lib/core/widgets/loading_view.dart`, `lib/core/widgets/error_state.dart`, `lib/core/utils.dart`, `lib/core/widgets/result_entry_table.dart`, `lib/features/student/results_screen.dart`, `lib/features/admin/results_page.dart`, `lib/features/teacher/home_tab.dart`, `lib/features/teacher/attendance_tab.dart`, `lib/features/teacher/course_manage_screen.dart`, `lib/features/teacher/attendance_sheet_screen.dart`, `PROGRESS.md`.
- **UI 4 (Mobile navigation & layout)**:
  - *Decisions*: Wrapped Student & Teacher `NavigationBar` bodies in `IndexedStack` inside `SafeArea` to preserve tab state; added time-of-day greeting + date header, `RefreshIndicator`, `EventTile` time chips, `EmptyState` inside cards, and 16px/24px vertical rhythm to `StudentHomeTab` and `TeacherHomeTab`.
  - *Files changed*: `lib/core/widgets/event_tile.dart`, `lib/features/student/student_home.dart`, `lib/features/teacher/teacher_home.dart`, `lib/features/student/home_tab.dart`, `lib/features/teacher/home_tab.dart`, `PROGRESS.md`.
- **UI 5 (Forms & input)**:
  - *Decisions*: Added `AutofillGroup`, `autofillHints`, `textInputAction`, `helperText`, tooltips on visibility toggles, and Enter-to-submit across `ForgotPasswordScreen` and `ChangePasswordScreen`, and added Material `showTimePicker` buttons to `Add Class` / `Add Exam` dialogs.
  - *Files changed*: `lib/features/auth/forgot_password_screen.dart`, `lib/features/auth/change_password_screen.dart`, `lib/features/teacher/course_schedule_dialogs.dart`, `PROGRESS.md`.
- **UI 6 (Auth screens)**:
  - *Decisions*: Added `AutofillGroup`, `autofillHints`, and smooth `AnimatedSwitcher` header transitions to `LoginScreen`; added password strength helper text and visibility tooltip to `SignupScreen`; added a 30-second resend cooldown timer to `VerifyEmailScreen`.
  - *Files changed*: `lib/features/auth/login_screen.dart`, `lib/features/auth/signup_screen.dart`, `lib/features/auth/verify_email_screen.dart`, `PROGRESS.md`.
- **UI 7 (Results, attendance and tables)**:
  - *Decisions*: Applied `AppTheme.tabularFigures` and center/right alignment to `ResultEntryTable`, muted read-only rows, added colored `_GradeChip`, and moved actions into `StickyBottomBar`. Added `StatCard` CGPA/Courses summary row to `StudentResultsScreen`. Added P/A/L legend, `StickyBottomBar` for Save/PDF/Print, and color-scaled tabular `%` (`>=75` green, `60–74` amber, `<60` red) to `TeacherAttendanceTab`.
  - *Files changed*: `lib/core/widgets/result_entry_table.dart`, `lib/features/student/results_screen.dart`, `lib/features/teacher/attendance_tab.dart`, `PROGRESS.md`.
- **UI 8 (Admin web layout)**:
  - *Decisions*: Added `"My Academia"` header & signed-in admin footer to `AdminShell` `NavigationRail` and switched to a responsive `Drawer` below `800px` width. Made `AdminDashboardPage` `StatCard` grid responsive (`4/2/1` columns) and added relative timestamps via `AppUtils.formatRelativeTime`. Standardized admin table pages (`Students`, `Teachers`, `Courses`, `Exams`, `Materials`, `Notices`) with descriptive headers, `PopupMenuButton` row actions, `"Show more"` pagination, and destructive `ConfirmDialog` confirmations.
  - *Files changed*: `lib/core/utils.dart`, `lib/features/admin/admin_shell.dart`, `lib/features/admin/dashboard_page.dart`, `lib/features/admin/students_page.dart`, `lib/features/admin/teachers_page.dart`, `lib/features/admin/courses_page.dart`, `lib/features/admin/exams_page.dart`, `lib/features/admin/materials_page.dart`, `lib/features/admin/notices_page.dart`, `PROGRESS.md`.
- **UI 9 (Accessibility and polish)**:
  - *Decisions*: Set `web/manifest.json` `theme_color` and `background_color` to `#3F51B5`; added `AppUtils.formatDayMonth` (`EEE, d MMM`) and `AppUtils.formatTimeRange` (`h:mm a`); added `Semantics` unread count label on `NotificationBell` and tabular figures + 2-line label ellipsis on `StatCard` for text scaling up to 1.3x.
  - *Files changed*: `web/manifest.json`, `lib/core/utils.dart`, `lib/core/widgets/notifications_screen.dart`, `lib/core/widgets/stat_card.dart`, `PROGRESS.md`.
- **UI 10 (Final audit)**:
  - *Decisions*: Audited `lib/features/` for hard-coded semantic/neutral colors (`Colors.grey`, `Colors.red`, `Colors.green`), replaced remaining `Colors.grey` in `_AttendanceBox` with `AppColors.neutralGrey`, and documented `## UI Conventions` below.
  - *Files changed*: `lib/features/teacher/attendance_tab.dart`, `PROGRESS.md`.
- **Teacher upcoming classes & shared occurrence builder**:
  - *Decisions*: Extracted pure `buildRoutineOccurrences` and `formatOccurrenceDayHeader` into `lib/core/routine_schedule.dart` (7-day window, weekly `dayOfWeek` + one-off `date`, excludes today's classes whose end time has passed, sorted by date then start time). Updated `TeacherHomeTab` to group Upcoming Classes by day (`"Tomorrow"`, `"Wed, 14 Dec"`) with formatted time ranges, and switched `StudentHomeTab` Today's Classes to the same pure function. Added unit tests in `test/routine_schedule_test.dart`.
  - *Files changed*: `lib/core/routine_schedule.dart`, `lib/features/teacher/home_tab.dart`, `lib/features/student/home_tab.dart`, `test/routine_schedule_test.dart`, `PROGRESS.md`.
- **Admin Web cache headers & StreamBuilder stability**:
  - *Decisions*: Added `Cache-Control: no-cache` headers in `firebase.json` for `/index.html`, `/flutter_service_worker.js`, `/main.dart.js`, `/flutter_bootstrap.js`, and `/version.json`. Cached Firestore streams in `initState()` across `AdminStudentsPage`, `AdminTeachersPage`, `AdminCoursesPage`, `AdminExamsPage`, `AdminMaterialsPage`, and `AdminNoticesPage` so `StreamBuilder`s are not recreated on search/filter `setState` rebuilds.
  - *Files changed*: `firebase.json`, `lib/features/admin/students_page.dart`, `lib/features/admin/teachers_page.dart`, `lib/features/admin/courses_page.dart`, `lib/features/admin/exams_page.dart`, `lib/features/admin/materials_page.dart`, `lib/features/admin/notices_page.dart`, `.gitignore`, `PROGRESS.md`.
- **Admin creation from Admin Portal**:
  - *Decisions*: Added `AuthService.createAdminAccount` using a temporary secondary `FirebaseApp` (`FirebaseAuth.instanceFor`) so creating a new admin account and sending its verification email never signs out the current admin, with automatic rollback (`newUser.delete()`) if the Firestore profile write fails. Added an **Admin Accounts** section (list, Activate/Deactivate for other admins, and **Create Admin** dialog) inside `AdminProfilePage` without changing `AdminShell` navigation indices. Updated `firestore.rules` so `isAdmin()` can create `users/{uid}` documents with `role == 'admin'` and `active == true`.
  - *Files changed*: `firestore.rules`, `lib/services/auth_service.dart`, `lib/features/admin/profile_page.dart`, `PROGRESS.md`.

## Manual steps (for me)
```bash
flutter clean
flutter pub get
flutter build web --release
firebase deploy --only hosting
# firebase deploy --only firestore:rules   (only if rules changed)
```
If the old version still shows, hard refresh (`Ctrl+Shift+R`), or `F12 > Application > Service Workers > Unregister`, or open in an incognito window.

## UI Conventions
- **Tokens (`lib/core/constants.dart`, `lib/core/theme.dart`)**: Seed color `#3F51B5`, light scaffold `#F6F7FB` with white surfaces, dark theme via `AppTheme.dark()` (`ThemeMode.system`). Spacing scale `AppSpacing` (`4/8/12/16/24/32`), radii `AppRadii` (`12` card/input, `20` chip, `28` bottomSheet), semantic colors `AppColors` (`success`, `warning`, `danger`, `info`, `neutralGrey`), and `AppTheme.tabularFigures` for numbers/grades/percentages.
- **Shared Widgets (`lib/core/widgets/`)**: `AppCard`, `StatCard`, `SectionHeader` (with optional `onSeeAll`), `EventTile` (with `timeChip`), `StatusBadge`, `CategoryChip`, `InfoRow`, `StickyBottomBar`, `SearchField`, `ConfirmDialog`, `LoadingView` / `LoadingView.list()`, `EmptyState` (with `title`, `hint`, `actionLabel`), and `ErrorState` (logs raw `error:` via `debugPrint`, never shown to users).
- **Layouts & Interaction**: Mobile Student/Teacher tabs use `IndexedStack` + `SafeArea` + `RefreshIndicator`. Forms use `AutofillGroup`, `textInputAction`, and Material `showTimePicker`. Admin Web uses `NavigationRail` (`>=800px`) / `Drawer` (`<800px`), `maxWidth: 1200`, responsive `4/2/1` dashboard stat grid, `PopupMenuButton` row actions, `"Show more"` table pagination, and destructive `ConfirmDialog`s.
