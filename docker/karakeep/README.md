# Karakeep

Self-hosted bookmarking app with AI-powered tagging, summarization, and full-text search.

## Stack

| Service       | Image                                    | Purpose                          |
|---------------|------------------------------------------|----------------------------------|
| **web**       | `ghcr.io/karakeep-app/karakeep`          | Main application (port 8002)     |
| **chrome**    | `ghcr.io/karakeep-app/karakeep-chrome`   | Headless browser for crawling    |
| **meilisearch** | `getmeili/meilisearch:v1.41.0`        | Full-text search engine          |

Chrome and Meilisearch are isolated on an `internal` bridge network — only the `web` service can reach them. The `web` container is also on the `homelab` network for reverse-proxy access.

## Prerequisites

- Docker with Compose v2
- An OpenAI-compatible API endpoint (for AI tagging/summarization/embeddings)
- The `homelab` Docker network must already exist:
  ```bash
  docker network create homelab   # skip if it already exists
  ```

## Setup

1. Copy the sample environment file and fill in your values:

   ```bash
   cp env.sample .env
   ```

2. Edit `.env` with your settings:

   | Variable               | Description                                      | Example                          |
   |------------------------|--------------------------------------------------|----------------------------------|
   | `KARAKEEP_VERSION`     | Image tag (`release` or a pinned version)        | `release`                        |
   | `NEXTAUTH_URL`         | Exact external URL for the app                   | `https://karakeep.example.com`   |
   | `NEXTAUTH_SECRET`      | Random string for session signing                | `openssl rand -hex 32`           |
   | `MEILI_MASTER_KEY`     | Random string for Meilisearch auth               | `openssl rand -hex 32`           |
   | `OPENAI_BASE_URL`      | Base URL of your OpenAI-compatible endpoint      | `https://api.openai.com/v1`      |
   | `OPENAI_API_KEY`       | API key for the endpoint                         | `sk-...`                         |
   | `INFERENCE_TEXT_MODEL` | Model for tagging & summarization                | `gemma3:4b`                      |
   | `INFERENCE_IMAGE_MODEL`| Model for image analysis                         | `llava`                          |
   | `EMBEDDING_TEXT_MODEL` | Model for vector embeddings                      | `nomic-embed-text:latest`        |

## Usage

### Start

```bash
./launch.sh
```

This sources `.env`, then runs `docker compose up -d --force-recreate`.

### Stop

```bash
./launch.sh -d
# or
./launch.sh --down
```

### View logs

```bash
docker compose logs -f          # all services
docker compose logs -f web      # web only
```

### Update

Pull the latest images and recreate containers:

```bash
docker compose pull
./launch.sh                     # --force-recreate handles the restart
```

> **Note:** Meilisearch is pinned to `v1.41.0`. Before bumping the version, check the [Meilisearch upgrade guide](https://www.meilisearch.com/docs/reference/api/release-tools) — minor versions may require data migrations.

## Data & Backups

| Path             | Contents                                | Backup?  |
|------------------|-----------------------------------------|----------|
| `./data/`        | SQLite DB, saved assets, attachments    | **Yes**  |
| Meilisearch volume | Search index (rebuildable from `./data/`) | Optional |

To back up Karakeep data:

```bash
tar czf karakeep-backup-$(date +%F).tar.gz ./data/
```

## Healthchecks

Both `chrome` and `meilisearch` have healthchecks configured. The `web` service waits for Meilisearch to be healthy before starting (`depends_on` with `condition: service_healthy`).

Check status with:

```bash
docker compose ps
```

## Troubleshooting

- **Login redirects broken** — Make sure `NEXTAUTH_URL` matches the exact URL you're browsing to (including protocol and port).
- **Chrome won't start** — Check `docker compose logs chrome`. The healthcheck hits `http://localhost:9222/json/version`; if Chrome crashes on startup, verify you have enough shared memory (`--disable-dev-shm-usage` is already set).
- **Search not working** — Verify Meilisearch is healthy: `docker compose exec meilisearch curl -s http://localhost:7700/health`. Also confirm `MEILI_MASTER_KEY` matches between `web` and `meilisearch` in `.env`.