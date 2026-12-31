# The caller supplies compose() and backbone() for the deployment or isolated verification project.
start_app() {
  compose up -d --no-build --wait --wait-timeout 150 app || return 1
  # The gateway may briefly cache the previous application's address.
  for attempt in {1..15}; do
    if backbone exec -T gateway bash /ready.sh; then return 0; fi
    sleep 3
  done
  return 1
}
