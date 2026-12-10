# Code walkthrough

This document explains how the code works and why it is organised this way.
Use it to prepare for questions during the demo.

## 1. Start-up and session (`main.dart`, `providers/auth_provider.dart`, `screens/auth_gate.dart`)

1. `main()` initialises Firebase inside `try/catch`. If initialisation fails,
   `StartupErrorApp` shows a message instead of letting the app crash.
2. `CampusCareApp` registers everything with **Provider**:
   - `IncidentService` and `ImageUploadService` are plain objects, registered with `Provider`
   - `AuthProvider` is a `ChangeNotifier`, registered with `ChangeNotifierProvider`
   - `IncidentProvider` is a `ChangeNotifier`, registered with `ChangeNotifierProxyProvider`.
     Its `update` callback calls `bindUser(auth.user)` every time the session changes
3. `AuthProvider` listens to `FirebaseAuth.authStateChanges()`. Once a user is
   signed in, it also listens to that user's **profile document**. It exposes a
   `SessionStatus`: `initializing`, `signedOut`, `loadingProfile`, `signedIn` or `profileProblem`.
4. `AuthGate` is a `switch` on that status, so each state maps to exactly one screen.

**Why this fixes the session problems in the first version:** the old `AuthGate` used
a `FutureBuilder` that ran once. During registration, it sometimes loaded before the
profile had been written and showed "No profile found". The profile is now a live
stream, so the screen updates as soon as the document exists. The `_registering`
flag also keeps the loading screen visible during that short gap. When the session
ends, `_onSessionChanged` in `main.dart` pops every open screen, so no data from the
previous user stays on screen.

## 2. State management

| What | Where | Why there |
|---|---|---|
| Who is signed in, their role | `AuthProvider` | Needed everywhere, and must react to Firebase |
| List of incidents, counts, filters | `IncidentProvider` | Shared by the dashboard, list and stats. **One** Firestore listener, so the numbers always agree |
| A single incident on the details screen | `StreamBuilder` in `IncidentDetailsScreen` | Only that screen needs it. The stream is created **once** in `initState` |
| Text being typed, the selected photo, loading flags | Local `State` | Temporary UI state that no other screen needs |

Widgets call `context.watch<T>()` to rebuild when the state changes, and
`context.read<T>().method()` to trigger an action without rebuilding.

## 3. Reporting an incident (`screens/student/report_incident_screen.dart`)

1. The `Form` validates every field with `core/validators.dart`. These limits match `firestore.rules`.
2. When a photo is picked, `ImageUploadService.validate` checks its type and size straight away.
   `maxWidth: 1920` and `imageQuality: 75` keep files small.
3. On submit:
   - **Upload the photo.** If this fails, a dialog offers "Submit without photo" or "Go back".
   - **Save the report.** `IncidentService.createIncident` writes it.
     `_waitForServer` waits up to 20 s. If there is no answer, the device is offline:
     Firestore has queued the write and will sync it later. The user sees
     "Saved on your phone", which stops them from submitting the same report twice.
4. `PopScope` asks for confirmation before leaving a form with unsaved changes, and
   blocks the back button while the report is saving.
5. On Android, `retrieveLostData()` recovers a photo if the system closed the app while the camera was open.

## 4. Staff updates (`screens/shared/incident_details_screen.dart`)

- The details screen listens to `incidents/{id}` itself. The first version received a
  copy of the data when the screen opened, so after a status change it kept showing
  the old value. Now the change appears immediately on every device.
- `IncidentService.updateIncident` uses a **`WriteBatch`**. It updates the incident and
  adds an entry to `updates/` in one operation: either both are saved or neither is.
- The timeline reads `incidents/{id}/updates`, ordered by `createdAt`. Students see the
  same timeline, including staff notes.

## 5. Error handling (`core/error_messages.dart`)

`friendlyError(error)` is the only place where errors are turned into text, so every
screen reports problems in the same wording:
- `FirebaseAuthException`: wrong password, account disabled, too many attempts, network…
- `FirebaseException`: permission denied, unavailable, not found…
- `TimeoutException`, `SocketException`, and image-picker `PlatformException` (permission denied)
- `AppException`: messages our own services raise (for example "Photo is larger than 5 MB")

The technical detail is still logged with `debugPrint` for debugging.

## 6. Privacy and security

- **Anonymous reports.** `reporterName` is still stored, so the student can see their
  own report and abuse can be investigated. However, `displayReporter` hides it in the
  UI, and staff search ignores the names of anonymous reporters.
- **Role escalation is impossible from the app.** The rules only allow `role == 'student'`
  when a profile is created, and a user's own update may change `fullName` only.
- **Staff cannot rewrite what a student reported.** `affectedKeys().hasOnly([...workflow fields])`.
- **History is append-only, and nothing can be deleted.**

## 7. Tests

- `test/unit/validators_test.dart`: every validator, including edge cases
- `test/unit/incident_model_test.dart`: parsing, safe defaults for old documents, anonymity, roles
- `test/unit/error_and_upload_test.dart`: error mapping, photo checks, relative time
- `test/widget/auth_screen_test.dart`: login validation, registration mode, mismatched passwords
- `test/widget/incident_widgets_test.dart`: status chip, staff and student cards, anonymity, empty-state action
