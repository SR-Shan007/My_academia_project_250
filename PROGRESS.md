# Project Progress

## Current status
All phases (1–10) implemented — release-ready codebase, complete `firestore.rules`, Firebase Hosting config, and `devPreviewMode = false`. Ready for final local `flutter pub get`, `flutter analyze`, rules deploy, and web/Android builds.

## Phase checklist
- [x] **Phase 1: Setup** — Project config, Material 3 theme, constants, utils, 8 shared widgets, Android + Web Firebase setup.
- [x] **Phase 2: Auth and routing** — `UserModel`, `UserService`, `AuthService`, Login, Signup (always `student`), `AuthGate`, `WrongPlatformScreen`, role shells.
- [x] **Phase 3: Security rules v1** — Helper functions + `users` and `config` rules.
- [x] **Phase 4: Courses and enrollment** — `CourseModel`, `EnrollmentModel`, `CourseService`, Admin Courses + Enrollments dialogs, Student Courses + Course Detail, Teacher My Courses + Course Manage.
- [x] **Phase 5: Events and dashboards** — `EventModel`, `EventService` (30-item `whereIn` chunking), Teacher Home + Add/Edit/Delete event dialog, Student Home (14-day grouped Today / This week / Later).
- [x] **Phase 6: Notices** — `NoticeModel`, `NoticeService`, Admin Notices page, Student Notices tab (expandable general + enrolled course notices).
- [x] **Phase 7: Attendance v1** — `AttendanceModel`, `AttendanceService`, Teacher Attendance tab (course/date picker, checklist, Mark all present, save/edit, saved dates history).
- [x] **Phase 8: Admin completion** — Admin Users page (searchable table, role dropdown with confirm dialog, cannot demote self), Admin Profile + `config/app.resultPortalUrl` editor, Student/Teacher Profiles, polished `AdminShell` sidebar.
- [x] **Phase 9: Attendance export** — `pdf` + `printing` added, `AttendanceSheetScreen` (students × dates grid + `%`), `AttendancePdf` landscape PDF export/print.
- [x] **Phase 10: Release prep** — `devPreviewMode = false`, full `firestore.rules` for all collections, Firebase Hosting config in `firebase.json`, final `PROGRESS.md` cleanup.

## Decisions
| Date | Decision | Reason |
| --- | --- | --- |
| 2026-12-11 | Only admins create courses and assign a teacher; teachers edit materials, add events, and take attendance only for courses assigned to them. | Keeps course catalog authoritative and enforces clean role boundaries. |
| 2026-12-11 | `devPreviewMode` in `lib/core/constants.dart` (set to `false` in Phase 10). | Enables Chrome mobile preview (`maxWidth: 480`) during development; disabled for production release so students/teachers use the mobile app and admins use web. |
| 2026-12-11 | Project targets Android and Web only (`--platforms=android,web`); removed `ios/`. | User requested Android and Web only. |
| 2026-12-11 | Deterministic IDs for `enrollments` (`{courseId}_{studentId}`) and `attendance` (`{courseId}_{yyyy-MM-dd}`). | Prevents duplicate enrollments or duplicate daily attendance records without extra queries. |
| 2026-12-11 | Sort/filter events and course attendance in memory after single-field `where` / `whereIn` queries. | Eliminates the need for manual Firestore composite indexes while keeping queries fast for class-sized datasets. |
| 2026-12-11 | Expose signed-in `UserModel` via `Provider<UserModel>.value` in `AuthGate`. | Keeps Provider usage minimal (auth/session only) and updates UI live if a user's role changes. |

## Files created/changed
### Core & App Bootstrap
- `pubspec.yaml`, `analysis_options.yaml`, `.gitignore`, `firebase.json`, `firestore.rules`, `PROGRESS.md`
- `lib/main.dart`, `lib/app.dart`, `lib/firebase_options.dart`, `test/widget_test.dart`
- `lib/core/constants.dart`, `lib/core/theme.dart`, `lib/core/utils.dart`
- `lib/core/widgets/` (`app_card.dart`, `event_tile.dart`, `section_header.dart`, `empty_state.dart`, `error_state.dart`, `loading_view.dart`, `primary_button.dart`, `confirm_dialog.dart`, `widgets.dart`)

### Models & Services
- `lib/models/`: `user_model.dart`, `course_model.dart`, `enrollment_model.dart`, `event_model.dart`, `notice_model.dart`, `attendance_model.dart`
- `lib/services/`: `auth_service.dart`, `user_service.dart`, `course_service.dart`, `event_service.dart`, `notice_service.dart`, `attendance_service.dart`, `config_service.dart`

### Features
- `lib/features/auth/`: `auth_gate.dart`, `login_screen.dart`, `signup_screen.dart`, `wrong_platform_screen.dart`
- `lib/features/student/`: `student_home.dart`, `home_tab.dart`, `courses_tab.dart`, `course_detail_screen.dart`, `notices_tab.dart`, `profile_tab.dart`
- `lib/features/teacher/`: `teacher_home.dart`, `home_tab.dart`, `event_form_dialog.dart`, `my_courses_tab.dart`, `course_manage_screen.dart`, `attendance_tab.dart`, `attendance_sheet_screen.dart`, `attendance_pdf.dart`, `profile_tab.dart`
- `lib/features/admin/`: `admin_shell.dart`, `users_page.dart`, `courses_page.dart`, `course_dialogs.dart`, `notices_page.dart`, `profile_page.dart`

## Firestore structure
- `users/{uid}`: `name`, `email`, `role` (`"student"|"teacher"|"admin"`), `studentId` (optional), `department` (optional), `createdAt`
- `courses/{courseId}`: `name`, `code`, `credit` (number), `teacherId` (uid), `classroomCode` (string), `resultUrl` (string), `materials`: `[{ title, type: "book"|"slide"|"question", url }]`
- `enrollments/{courseId_studentId}`: `studentId`, `courseId`
- `events/{eventId}`: `courseId`, `type` (`"class"|"exam"|"assignment"`), `title`, `dateTime` (Timestamp), `note` (optional), `createdBy`
- `notices/{noticeId}`: `title`, `body`, `createdAt` (Timestamp), `courseId` (optional; empty = everyone), `createdBy`
- `attendance/{courseId_yyyy-MM-dd}`: `courseId`, `date` (`yyyy-MM-dd`), `records`: `{ studentId: true|false }`, `takenBy`
- `config/app`: `resultPortalUrl` (string)

**Composite indexes required:** None — all multi-field filtering/sorting is done in memory after single-field queries (`where`/`whereIn`).

## Known issues / TODO
- Run `flutter pub get`, `flutter analyze`, and `flutter test` locally (Flutter CLI is outside the sandbox).
- For Android release builds, configure a release keystore in `android/app/build.gradle.kts` and change `applicationId` from `com.example.university_cms` before Play Store distribution.

## How to run
1. Install dependencies (including `pdf` and `printing`):
   ```bash
   flutter pub get
   ```
2. Verify code quality and tests:
   ```bash
   flutter analyze && flutter test
   ```
3. Deploy final Firestore security rules:
   ```bash
   firebase deploy --only firestore:rules
   ```
4. Run Admin Web locally in Chrome:
   ```bash
   flutter run -d chrome
   ```
   *(If you want to preview Student/Teacher in Chrome before release, temporarily set `devPreviewMode = true` in `lib/core/constants.dart`, then set it back to `false` before building.)*
5. Run Student/Teacher mobile app on Android:
   ```bash
   flutter run -d android
   ```
6. Build & deploy Admin Web to Firebase Hosting:
   ```bash
   flutter build web --release
   firebase deploy --only hosting
   ```
7. Build Android release APK / App Bundle:
   ```bash
   flutter build apk --release
   # or for Play Store:
   flutter build appbundle --release
   ```

## Next step
Run the local verification, deploy `firestore.rules`, test end-to-end across Admin (Web) and Teacher/Student (Android or Chrome with `devPreviewMode = true`), and deploy Hosting when ready.
