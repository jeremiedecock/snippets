#!/bin/bash

# Build the image.
#
# The Claude Code CLI install layer is keyed on the CACHEBUST build argument.
# A plain build reuses the value recorded (as a label) in the current image, so
# that layer stays cached and the CLI is left alone; pass --update to use a new
# value, which forces the layer to re-run (i.e. to pick up a newer CLI release)
# without rebuilding the apt layer above it.

set -euo pipefail

IMAGE="localhost/claude-code-cli:latest"
CACHEBUST_LABEL="claude-code.cachebust"

# Work from the directory of this script, whatever the current directory is.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

UPDATE=0

while [[ $# -gt 0 ]]; do
    case "$1" in
        --update)
            UPDATE=1
            shift
            ;;
        *)
            echo "usage: $0 [--update]" >&2
            exit 1
            ;;
    esac
done

command -v podman >/dev/null 2>&1 || { echo "error: podman not found" >&2; exit 1; }

# Reuse the cache key of the current image, unless an update is requested.
# No image yet (or an image built before this label existed): use a new key,
# so the first build always installs a current CLI.
CACHEBUST=""
if [[ "${UPDATE}" -eq 0 ]] && podman image exists "${IMAGE}"; then
    CACHEBUST="$(podman image inspect \
        --format "{{ index .Labels \"${CACHEBUST_LABEL}\" }}" "${IMAGE}" 2>/dev/null || true)"
    if [[ "${CACHEBUST}" == "<no value>" ]]; then
        CACHEBUST=""
    fi
fi
if [[ -z "${CACHEBUST}" ]]; then
    CACHEBUST="$(date +%Y-%m-%dT%H:%M:%S)"
fi

podman build -t "${IMAGE}" -f "${SCRIPT_DIR}/claude.containerfile" \
    --build-arg "CACHEBUST=${CACHEBUST}" \
    --label "${CACHEBUST_LABEL}=${CACHEBUST}" \
    "${SCRIPT_DIR}"
