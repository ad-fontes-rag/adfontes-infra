# Ad Fontes infrastructure

Docker configuration for [Ad Fontes](https://github.com/ad-fontes-rag/adfontes) on a Linux VPS. The application pins this repository under `infra/`. Build the application from its checkout with `docker build -f infra/Dockerfile -t adfontes:verify .`. The app repository documents local development with `infra/compose.yaml`.

## Long-lived services

Install Docker Engine with Compose v2, Bash, flock and tar. Give a dedicated non-root deployment account Docker access and ownership of `/opt/adfontes`. In that directory create a mode 600 `.env` from `.env.example`. Set distinct random hex values for `POSTGRES_PASSWORD`, `ADFONTES_DB_PASSWORD` and `ADFONTES_MIGRATION_PASSWORD`. Database initialization runs once per volume. Keep the project name stable to retain the volume and networks.

The first deployment provisions missing services. To provision or maintain the backbone independently from a checkout or synchronized deployment directory, run

```sh
docker compose -f compose.infra.yaml up -d --build --wait
docker compose -f compose.infra.yaml ps
```

The `adfontes` project owns PostgreSQL 19.0 with pgvector 1.0.0, its named volume and standalone APISIX 3.21.0. APISIX publishes only 127.0.0.1:8080 for a TLS reverse proxy. Its admin API is disabled. The gateway build applies pinned Ubuntu security fixes.

The `adfontes-app` project in `compose.prod.yaml` joins two external networks. Only APISIX and the app share `adfontes_edge`. Only PostgreSQL and the app share the internal `adfontes_database`. Stopping the app leaves the backbone running. Apply backbone changes separately in a maintenance window. Keep database backups and avoid removing volumes.

## Document storage

Only the app mounts the `documents` volume at `/var/lib/adfontes/documents`. The image sets `ADFONTES_DOCUMENT_STORAGE_PATH` to that directory, owned by UID and GID 10001 with mode 0700. The rest of the root filesystem stays read-only with a separate temporary filesystem at /tmp.

Default volume names are `adfontes_documents` for local Compose and `adfontes-app_documents` for production. A normal stop, replacement, rollback or `docker compose down` retains the files. Keep the Compose project name stable and avoid `down -v`. Back up the volume alongside PostgreSQL before maintenance. Files live on the Docker host. Container replacement protection does not cover host loss.

## Deploy an application release

Grant this repository read access to the private GHCR package under its Actions access settings. Log the VPS account into ghcr.io with read:packages only. Protect main, restrict the GitHub production environment to main and configure approvals. Set variables `ADFONTES_SSH_HOST`, `ADFONTES_SSH_USER` and optionally `ADFONTES_DEPLOY_DIR`. Set secrets `ADFONTES_SSH_KEY` and `ADFONTES_KNOWN_HOSTS` using an independently verified host key.

Dispatch Deploy on main with the signed digest from the application release summary. The workflow verifies the app release identity, syncs configuration without replacing .env and sets `ADFONTES_IMAGE_DIGEST`. Later deployments require a healthy backbone and replace only the app. A failed readiness check through APISIX triggers application rollback when a previous digest exists. The single app can briefly be unavailable. Database changes are outside rollback.

## Self-hosted organization runners

Use a dedicated Linux x64 Docker host separate from production. The manual runner checks in both repositories target group `adfontes-runners` with labels `self-hosted`, `linux`, `x64` and `adfontes-docker`. Restrict group access to each repository's `.github/workflows/runner-check.yml@refs/heads/main`. Automated CI, releases and deployments use GitHub-hosted runners.

On the runner host, use an account with Docker access. Install Git, Bash and Docker Compose v2. Start a terminal multiplexer such as tmux to keep the foreground process running after SSH disconnects.

```sh
git clone https://github.com/ad-fontes-rag/adfontes-infra.git
cd adfontes-infra
./run-runner.sh --check
./run-runner.sh
```

At the hidden prompt paste only a fresh registration token from **ad-fontes-rag → Settings → Actions → Runners → New self-hosted runner**. The launcher passes it through standard input. Never put it in a file, command argument or chat. The check mode skips registration.

Dispatch **Manual runner check** from main. Each container handles one job and exits. Run the launcher again in another terminal for parallel workers. Forward logs to protected storage. Update the pinned runner image regularly because automatic updates are disabled. The container has no host Docker socket, production credentials or application networks.
