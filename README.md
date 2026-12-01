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
flutter run -d chrome --dart-define=LOSTLY_API_URL=http://localhost:8080/api
```

For an Android emulator, set `LOSTLY_API_URL` to
`http://10.0.2.2:8080/api`. The API defaults to `http://localhost:8080/api`.