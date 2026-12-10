#!/bin/sh

# Install Tau into the persistent home volume.
# Run this script once before using run.sh.
# C.f. https://github.com/huggingface/tau

CONTAINER_UID=1000
CONTAINER_GID=1000

podman run --rm -it \
    -v tau-home:/home/user \
    --userns=keep-id:uid=${CONTAINER_UID},gid=${CONTAINER_GID} \
    localhost/tau:latest \
    uv tool install tau-ai
