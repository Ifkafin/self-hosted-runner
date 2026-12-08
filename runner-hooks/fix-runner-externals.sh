#!/usr/bin/env bash
# actions/runner#2094: the runner's self-updater copies
# externals/node*/bin/{npm,npx,corepack} without preserving symlinks. The
# regular files it writes contain require('../lib/cli.js'), which resolves
# relative to bin/ and fails.
#
# This runs as ACTIONS_RUNNER_HOOK_JOB_STARTED before every job. It is a
# no-op when the symlinks are already intact, and it never fails a job just
# because a path is not writable.
set -uo pipefail

runner_root="${RUNNER_ROOT:-/actions-runner}"

repair_runtime() {
  local runtime="$1"
  local bin="$runtime/bin"

  [[ -d "$bin" ]] || return 0

  if [[ ! -w "$bin" ]]; then
    echo "fix-runner-externals: $bin is not writable; skipping" >&2
    return 0
  fi

  if [[ -d "$runtime/lib/node_modules/npm" ]]; then
    ln -sfn ../lib/node_modules/npm/bin/npm-cli.js "$bin/npm" || true
    ln -sfn ../lib/node_modules/npm/bin/npx-cli.js "$bin/npx" || true
  fi

  if [[ -d "$runtime/lib/node_modules/corepack" ]]; then
    ln -sfn ../lib/node_modules/corepack/dist/corepack.js "$bin/corepack" || true
  fi
}

for runtime in "$runner_root"/externals/node*/; do
  repair_runtime "${runtime%/}"
done
