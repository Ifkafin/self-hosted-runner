# Self-Hosted Runner Dockerization

Welcome to the GitHub Self-Hosted Runner Dockerization repository. This project provides a Dockerized solution for setting up a self-hosted GitHub Actions runner.

## Features

- **Docker Compose Setup**: Easily deploy self-hosted runners using Docker Compose.
- **Customizable**: Use the provided Docker image or build your own using the Dockerfile.
- **Scalable**: Deploy multiple runner replicas with resource constraints.
- **Cross-Platform**: Support for Linux, macOS, and Windows environments.

## Repository Contents

- `LICENSE`: The license file for this project.
- `README.md`: The documentation file you are currently reading.
- `docker-compose.yml`: The Docker Compose file to deploy the self-hosted runner on Linux.
- `docker-compose.mac.yml`: The Docker Compose file to deploy the self-hosted runner on macOS.
- `docker-compose.windows.yml`: The Docker Compose file to deploy the self-hosted runner on Windows.
- `Dockerfile`: The Linux runner image, with ShellCheck and the npm-symlink repair hook.
- `runner-hooks/`: Scripts run by the runner, including the self-update repair hook.
- `scripts/`: Host maintenance scripts, including the Docker prune cron installer.
- `Docker Image/`: A directory containing the Dockerfiles and start scripts for building the runner images.

## Getting Started

### Prerequisites

- Docker
- Docker Compose

### Using Docker Compose on Linux

1. Clone the repository:

   ```sh
   git clone https://github.com/youssefbrr/self-hosted-runner.git
   cd self-hosted-runner
   ```

2. Edit the `docker-compose.yml` file to specify your repository, registration token, and runner name.

3. Deploy the self-hosted runner:
   ```sh
   docker-compose up -d
   ```

### Runner image fixes

The Linux compose setup builds the local `Dockerfile` instead of running
`myoung34/github-runner` directly. It adds two things the `fast` runners need:

- **npm repair after runner self-updates.** The runner's self-updater copies
  `externals/node*/bin/{npm,npx,corepack}` without preserving the symlinks,
  which breaks actions that use the bundled Node (see
  [actions/runner#2094](https://github.com/actions/runner/issues/2094)).
  `runner-hooks/fix-runner-externals.sh` runs as
  `ACTIONS_RUNNER_HOOK_JOB_STARTED` before every job and recreates them, so
  runner auto-updates are safe.
- **ShellCheck.** Ubuntu resolute's ShellCheck 0.11.0 is installed in the
  image, so jobs do not have to download it on every run. A system `npm` is
  installed too, as a fallback for actions that run before
  `actions/setup-node`.

Build and start:

```sh
docker compose build --pull
docker compose up -d
```

Compose uses `pull_policy: build`, so `docker compose up -d` builds the
local-only image instead of trying to pull it from Docker Hub.

Check the result:

```sh
docker compose exec runner npm --version
docker compose exec runner shellcheck --version
docker compose exec runner /actions-runner/externals/node24/bin/npm --version
```

To move to a new runner release, bump `RUNNER_VERSION` and the `image:` tag in
`docker-compose.yml`, then rebuild. The job-start hook keeps auto-updates safe,
so `DISABLE_AUTO_UPDATE` can stay unset.

### Disk cleanup

Runner jobs leave Docker build cache and unused images on the host. Install
the prune cron job **on the Docker host**, not inside the runner container:

```sh
sudo ./scripts/install-docker-prune-cron.sh
```

This installs `/usr/local/sbin/docker-prune.sh` and
`/etc/cron.d/docker-prune`. The job runs every six hours and removes stopped
containers, unused networks, unused images, and build cache older than 24
hours. It does not prune volumes.

> This is host-wide. On a host that also runs other workloads, it can remove
> unused images and stopped containers belonging to them. Review the
> retention window before enabling it.

Change the schedule or retention when installing:

```sh
sudo DOCKER_PRUNE_SCHEDULE='17 */4 * * *' \
     DOCKER_PRUNE_UNTIL=12h \
     ./scripts/install-docker-prune-cron.sh
```

To also prune unused volumes — this can delete data — use:

```sh
sudo DOCKER_PRUNE_VOLUMES=1 ./scripts/install-docker-prune-cron.sh
```

Check the log:

```sh
journalctl -t docker-prune --since '1 day ago'
```

Run it once manually:

```sh
sudo /usr/local/sbin/docker-prune.sh
```

Use `DOCKER_PRUNE_DRY_RUN=1` to print the commands without deleting anything:

```sh
sudo DOCKER_PRUNE_DRY_RUN=1 /usr/local/sbin/docker-prune.sh
```

### Using Docker Compose on macOS

1. Clone the repository:

   ```sh
   git clone https://github.com/youssefbrr/self-hosted-runner.git
   cd self-hosted-runner
   ```

2. Edit the `docker-compose.mac.yml` file to specify your repository, registration token, and runner name.

3. Deploy the self-hosted runner:
   ```sh
   docker-compose -f docker-compose.mac.yml up -d
   ```

### Using Docker Compose on Windows

1. Prerequisites:

   - Install Docker Desktop for Windows
   - Enable WSL 2 (Windows Subsystem for Linux)
   - Install Ubuntu 20.04 from the Microsoft Store or enable it through PowerShell

2. Clone the repository:

   ```sh
   git clone https://github.com/youssefbrr/self-hosted-runner.git
   cd self-hosted-runner
   ```

3. Edit the `docker-compose.windows.yml` file to specify your repository, registration token, and runner name.

4. Deploy the self-hosted runner:
   ```sh
   docker-compose -f docker-compose.windows.yml up -d
   ```

### Building Your Own Docker Image on Linux

1. Clone the repository:

   ```sh
   git clone https://github.com/youssefbrr/self-hosted-runner.git
   cd self-hosted-runner
   ```

2. Build the Docker image:

   ```sh
   cd Docker Image
   docker build -t custom-github-runner:latest ./
   ```

3. Edit the `docker-compose.yml` file to use your custom image.

4. Deploy the self-hosted runner:
   ```sh
   docker-compose up -d
   ```

### Building Your Own Docker Image on macOS

1. Clone the repository:

   ```sh
   git clone https://github.com/youssefbrr/self-hosted-runner.git
   cd self-hosted-runner
   ```

2. Build the Docker image:

   ```sh
   cd Docker Image
   docker build -t custom-github-runner-mac:latest -f Dockerfile.mac ./
   ```

3. Edit the `docker-compose.mac.yml` file to use your custom image.

4. Deploy the self-hosted runner:
   ```sh
   docker-compose -f docker-compose.mac.yml up -d
   ```

### Building Your Own Docker Image on Windows

1. Clone the repository:

   ```sh
   git clone https://github.com/youssefbrr/self-hosted-runner.git
   cd self-hosted-runner
   ```

2. Build the Docker image:

   ```sh
   cd Docker Image
   docker build -t custom-github-runner-windows:latest -f Dockerfile.windows ./
   ```

3. Edit the `docker-compose.windows.yml` file to use your custom image.

4. Deploy the self-hosted runner:
   ```sh
   docker-compose -f docker-compose.windows.yml up -d
   ```

## Configuration

### Environment Variables

- `REPO`: The GitHub repository to register the runner to (format: `<owner>/<repo>`).
- `REG_TOKEN`: The registration token for the self-hosted runner from the GitHub repository settings.
- `NAME`: The name of the self-hosted runner.

## Notes for macOS Users

For macOS, keep in mind:

1. You need to have Docker Desktop for Mac installed and running.
2. The macOS runner uses different base images and paths compared to the Linux version.
3. Performance may differ from the Linux version due to the virtualization layer.

## Notes for Windows Users

For Windows, keep in mind:

1. You need to have Docker Desktop for Windows installed and running.
2. WSL 2 must be enabled and properly configured.
3. The Ubuntu 20.04 distribution should be installed through WSL.
4. Performance may vary depending on your system's virtualization settings.
5. Make sure your Windows system meets the minimum requirements for running Docker Desktop and WSL 2.
