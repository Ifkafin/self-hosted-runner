#!/usr/bin/env bash
# Reclaim disk space used by self-hosted runner builds.
# Intended to run from cron as root; see install-docker-prune-cron.sh.
set -euo pipefail

PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export PATH

retention="${DOCKER_PRUNE_UNTIL:-24h}"
lock_file="${DOCKER_PRUNE_LOCK:-/run/lock/docker-prune.lock}"

mkdir -p "$(dirname "$lock_file")"
exec 9>"$lock_file"
if ! flock -n 9; then
  echo "docker-prune: another run is already in progress" >&2
  exit 0
fi

log() {
  printf '%s docker-prune: %s\n' "$(date -Is)" "$*"
}

run() {
  if [[ "${DOCKER_PRUNE_DRY_RUN:-0}" == "1" ]]; then
    printf 'docker-prune: dry-run:'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

log "starting (retention=${retention})"

# Removes stopped containers, unused networks, unused images, and unused
# build cache older than the retention window.
run docker system prune -af --filter "until=${retention}"

# Be explicit about build cache: it is usually the largest consumer on a
# runner host.
run docker builder prune -af --filter "until=${retention}"

if [[ "${DOCKER_PRUNE_VOLUMES:-0}" == "1" ]]; then
  log "pruning unused volumes"
  run docker volume prune -f --filter "until=${retention}"
fi

log "finished"
