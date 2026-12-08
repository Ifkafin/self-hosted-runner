#!/usr/bin/env bash
# Install the Docker prune script and a cron.d entry.
# Run as root on the Docker host that runs the self-hosted runners.
set -euo pipefail

if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
  echo "run this as root: sudo $0" >&2
  exit 1
fi

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source_script="${script_dir}/docker-prune.sh"
target_script="/usr/local/sbin/docker-prune.sh"
cron_file="/etc/cron.d/docker-prune"
schedule="${DOCKER_PRUNE_SCHEDULE:-17 */6 * * *}"
retention="${DOCKER_PRUNE_UNTIL:-24h}"
volumes="${DOCKER_PRUNE_VOLUMES:-0}"

for cmd in docker flock logger install; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "missing required command: $cmd" >&2
    exit 1
  fi
done

if [[ ! -f "$source_script" ]]; then
  echo "missing $source_script" >&2
  exit 1
fi

read -r -a schedule_fields <<< "$schedule"
if [[ ${#schedule_fields[@]} -ne 5 ]]; then
  echo "DOCKER_PRUNE_SCHEDULE must be a five-field cron expression" >&2
  exit 1
fi

install -d -m 0755 /usr/local/sbin /etc/cron.d
install -m 0755 "$source_script" "$target_script"

cat > "$cron_file" <<EOF
# Managed by self-hosted-runner/scripts/install-docker-prune-cron.sh.
SHELL=/bin/bash
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
DOCKER_PRUNE_UNTIL=${retention}
DOCKER_PRUNE_VOLUMES=${volumes}
${schedule} root ${target_script} 2>&1 | logger -t docker-prune
EOF

chown root:root "$target_script" "$cron_file"
chmod 0644 "$cron_file"

if command -v systemctl >/dev/null 2>&1; then
  systemctl enable --now cron >/dev/null 2>&1 || true
fi

echo "Installed ${target_script}"
echo "Installed ${cron_file}:"
sed 's/^/  /' "$cron_file"
echo
echo "Retention: ${retention}; volumes: ${volumes}"
echo "Check logs with: journalctl -t docker-prune --since '1 day ago'"

if [[ "${1:-}" == "--run-now" ]]; then
  echo "Running once now..."
  "$target_script"
fi
