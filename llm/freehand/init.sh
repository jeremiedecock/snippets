#!/bin/sh

# Install FreeHand into the persistent home volume.
# Run this script once before using run.sh.
# C.f. https://github.com/microsoft/FreeHand/tree/main

CONTAINER_UID=1000
CONTAINER_GID=1000

podman run --rm -it \
    -v freehand-home:/home/user \
    --userns=keep-id:uid=${CONTAINER_UID},gid=${CONTAINER_GID} \
    localhost/freehand:latest \
    pip install freehand-ai
