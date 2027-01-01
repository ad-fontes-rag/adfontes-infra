#!/usr/bin/env bash
set +x
set -euo pipefail

state=/home/runner/state
if [[ ${1:-} == configure ]]; then
  if [[ -s $state/.runner ]]; then
    echo 'Using the existing registration.'
    exit 0
  fi
  IFS= read -rs -p 'Fresh registration token for ad-fontes-rag: ' token
  printf '\n' >&2
  if [[ -z $token || $token == *[[:space:]]* ]]; then
    echo 'Expected a single nonempty registration token.' >&2
    exit 1
  fi
  ACTIONS_RUNNER_INPUT_TOKEN="$token" ./config.sh --unattended --disableupdate \
    --url https://github.com/ad-fontes-rag --runnergroup adfontes-runners \
    --name "adfontes-$HOSTNAME" --labels adfontes-docker
  unset token
  # Write the registration marker last so a partial copy cannot look complete.
  install -m 600 .credentials .credentials_rsaparams "$state/"
  install -m 600 .runner "$state/"
  exit 0
fi

for file in .runner .credentials .credentials_rsaparams; do
  if [[ ! -s $state/$file ]]; then
    echo 'Incomplete registration. Run ./run-runner.sh on the host.' >&2
    exit 1
  fi
  install -m 600 "$state/$file" "$file"
done
./env.sh
exec ./run.sh
