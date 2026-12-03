#!/bin/bash

# Run the Claude Code CLI in a container, with the current directory
# bind-mounted on /workspace/<directory-name>.
#
# usage: run.sh [--claude-volume-name NAME] [CLAUDE_ARGS...]

set -euo pipefail

IMAGE="localhost/claude-code-cli:latest"

CONTAINER_UID=1000
CONTAINER_GID=1000

CLAUDE_VOLUME_NAME="claude-home"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --claude-volume-name)
            if [[ $# -lt 2 ]]; then
                echo "error: --claude-volume-name requires a value" >&2
                exit 1
            fi
            CLAUDE_VOLUME_NAME="$2"
            shift 2
            ;;
        --claude-volume-name=*)
            CLAUDE_VOLUME_NAME="${1#*=}"
            shift
            ;;
        *)
            break
            ;;
    esac
done

if [[ -z "${CLAUDE_VOLUME_NAME}" ]]; then
    echo "error: the volume name must not be empty" >&2
    exit 1
fi

command -v podman >/dev/null 2>&1 || { echo "error: podman not found" >&2; exit 1; }

if ! podman image exists "${IMAGE}"; then
    echo "error: image ${IMAGE} not found; run build.sh first" >&2
    exit 1
fi

# The current directory is handed over to the agent, read-write: refuse the
# directories that would expose SSH keys, cloud credentials, etc.
if [[ "${PWD}" == "/" || "${PWD}" == "${HOME}" ]]; then
    echo "error: refusing to mount ${PWD} into the container; cd into a project directory first" >&2
    exit 1
fi

# Claude Code keys its per-project state (history, --continue/--resume, folder
# trust, memory) on the working directory path, and the state volume is shared
# by all projects: mount each project on its own path so they do not all end
# up under the same key.
WORKSPACE="/workspace/$(basename "${PWD}")"

# Allocate a pseudo-TTY only when attached to a terminal, so that pipes and
# redirections keep working (e.g. `git diff | run.sh -p "review this"`).
if [[ -t 0 && -t 1 ]]; then
    tty_flags=(-it)
else
    tty_flags=(-i)
fi

# Forward the host git identity: the container has no ~/.gitconfig and its
# home directory is not persisted, so `git commit` would otherwise fail.
git_name="$(git config --get user.name 2>/dev/null || true)"
git_email="$(git config --get user.email 2>/dev/null || true)"
if [[ -n "${git_name}" ]]; then
    export GIT_AUTHOR_NAME="${git_name}" GIT_COMMITTER_NAME="${git_name}"
fi
if [[ -n "${git_email}" ]]; then
    export GIT_AUTHOR_EMAIL="${git_email}" GIT_COMMITTER_EMAIL="${git_email}"
fi

# - the container needs no capability and no setuid binary: drop them all;
# - ':z' labels the bind mount for SELinux hosts (no-op elsewhere);
# - a bare `-e VAR` forwards VAR into the container only when it is set.
exec podman run --rm "${tty_flags[@]}" \
    --userns="keep-id:uid=${CONTAINER_UID},gid=${CONTAINER_GID}" \
    --cap-drop=all \
    --security-opt=no-new-privileges \
    -v "${PWD}:${WORKSPACE}:z" \
    -v "${CLAUDE_VOLUME_NAME}:/home/user/.claude" \
    -w "${WORKSPACE}" \
    -e GIT_AUTHOR_NAME -e GIT_AUTHOR_EMAIL \
    -e GIT_COMMITTER_NAME -e GIT_COMMITTER_EMAIL \
    -e COLORTERM \
    "${IMAGE}" \
    claude "$@"
