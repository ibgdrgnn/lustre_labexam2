# Lustre Tasks

A single-page Flutter To-Do List for the lab exam. Add, display, edit, and delete tasks stored in Firebase Firestore. The UI includes empty/loading/error states, validation, delete confirmation, and pending-write feedback.

## Firebase setup

The existing Android Firebase configuration targets `lustre-labexam2`.

1. In Firebase Console, create the default Cloud Firestore database if needed.
2. Under Authentication > Sign-in method, enable Anonymous.
3. Publish the contents of `firestore.rules` in Firestore > Rules, or run:

```powershell
firebase deploy --only firestore:rules --project lustre-labexam2
```

These rules restrict tasks to their signed-in owner. Do not replace them with public read/write access.

## Run on Android

```powershell
flutter pub get
flutter devices
flutter run -d <android-device-id>
```

Only Android is currently configured for Firebase. Other platforms display a setup message instead of crashing. An existing signed-in session is reused; otherwise the app signs in anonymously. Clearing app data or uninstalling can lose access to that anonymous account's tasks. This app does not include cross-device login or account recovery.

## Data and code

Tasks are stored at `users/{uid}/tasks/{taskId}` with `title`, `createdAt`, and `updatedAt`. Titles contain 1–120 characters. The live list is ordered newest first. Saves show success only after Firestore acknowledges them; offline writes remain pending until connectivity returns.

- `lib/main.dart`: theme, Firebase initialization, anonymous authentication, startup retry.
- `lib/task_page.dart`: single-page task form and live list.
- `lib/task_repository.dart`: Firestore CRUD and task model.
- `firestore.rules`: ownership and document validation.
- `test/widget_test.dart`: CRUD interactions, validation, failure/retry, duplicate submission, and narrow layout.

## Check

```powershell
flutter analyze
flutter test
flutter build apk --debug
```

Widget tests use an in-memory repository. They do not prove the live Firebase configuration works. On Android, add a task, restart the app to confirm persistence, edit it, cancel deletion, then confirm deletion. Verify the document changes in Firebase Console. A permission-denied error usually means the supplied rules have not been published; an operation-not-allowed error means Anonymous Authentication is disabled.
