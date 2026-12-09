# OJTConnect

A student internship and On-the-Job Training (OJT) matching app built with Flutter and Firebase.

## Run

```bash
flutter pub get
flutter run
```

Offline demo (no Firebase, in-memory normalized data, demo logins shown on the login screen):

```bash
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
4. In `lib/core/constants.dart` replace `cloudinaryCloudName` and `cloudinaryUploadPreset` with your values.

## Normalized data layout (3NF)

- `users/{uid}`: `email`, `role` (`student` or `employer`), `createdAt`
- `students/{uid}`: `firstName`, `middleName`, `lastName`, `suffix`, `contactNumber`, `university`, `program`, `yearLevel` (int `1`–`5`), `skills`, `preferredCity`, `defaultResumeId`
- `companies/{uid}`: `companyName`, `description`, `industry`, `city`, `address`, `contactNumber`, `verified`
- `subscriptions/{companyId}`: `plan` (`free` or `premium`), `updatedAt`
- `resumes/{resumeId}`: `studentId`, `fileName`, `sizeBytes`, `url`, `uploadedAt`
- `internships/{id}`: `companyId`, `title`, `description`, `qualifications`, `preferredPrograms`, `skills`, `city`, `address`, `industry`, `slots`, `hours`, `arrangement`, `deadline`, `postedAt`, `active`
- `applications/{internshipId_studentId}`: `internshipId`, `companyId`, `studentId`, `resumeId`, `status`, `appliedAt`, `updatedAt`
- `applications/{id}/status_history/{eventId}`: `status`, `changedAt`, `changedBy`
- `notifications/{id}`: `userId`, `type`, `referenceId`, `title`, `body`, `read`, `createdAt`
- `conversations/{companyId_studentId}`: `companyId`, `studentId`, `internshipId`, `lastMessage`, `lastMessageSenderId`, `lastMessageAt`, `studentUnreadCount`, `companyUnreadCount`, `createdAt`
- `conversations/{id}/messages/{messageId}`: `senderId`, `text`, `sentAt`

## Code structure

`lib/data/app_repository.dart` is the interface every screen uses.
`lib/data/firebase_repository.dart` is the real backend and `lib/data/mock_repository.dart` is the offline demo.

## Known limits

- "New internship" alerts to every student are not sent; they need a Cloud Function.
- Premium upgrade is simulated; real payments must be verified on a server.
- Anyone who knows the unsigned upload preset name could upload files to your Cloudinary account. Fine for a class project; use signed uploads for production.
- Free-plan listing limit is enforced in the app, not by the security rules.
