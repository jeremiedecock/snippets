#!/bin/sh
# Start an interactive Tau session in the current directory.
# - the current directory is mounted as /workspace
# - the `tau-home` volume (created automatically if missing) persists Tau's auth and settings
# - --userns=keep-id makes files written in /workspace belong to the host user
# Extra arguments are passed to `tau`. Requires the image built by ./build.sh.

CONTAINER_UID=1000
CONTAINER_GID=1000

podman run --rm -it \
    -v .:/workspace \
    -v tau-home:/home/user/.tau \
    --userns=keep-id:uid=${CONTAINER_UID},gid=${CONTAINER_GID} \
    localhost/tau:latest \
    tau "$@"
