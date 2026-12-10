# Tau in a rootless Podman container

This demo shows how to install and run [Tau](https://github.com/huggingface/tau)
inside a rootless Podman container, while keeping the host working directory writable by the
current user without permission issues.

## How it works

- The container runs as a non-root user (`uid=1000`, `gid=1000`).
- `--userns=keep-id` maps the container user to your host user, so files written inside
  `/workspace` (mounted from `.`) are owned by you on the host.
- Tau is installed in the image at build time (`uv tool install tau-ai` in the `Containerfile`).
- Tau's authentication data and settings are stored in a persistent named volume
  (`tau-home`), mounted on `/home/user/.tau`. Podman creates it automatically on first run.

## Files

| File | Description |
|------|-------------|
| `Containerfile` | Defines the container image (Python slim + uv, git, ripgrep) and installs Tau |
| `build.sh` | Builds the `tau:latest` image |
| `run.sh` | Starts an interactive Tau session in the current directory |

## Requirements

- [Podman](https://podman.io/) (rootless mode)

## Usage

### 1. Build the image

```sh
./build.sh
```

This installs the latest version of Tau into the image. To update Tau later, rebuild without
the cache so the install step is run again:

```sh
./build.sh --no-cache
```

### 2. Run

```sh
./run.sh
```

This mounts the current directory as `/workspace` and launches `tau` interactively.
Extra arguments are passed on to `tau`.
Any files created or modified by Tau will be owned by your host user.

## Volumes

| Volume | Mount point | Content |
|--------|-------------|---------|
| `tau-home` | `/home/user/.tau` | Tau authentication and settings |
