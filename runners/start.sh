#!/usr/bin/env bash
set -euo pipefail

if ! IFS= read -rs token || [[ -z $token ]]; then
  echo 'Supply an organization runner registration token on standard input.' >&2
  exit 1
fi

ACTIONS_RUNNER_INPUT_TOKEN="$token" ./config.sh --unattended --ephemeral --disableupdate \
  --url https://github.com/ad-fontes-rag --runnergroup adfontes-runners \
  --name "adfontes-$HOSTNAME" --labels adfontes-docker
unset token
exec ./run.sh
