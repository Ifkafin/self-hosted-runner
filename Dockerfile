# syntax=docker/dockerfile:1

# Pin the runner release. The job-start hook below repairs the runner's
# externals after an in-container self-update, so auto-updates can stay on.
# Bump this together with the image tag in docker-compose.yml.
ARG RUNNER_VERSION=2.338.2
FROM myoung34/github-runner:${RUNNER_VERSION}-ubuntu-resolute

# shellcheck: the base image does not ship it, and installing it at job time
#   adds a network download to every run. Ubuntu resolute has the 0.11.0
#   version the CI shell-lint job pins.
# npm: a system fallback for actions such as pnpm/action-setup that run
#   before actions/setup-node. The runner's bundled npm is repaired by the
#   hook below, but this keeps npm available on newer base images too.
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      shellcheck \
      npm \
 && rm -rf /var/lib/apt/lists/*

# actions/runner#2094: self-updates dereference the npm, npx and corepack
# symlinks in externals/node*/bin into regular files, which breaks any action
# that uses the runner's bundled Node (for example pnpm/action-setup).
# Recreate the symlinks before every job so a self-update cannot leave the
# runner broken.
COPY runner-hooks/fix-runner-externals.sh /opt/runner-hooks/fix-runner-externals.sh
RUN chmod 0755 /opt/runner-hooks/fix-runner-externals.sh

ENV ACTIONS_RUNNER_HOOK_JOB_STARTED=/opt/runner-hooks/fix-runner-externals.sh
