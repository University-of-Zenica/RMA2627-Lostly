# Lostly API

The backend is a Shelf REST API. Its code is organized by responsibility under
`lib/`:

- `routes/` registers HTTP endpoints and connects them to controllers.
- `controllers/` handles requests, validates input, and builds HTTP responses.
- `services/` contains application workflows such as authentication.
- `repositories/` owns database queries.
- `models/` defines data returned by repositories and services.
- `middleware/` contains shared HTTP middleware.
- `config/` contains database and environment configuration.

Run the API from `backend/` with `dart run bin/server.dart`. Apply database
migrations and seed data with `dart run bin/setup_database.dart`.

Lost and found report photos use a private Supabase Storage bucket. Set
`SUPABASE_URL`, `SUPABASE_MEDIA_BUCKET`, and `SUPABASE_SECRET_KEY` in the backend
environment. The bucket must accept PNG uploads. PostgreSQL stores each object
path and the API signs photo URLs when it returns authorized reports.

Run `dart run bin/migrate_item_photos.dart` from `backend/` to copy existing
inline item photos to the configured bucket. The command can be rerun after an
interruption. Existing inline photos remain readable until they are migrated.

With Storage configured, the normal database setup also attaches representative
photos to seeded demo reports. Run `dart run bin/seed_demo_photos.dart` from
`backend/` to apply just the photos. Reports with an existing photo are skipped.

Set `JWT_SECRET` in the backend environment (at least 32 bytes) before starting
the API. Authentication returns a 24-hour HS256 bearer token. Profile and
user-owned report endpoints require that token.

Authenticated account endpoints:

- `PATCH /api/users/me` updates the name, optional phone number, and city.
- `PATCH /api/users/me/password` changes the password after verifying the
  current password.
- `GET` and `PATCH /api/users/me/settings` read and save notification,
  location, theme, and language preferences.

The matching schema changes are applied by the ordered SQL migrations in
`database/migrations/`.

In PowerShell, generate a random key for the current terminal before running
the server:

```powershell
$bytes = New-Object byte[] 32
$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
$rng.GetBytes($bytes)
$env:JWT_SECRET = [Convert]::ToBase64String($bytes)
$rng.Dispose()
dart run bin/server.dart
```

For reuse across terminals, put the generated value in the ignored `backend/.env`
file as `JWT_SECRET=<value>`.
