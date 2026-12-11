# Freehand in a rootless Podman container

This demo shows how to install and run [Freehand](https://github.com/microsoft/FreeHand/tree/main)
inside a rootless Podman container, while keeping the host working directory writable by the
current user without permission issues.

## How it works

- The container runs as a non-root user (`uid=1000`, `gid=1000`).
- `--userns=keep-id` maps the container user to your host user, so files written inside
  `/workspace` (mounted from `.`) are owned by you on the host.
- Freehand is installed in the image at build time (`pip install freehand-ai`).
- Freehand's authentication data and settings are stored in a persistent named volume
  (`freehand-home`), mounted on `/home/user/.freehand`.

## Files

| File | Description |
|------|-------------|
| `Containerfile` | Defines the container image (Python slim + Freehand) |
| `build.sh` | Builds the image (installs Freehand) |
| `run.sh` | Starts an interactive Freehand session in the current directory |

## Requirements

- [Podman](https://podman.io/) (rootless mode)

## Usage

### 1. Build the image

```sh
./build.sh
```

Freehand is installed during the build. To update it to the latest version, rebuild without cache:

```sh
./build.sh --no-cache
```

### 2. Run

```sh
./run.sh
```

This mounts the current directory as `/workspace` and launches `freehand` interactively.
Any files created or modified by Freehand will be owned by your host user.

## Volumes

| Volume | Mount point | Content |
|--------|-------------|---------|
| `freehand-home` | `/home/user/.freehand` | Freehand authentication and settings |
