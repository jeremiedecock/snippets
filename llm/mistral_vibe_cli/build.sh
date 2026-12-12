#!/bin/sh
# Build the mistral-vibe-cli:latest image (Mistral Vibe CLI is installed during the build).
# Extra arguments are passed to `podman build`, e.g. `./build.sh --no-cache` to update Mistral Vibe CLI.

podman build -t mistral-vibe-cli:latest "$@" .
