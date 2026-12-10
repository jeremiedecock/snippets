#!/bin/sh
# Build the tau:latest image (Tau is installed during the build).
# Extra arguments are passed to `podman build`, e.g. `./build.sh --no-cache` to update Tau.

podman build -t tau:latest "$@" .
