# Mistral Vibe CLI in a rootless Podman container

This demo shows how to install and run [Mistral Vibe CLI](https://docs.mistral.ai/mistral-vibe/introduction/quickstart)
inside a rootless Podman container, while keeping the host working directory writable by the
current user without permission issues.

## How it works

- The container runs as a non-root user (`uid=1000`, `gid=1000`).
- `--userns=keep-id` maps the container user to your host user, so files written inside
  `/workspace` (mounted from `.`) are owned by you on the host.
- Mistral Vibe CLI is installed in the image at build time.
- Mistral Vibe's authentication data and settings are stored in a persistent named volume
  (`mistral-vibe-home`), mounted on `/home/user/.vibe`. The volume is created automatically
  on first run.

## Files

| File | Description |
|------|-------------|
| `Containerfile` | Defines the container image (Debian slim + Mistral Vibe CLI) |
| `build.sh` | Builds the image (installs Mistral Vibe CLI) |
| `run.sh` | Starts an interactive Mistral Vibe session in the current directory |

## Requirements

- [Podman](https://podman.io/) (rootless mode)

## Usage

### 1. Build the image

```sh
./build.sh
```

Mistral Vibe CLI is installed during the build
(`curl -LsSf https://mistral.ai/vibe/install.sh | bash`). To update it to the latest version,
rebuild without cache:

```sh
./build.sh --no-cache
```

### 2. Run

```sh
./run.sh
```

This mounts the current directory as `/workspace` and launches `vibe` interactively.
Any files created or modified by Mistral Vibe CLI will be owned by your host user.

## Volumes

| Volume | Mount point | Content |
|--------|-------------|---------|
| `mistral-vibe-home` | `/home/user/.vibe` | Mistral Vibe authentication and settings |
