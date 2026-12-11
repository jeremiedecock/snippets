#!/bin/sh
# Build the freehand:latest image (Freehand is installed during the build).
# Extra arguments are passed to `podman build`, e.g. `./build.sh --no-cache` to update Freehand.

podman build -t freehand:latest "$@" .
