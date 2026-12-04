# OJTConnect

A student internship and On-the-Job Training (OJT) matching app built with Flutter and Firebase.

## Run

```
flutter pub get
flutter run
```

Offline demo (no Firebase, fake data, demo logins shown on the login screen):

```
flutter run --dart-define=USE_MOCK=true
```

## Firebase setup (Firebase console, project `ojtconnectapp`)

1. **Authentication** > Sign-in method > enable **Email/Password**.
2. **Firestore Database** > create database, then **Rules** tab > paste `firebase/firestore.rules` > Publish.

## Resume hosting (Cloudinary, free)

Firebase Storage needs a paid plan, so resumes go to Cloudinary instead.

1. Create a free account at cloudinary.com and copy your **Cloud name** from the dashboard.
2. Settings > Upload > Upload presets > Add: set **Signing mode = Unsigned**, and under allowed formats use `pdf, doc, docx`. Copy the preset name.
3. Settings > Security > turn on **PDF and ZIP files delivery** (off by default, otherwise PDF links will not open).
4. In `lib/core/constants.dart` replace `YOUR_CLOUD_NAME` and `YOUR_UNSIGNED_PRESET`.

## Data layout

- `users/{uid}`: email and role (`student` or `employer`)
- `students/{uid}`, `companies/{uid}`: profiles (company plan lives here)
- `internships/{id}`: listings
- `applications/{internshipId_studentId}`: one per student per listing
- `notifications/{id}`: alerts
- Resumes: Cloudinary, only the link is saved in the profile and application

## Code structure

`lib/data/app_repository.dart` is the interface every screen uses.
`lib/data/firebase_repository.dart` is the real backend and `lib/data/mock_repository.dart` is the offline demo.

## Known limits

- "New internship" alerts to every student are not sent; they need a Cloud Function.
- Premium upgrade is simulated; real payments must be verified on a server.
- Anyone who knows the unsigned upload preset name could upload files to your Cloudinary account. Fine for a class project; use signed uploads for production.
- Free-plan listing limit is enforced in the app, not by the security rules.
