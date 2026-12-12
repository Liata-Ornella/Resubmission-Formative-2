# CampusCare – Campus Incident Management
Demo Link: https://www.youtube.com/watch?v=mJuGMIp83zg
A Flutter app for reporting campus incidents. Students report problems
(with an optional photo) and follow their progress. Staff triage, prioritise and
resolve them. Firebase Authentication handles sign-in, Cloud Firestore stores
the data, and Cloudinary stores the photos.
This is proof that it runs on the emulator. I got a new laptop to test on <img width="2558" height="1534" alt="Proof that flatter runs on android emulator" src="https://github.com/user-attachments/assets/aa37603c-1aaa-45ed-8300-ee016501fcfc" />


![Architecture](docs/diagrams/architecture.png)

## Features

**Students**
- Register (strong-password rules, confirm password), log in, reset a forgotten password
- Report an incident with a title, category, **location**, **urgency** and description
- Attach a photo from the camera or gallery. Type and size (≤ 5 MB) are checked
  as soon as the photo is picked, and the photo can be changed or removed
- **Anonymous reporting**: staff see "Anonymous student" instead of the name
- If the photo upload fails, the report can still be submitted without it
- **Works offline**: the report is saved on the phone and sent once the connection returns
- A confirmation screen shows a reference number (e.g. `#7KQ2ZD`)
- **Live progress timeline**: each status change and staff note appears immediately

**Staff**
- Workload dashboard. Each number opens the matching filtered list
- "Needs attention" (high/urgent, open) and "New submissions" sections
- Search by title, location, reference or reporter, and filter by status, category or priority
- Update status and priority and add a note for the student. The incident and the
  history entry are saved together in one atomic batch. Resolving an incident asks for confirmation

**Throughout the app**
- Consistent theme, buttons, empty/error states and success/error messages
- Every error is shown as a plain-language message, never as raw exception text
- Every list that can fail to load offers "Try again"
- Logging out asks for confirmation and closes all open screens

## Architecture

| Layer | Folder | Responsibility |
|---|---|---|
| Presentation | `lib/screens`, `lib/widgets` | UI only. Reads state with `context.watch`, triggers actions with `context.read` |
| State | `lib/providers` | `AuthProvider` (session, profile, role) and `IncidentProvider` (live list, counts, filters), built on **Provider / ChangeNotifier** |
| Services | `lib/services` | `AuthService`, `IncidentService`, `ImageUploadService`. All Firebase and HTTP calls go through these |
| Models & core | `lib/models`, `lib/core` | Typed models (`Incident`, `AppUser`, `StatusUpdate`, enums), validators, error mapping, theme |

```text
lib/
├── main.dart                  # Firebase init, providers, app root
├── core/                      # theme, validators, friendlyError, formatting
├── models/                    # AppUser, Incident (+ enums), StatusUpdate
├── services/                  # auth, incidents (Firestore), image upload (Cloudinary)
├── providers/                 # AuthProvider, IncidentProvider
├── screens/
│   ├── auth_gate.dart         # routes by session status and role
│   ├── auth/                  # login / register / reset password
│   ├── student/               # student home, report form
│   ├── staff/                 # staff home
│   └── shared/                # incident list, live incident details
└── widgets/                   # IncidentCard, StatusChip, StatCard, feedback…
test/
├── unit/                      # validators, models, error mapping, upload checks
└── widget/                    # auth screen, incident card, chips, empty state
firestore.rules                # security rules (deployable)
docs/                          # diagrams and code walkthrough
```

See [`docs/CODE_WALKTHROUGH.md`](docs/CODE_WALKTHROUGH.md) for a file-by-file
explanation, and [`docs/diagrams`](docs/diagrams) for the use-case diagram,
flowchart, ERD and state-management diagram.

## Data model

![ERD](docs/diagrams/erd.png)

## Security

[`firestore.rules`](firestore.rules) enforces the following:
- Every request must come from a signed-in user
- Students can read and create **only their own** reports, and every field is type- and length-checked
- **Nobody can make themselves staff.** New profiles must have the role `student`, and users cannot change their role
- Only staff can read all reports, and they can change **only** the workflow fields
  (status, priority, note). They cannot edit what the student wrote
- The status history is append-only, and nothing can be deleted from the app

Deploy the rules with:

```bash
firebase deploy --only firestore:rules
```

### Creating a staff account
1. Register normally in the app.
2. In the Firebase console → Firestore → `users/{uid}`, change `role` to `staff`.
3. The app switches to the staff dashboard straight away, because the profile is watched live.

### Cloudinary
Uploads use the unsigned preset `campuscare_incidents`. In the Cloudinary console,
restrict this preset to image formats and a maximum file size, so the server
enforces the same limits as the app.

## Getting started

```bash
git clone https://github.com/Liata-Ornella/Resubmission-Formative-2.git
cd campus-incident-management
flutter pub get
flutter run
```

To use your own Firebase project, run `flutterfire configure`, then deploy the rules.

## Testing

```bash
flutter analyze
flutter test
flutter test --coverage
```

## Author

**Liata Sifa Ornella** – [@Liata-Ornella](https://github.com/Liata-Ornella)
