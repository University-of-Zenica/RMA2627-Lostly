# Lostly

## Database and backend

Create `backend/.env` from `backend/.env.example` and set the PostgreSQL
connection values for a database the application user can access. In
PowerShell:

```powershell
Copy-Item .env.example .env
dart pub get
dart run bin/setup_database.dart
dart run bin/server.dart
```

Run these commands from `backend/`. The configured PostgreSQL role needs
permission to create the schema and tables on the first setup.

The setup command applies each SQL migration once and loads the idempotent
sample reports and categories from `database/seeds/`. The sample account is
disabled; create a normal account through the app.

## Flutter app

From `frontend/`, run:

```powershell
flutter pub get
flutter run -d chrome
```

The app defaults to the deployed backend at
`https://lostlybackend.vercel.app/api`. To use a local backend instead, pass
`--dart-define=LOSTLY_API_URL=http://localhost:8080/api`. For an Android
emulator with a local backend, use
`--dart-define=LOSTLY_API_URL=http://10.0.2.2:8080/api`.

For Vercel setup and administrator access, see [the backend README](backend/README.md).

## Push notifications

Lostly uses Firebase Cloud Messaging (FCM) for push notifications. Create a
Firebase project and enable Cloud Messaging. Use the same project for the
backend and each app platform.

### Backend

Generate a Firebase service account key and set `FCM_SERVICE_ACCOUNT_JSON` in
`backend/.env` (or the Vercel environment) to the complete JSON value on one
line. In `.env`, surround the JSON with single quotes and preserve the escaped
newlines in the private key. In Vercel, paste the JSON itself. The account needs
permission to send Firebase Cloud Messaging messages.
Keep this key private. Apply pending database migrations with
`dart run bin/setup_database.dart --migrations-only` from `backend/`, then
restart or deploy the API.

The standalone API checks for time-based notifications every minute. On Vercel,
set `CRON_SECRET` to a random secret to enable the scheduled daily check at
07:00 UTC. Successful write requests also trigger push delivery.

### Android

Register the Android application `com.example.rma` in Firebase. Download its
`google-services.json` into `frontend/android/app/`, then rebuild the app.
Allow notifications when prompted on the device.

### Chrome

Register a web app in the same Firebase project. Copy its public configuration
values into `frontend/web/firebase-messaging-sw.js` and generate a Web Push
certificate in Firebase's Cloud Messaging settings. Run or build the app with
the corresponding Dart defines, for example from `frontend/`:

```powershell
flutter run -d chrome --dart-define=FIREBASE_API_KEY=your_api_key --dart-define=FIREBASE_APP_ID=your_app_id --dart-define=FIREBASE_MESSAGING_SENDER_ID=your_sender_id --dart-define=FIREBASE_PROJECT_ID=your_project_id --dart-define=FIREBASE_VAPID_KEY=your_public_vapid_key
```

Web push requires HTTPS or localhost and a browser with push support.

See Firebase's [Android setup](https://firebase.google.com/docs/android/setup)
and [Flutter messaging setup](https://firebase.google.com/docs/cloud-messaging/flutter/get-started)
for details on generating the app configuration.

### What a notification opens

Tapping a notification, in the app's inbox or as a push notification, opens
what it is about:

- **New match:** the owner of a lost item sees the match and can tap *This is
  mine*. They describe a detail only the owner would know, and the finder
  receives a pickup request. A finder sees their report's possible matches.
- **New pickup request:** the finder sees the requests for their item and can
  accept or decline them. Accepting one declines the others and opens a chat
  to arrange the pickup.
- **Request accepted or declined:** the owner sees the match and the answer.
  A declined request cannot be sent again for that match, but the owner can
  still send the finder a message.
- **Message:** the conversation.

After updating, apply the new database migrations with
`dart run bin/setup_database.dart --migrations-only` from `backend/`.
