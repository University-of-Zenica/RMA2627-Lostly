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

Communities and events:

- `GET /api/communities/my` and `GET /api/communities/discover` list joined
  communities and public communities available to join.
- `POST /api/communities` accepts `name`, `category`, `visibility`, and an
  optional `event` object. Event fields are `title`, `locationText`,
  `latitude`, `longitude`, `radiusMeters`, `startsAt`, and `endsAt`.
- `GET /api/communities/:id` returns community details, members, open reports,
  matches, and the active event. `POST /api/communities/:id/events` adds an
  event; `GET /api/communities/events/:eventId` returns its zone counts.
- `GET /api/communities/invites/preview/:code` previews a valid invite without
  authentication. `POST /api/communities/join` accepts either `invite_code`
  or a public `community_id`.
- `POST /api/communities/:id/invites/regenerate` revokes existing invites and
  creates a new seven-day invite. Community creation and invite regeneration
  return the invite code and slug.

All community endpoints except invite preview require authentication. Private
community reports and details are visible only to current members.
`GET /api/reports/publication-options` lists the signed-in user's communities.
For publication, send `communityId: null` for the public feed, a community ID
to post as a member, or an additional `communityEventId` to post to an event
in that community. Requests that omit `communityId` retain automatic association
with an active event zone. Community event associations are stored separately
from legacy group events.

The matching schema changes are applied by the ordered SQL migrations in
`database/migrations/`.

Publishing an open report compares it with open reports of the opposite type
and the same category from other active users. Public reports and reports in
public groups are eligible regardless of community. Private group reports and
private report details are excluded from automatic matching.

The score weighs occurrence time (25%), distance between reported areas (30%),
public title and description (30%), and comparable photos (15%). Missing
signals redistribute their weight. Candidates must be within 30 days and have
supporting text or photo evidence. Photo comparison uses a low-resolution
color fingerprint, so similar angles and framing work best. The API keeps up
to 20 qualifying suggestions per publication and stores scores from 0 to 1.

Run `dart run bin/backfill_report_matches.dart` from `backend/` after migrating
to preview how many suggestions would be added for existing open lost reports.
Add `--apply` to save suggestions. Existing match scores, requests, and
conversations are preserved. Use `--apply --fingerprint-photos` to fingerprint
eligible PNG and JPEG photos from inline data or Supabase item paths first.
The backfill skips unreadable, oversized, and nearly uniform images.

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
