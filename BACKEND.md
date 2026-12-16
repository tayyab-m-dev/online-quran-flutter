# Backend integration

The Tilawah app has legacy Firebase/Firestore features and a local Express + MySQL API.
Student account, dashboard, and course features use
`online_quran_backend_recovery` with the existing `quran_db` database. Do not
apply the legacy integer-ID
`online_quran_backend_recovery/database/schema.sql` to `quran_db`.

Guest Quran reading remains available from bundled Quran assets and does not
require Firebase or a MySQL account. New Student Portal features should use the
Express/MySQL API; remaining Firebase-backed features will be migrated in
their corresponding sprints.

For a physical Android phone, start the API on port 5000 and run
`adb reverse tcp:5000 tcp:5000`. Plain HTTP is enabled only in debug builds.

## Student account API

- `POST /api/auth/register`: full name, email, phone, password and student or
  teacher role; new accounts are pending.
- `POST /api/auth/login`: returns active, pending or rejected account status.
- `GET /api/auth/me`: refreshes account status.
- `POST /api/auth/support`: submits a support report.

Protected API requests re-check the account role and approval status in MySQL.
Approvals are performed with the backend's local dry-run-first tool, not an
admin screen.

The approved-student dashboard uses `GET /api/student/dashboard`. Signed-in
reading and listening are recorded with the student session token; requests
derive the student ID on the server and reject non-students or inactive
accounts. Guest Quran reading and its local bookmarks/position remain
available without API activity uploads. Students without a configured reading
goal receive a default target of 10 Ayahs. A local day counts toward a streak
only after the student's active supported daily reading target is reached;
listening alone does not qualify.

## Student course features

- `GET /api/courses` supplies the published catalog from MySQL.
- Course applications are submitted to `POST /api/student/applications` and
  their status/history comes from `GET /api/student/applications`.
- `GET /api/student/courses/mine` returns only approved courses with an
  assigned verified teacher.
- Course details and lesson status changes are server-gated by approval,
  active enrollment, and teacher assignment.

Flutter web continues to use port 8080. For local development, run the API on
port 5000 and launch with:

```powershell
flutter run -d web-server --web-port 8080 --dart-define=API_BASE_URL=http://127.0.0.1:5000
```

## Legacy Firebase integration

The existing Cloud Firestore APIs below still serve legacy teacher, assignment,
attendance, and quiz screens until their corresponding sprint replacements.

## One-time setup
1. `flutter pub add cloud_firestore`
2. Firebase Console > Build > Firestore Database > Create database (production mode).
3. Deploy rules + indexes:  `npm i -g firebase-tools && firebase login && firebase deploy --only firestore`
4. (Optional) seed courses:  `cd tools && npm i firebase-admin && node seed.js <teacherUid>`
   (needs `tools/serviceAccountKey.json` from Project settings > Service accounts)
5. Make a teacher: sign up in the app, copy the UID from Firebase Console > Authentication,
   then `node tools/set_role.js <uid> teacher`

## Collections
| Path | Purpose |
|---|---|
| users/{uid} | name, email, role (student/teacher/admin) |
| users/{uid}/state/main | synced bookmarks, last read, settings |
| courses/{id} + /lessons/{id} | course catalogue |
| enrollments/{courseId_uid} | student progress per course |
| assignments/{id} + /submissions/{uid} | homework + submissions/grades |
| attendance/{courseId_yyyyMMdd} | per-day attendance records |
| quizzes/{id} | title, courseId, teacherId, questions[{text, options, answerIndex}] |
| quizAttempts/{quizId_uid} | best score, total, attempts count per student |

## API (lib/services/backend/backend.dart)
`Backend.instance.users | courses | enrollments | assignments | attendance | quizzes | state`
See the file for each method (watchPublished, enroll, create, submit, grade, save, push/pull ...).

## Security
Rules in `firestore.rules`: users can't promote themselves; students only touch their own data;
only teachers write courses/assignments/attendance. Roles are set via admin script only.

## Screens connected to the backend
| Screen | Behaviour |
|---|---|
| Student courses catalog | Published MySQL courses, seat availability, and application form |
| Student course details | Loads only after application approval and teacher assignment |
| Teacher > Attendance | Loads your courses + enrolled students; **Save Attendance** stores the day's register |
| Login / Sign-up | Creates `users/{uid}` profile (role = student) |

| Teacher > My Courses / Students / Assignments | Live data via `services/backend/teacher_data.dart`; sample data shown if you have none. Assignment Pending/Submitted is saved. |
| Teacher tab | Visible only to teacher/admin accounts (or run with `--dart-define=SHOW_TEACHER=true`) |

| Home > My assignments (student) | Lists assignments of enrolled courses, submit text, see grade + feedback |
| Home > Quizzes (student) | Quizzes of enrolled courses, one question at a time, score + review, best score saved |
| Teacher > Quizzes | Create quizzes (any number of questions), delete, tap a quiz to see student scores |

Known limits: quiz answers are stored in the quiz document, so a technically skilled student could read them,
and scores are computed in the app. Fine for classroom practice; use Cloud Functions if you need exam-grade security.
There is no teacher screen yet to grade submissions (backend `assignments.grade` exists).

## Sample data
None. Every screen reads live Firestore data and shows an empty state when there is nothing yet.
Teacher Dashboard, Teacher Profile (saved to users/{uid}) and the student Profile (real progress) are all live.

## Platforms
Firebase is configured for **Android only** (lib/firebase_options.dart). To run on Chrome/web, run
`dart pub global activate flutterfire_cli` then `flutterfire configure --project=online-quran-system` (tick Web).

## Firebase Console checklist
1. Authentication > Sign-in method > Email/Password = ON
2. Firestore Database created
3. `firebase deploy --only firestore`

## Not compiled here
Run: `flutter pub add cloud_firestore && flutter pub get && flutter analyze && flutter run`
