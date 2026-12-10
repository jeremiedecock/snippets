# Tau in a rootless Podman container

This demo shows how to install and run [Tau](https://github.com/huggingface/tau)
inside a rootless Podman container, while keeping the host working directory writable by the
current user without permission issues.

## How it works

- The container runs as a non-root user (`uid=1000`, `gid=1000`).
- `--userns=keep-id` maps the container user to your host user, so files written inside
  `/workspace` (mounted from `.`) are owned by you on the host.
- Tau and its authentication data are stored in a single persistent named volume
  (`tau-home`), mounted as the container's home directory.

## Files

| File | Description |
|------|-------------|
| `Containerfile` | Defines the container image (Debian slim + build tools) |
| `build.sh` | Builds the image |
| `init.sh` | Installs Tau into the persistent home volume (run once) |
| `run.sh` | Starts an interactive Tau session in the current directory |

## Requirements

- [Podman](https://podman.io/) (rootless mode)

## Usage

### 1. Build the image

```sh
./build.sh
```

### 2. Initialize (run once)

Install Tau into the persistent named volume:

```sh
./init.sh
```

This runs `uv tool install tau-ai` inside a temporary container
and stores the result in the `tau-home` Podman volume. Your authentication data
and Tau settings will also be persisted in this volume across sessions.

> Re-run `init.sh` whenever you want to update Tau to the latest version.

### 3. Run

```sh
./run.sh
```

This mounts the current directory as `/workspace` and launches `tau` interactively.
Any files created or modified by Frehand will be owned by your host user.

## Volumes

| Volume | Mount point | Content |
|--------|-------------|---------|
| `tau-home` | `/home/user` | Tau binary, authentication, settings |
