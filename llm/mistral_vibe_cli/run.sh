#!/bin/sh
# Start an interactive Mistral Vibe session in the current directory.
# The `mistral-vibe-home` volume (authentication and settings) is created automatically on first run.

CONTAINER_UID=1000
CONTAINER_GID=1000

podman run --rm -it \
    -v .:/workspace \
    -v mistral-vibe-home:/home/user/.vibe \
    --userns=keep-id:uid=${CONTAINER_UID},gid=${CONTAINER_GID} \
    localhost/mistral-vibe-cli:latest \
    vibe
