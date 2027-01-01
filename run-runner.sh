#!/usr/bin/env bash
set +x
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")"

if (( $# > 1 )) || [[ $# == 1 && $1 != --check ]]; then
  echo 'Usage: ./run-runner.sh [--check]. Never put a token on the command line.' >&2
  exit 2
fi

compose() { docker compose --env-file /dev/null -f compose.runners.yaml "$@"; }
docker compose version
case "$(docker info --format '{{.OSType}}/{{.Architecture}}')" in
  linux/x86_64|linux/amd64) ;;
  *) echo 'A reachable Linux x64 Docker engine is required.' >&2; exit 1 ;;
esac

compose build runner </dev/null
compose run --rm --no-deps -T --entrypoint bash runner -ec '
  test "$(id -u)" != 0
  test ! -S /var/run/docker.sock
  test -w /home/runner/state
  bash -n /start.sh
  bash -n ./env.sh
  ./bin/Runner.Listener --version 2>/dev/null
  externals/node24/bin/node -v
' </dev/null
if [[ ${1:-} == --check ]]; then
  echo 'Docker runner checks passed. No runner was registered.'
  exit 0
fi

compose run --rm --no-deps runner configure
compose up -d --no-build runner
compose ps runner
