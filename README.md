# Meald

A web-based food diary for athletes and their coaches. Athletes log meals with
photos and calorie counts. Coaches review their athletes' entries, leave
comments, and rate meals.

## Development

Start Docker with Compose and create a `.env` file in the project root for
local development.

```dotenv
POSTGRES_USER=meald
POSTGRES_PASSWORD=meald
POSTGRES_DB=meald
DATABASE_URL=postgresql+asyncpg://meald:meald@db:5432/meald
SECRET_KEY=replace-me
ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=60
```

Set `SECRET_KEY` to the output of `openssl rand -hex 32`.

Create the `frontend/assets/images` directory listed in `pubspec.yaml`.

```bash
mkdir -p frontend/assets/images
```

Open the project root in VS Code with the Dev Containers extension and run
**Dev Containers: Reopen in Container**. Once the dependencies are installed,
choose **Tasks: Run Task**, then **Запустить всё** (Start everything).

- If VS Code does not forward port `3000` automatically, add it in the
  **Ports** view. The Flutter web client is available at
  [localhost:3000](http://localhost:3000).
- The FastAPI backend creates its PostgreSQL tables on startup. Swagger UI
  is available at [localhost:8000/docs](http://localhost:8000/docs).

## Demo data

Once the API has started, run **БД: Внедрить данные** (Seed database). This adds
the coach `coach_rocket`, the athlete `meal_hero`, and sample meal entries.
Find the demo account passwords in the [Alembic migration][demo-migration].

To link your own accounts, register the coach first. Enter the ID shown in the
coach's profile when you register the athlete.

## Build the web client

Run the following commands from the project root in the dev container terminal.

```bash
cd frontend
flutter build web
```

The build is written to `frontend/build/web`. When deploying it, configure the
web server to proxy `/api` requests from the web client's origin to FastAPI.

[demo-migration]: backend/alembic/versions/20260420110311_seed_demo_data.py
