#!/usr/bin/env bash
set -euo pipefail
jar=backend/build/libs/adfontes.jar
unzip -Z1 "$jar" > /dev/null
unzip -p "$jar" BOOT-INF/classes/static/index.html | grep -q '<title>Ad Fontes</title>'
for asset in frontend/dist/assets/*; do
  unzip -p "$jar" "BOOT-INF/classes/static/assets/${asset##*/}" | cmp - "$asset"
done
export POSTGRES_PASSWORD=$(openssl rand -hex 24)
export ADFONTES_DB_PASSWORD=$(openssl rand -hex 24)
export ADFONTES_MIGRATION_PASSWORD=$(openssl rand -hex 24)
export ADFONTES_IMAGE_DIGEST=sha256:$(openssl rand -hex 32)
export ADFONTES_PORT=0 ADFONTES_DB_PORT=0
export ADFONTES_BACKBONE_PROJECT="adfontes-test-$$"
docker compose -f infra/compose.infra.yaml config -q
docker compose -f infra/compose.prod.yaml config -q
docker compose -f infra/compose.yaml config -q
tmp=$(mktemp -d "$PWD/backend/build/storage-test.XXXXXXXX")
mkdir "$tmp/probe"
javac -d "$tmp/probe" infra/StorageCheck.java
cat > "$tmp/app.yaml" <<EOF
services:
  app:
    image: $1
    volumes:
      - $tmp/probe:/probe:ro
EOF
echo "services: {gateway: {image: ${2:-adfontes-gateway:verify}}}" > "$tmp/backbone.yaml"
compose() { docker compose -p "$ADFONTES_BACKBONE_PROJECT-app" -f infra/compose.prod.yaml -f "$tmp/app.yaml" "$@"; }
backbone() { docker compose -p "$ADFONTES_BACKBONE_PROJECT" -f infra/compose.infra.yaml -f "$tmp/backbone.yaml" "$@"; }
cleanup() {
  compose down -v
  backbone down -v
  rm -f "$tmp/app.yaml" "$tmp/backbone.yaml" "$tmp/index" "$tmp/asset"
  rm -rf "$tmp/chrome" "$tmp/dom"
  rm -f "$tmp/probe/StorageCheck.class"
  rmdir "$tmp/probe" "$tmp"
}
trap cleanup EXIT
backbone pull db
if [[ $# == 1 ]]; then backbone build gateway; fi
backbone up -d --wait --wait-timeout 120 --no-build --pull never db gateway
source infra/start-app.sh
infra_state() {
  docker inspect -f '{{.Id}} {{.State.StartedAt}}' "$(backbone ps -q db)" "$(backbone ps -q gateway)"
}
before=$(infra_state)
test "$(docker network inspect -f '{{.Internal}}' "${ADFONTES_BACKBONE_PROJECT}_database")" = true
start_app || { compose logs app >&2; backbone logs gateway >&2; exit 1; }
first=$(compose ps -q app)
marker=$(openssl rand -hex 16)
compose exec -T app java -cp /probe StorageCheck write "$marker"
compose down --remove-orphans
test "$before" = "$(infra_state)"
start_app || { compose logs app >&2; backbone logs gateway >&2; exit 1; }
test "$first" != "$(compose ps -q app)"
compose exec -T app java -cp /probe StorageCheck verify "$marker"
test "$before" = "$(infra_state)"
id=$(compose ps -q app)
test "$(docker inspect -f '{{.Config.User}} {{.HostConfig.ReadonlyRootfs}}' "$id")" = '10001:10001 true'
base=http://$(backbone port gateway 9080)
curl -fsS "$base/" -o "$tmp/index"
grep -q '<title>Ad Fontes</title>' "$tmp/index"
google-chrome --headless --disable-gpu --user-data-dir="$tmp/chrome" --dump-dom "$base/" > "$tmp/dom"
grep -q "<h1>Ad Fontes</h1>" "$tmp/dom"
grep -oE '/assets/[^"]+\.js"' "$tmp/index" >/dev/null
while read -r asset; do
  curl -fsS "$base$asset" -o "$tmp/asset"
  test -s "$tmp/asset"
  if [[ $asset == *.js ]]; then grep -q 'Ad Fontes' "$tmp/asset"; fi
done < <(grep -oE '/assets/[^"]+' "$tmp/index")
for probe in readiness liveness; do
  curl -fsS "$base/actuator/health/$probe" | grep -q '"status":"UP"'
done
for path in api/unknown login actuator/health actuator/prometheus actuator/metrics; do
  test "$(curl -sS -o /dev/null -w '%{http_code}' "$base/$path")" = 403
done
backbone exec -T db psql -U postgres -d adfontes -Atc "select distinct usename from pg_stat_activity join pg_roles on usename=rolname where datname='adfontes' and not rolsuper" | grep -qx adfontes_app
