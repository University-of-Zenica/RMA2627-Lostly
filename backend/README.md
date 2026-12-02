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
