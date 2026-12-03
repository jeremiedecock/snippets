# The Debian release is pinned (instead of the moving `stable` tag) so that a new Debian
# release never changes the image as a side effect of a rebuild; bump it deliberately.
ARG DEBIAN_RELEASE=trixie
FROM docker.io/library/debian:${DEBIAN_RELEASE}-slim

ARG CONTAINER_UID=1000
ARG CONTAINER_GID=1000

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    gh \
    git \
    jq \
    less \
    make \
    neovim \
    npm \
    pipx \
    python3-pip \
    ripgrep \
    && rm -rf /var/lib/apt/lists/*

# Create a non-root user
RUN groupadd --gid "${CONTAINER_GID}" user \
 && useradd \
      --uid "${CONTAINER_UID}" \
      --gid "${CONTAINER_GID}" \
      --no-log-init \
      --shell /bin/bash \
      --create-home \
      user \
 && mkdir -p /workspace \
 && chown user:user /workspace

# Switch to the non-root user
USER user

# Default working directory; claude.sh overrides it at run time with
# `-w /workspace/<project-name>` so that each project gets a unique path
# (Claude Code keys its per-project state on the working directory).
WORKDIR /workspace

# - PATH: make `claude` available in all processes (CMD uses exec form, so ~/.bashrc is never sourced)
# - EDITOR: use Neovim when Claude Code shells out to an editor (e.g. to edit a long prompt)
# - CLAUDE_CONFIG_DIR: keep ALL Claude Code state (OAuth token in .credentials.json,
#   .claude.json, settings, history...) in a single directory, bind-mounted from the host.
#   C.f. https://code.claude.com/docs/en/devcontainer.md#persist-authentication-and-settings-across-rebuilds
# - DISABLE_AUTOUPDATER: the CLI version is managed by the image (run `./claude.sh --update`
#   to update); auto-updates would be lost when the container exits anyway
ENV HOME=/home/user \
    PATH="/home/user/.local/bin:${PATH}" \
    LANG=C.UTF-8 \
    EDITOR=nvim \
    VISUAL=nvim \
    CLAUDE_CONFIG_DIR=/home/user/.claude \
    DISABLE_AUTOUPDATER=1

# Pre-create the mount point so that it belongs to 'user'
RUN mkdir -p "${HOME}/.local" "${HOME}/.claude"

# Install Claude Code CLI into the image (~/.local/bin/claude).
# - CLAUDE_VERSION: a release channel (`latest` or `stable`) or an exact version number
#   (e.g. 2.1.89). Set an exact version here to freeze the CLI across rebuilds.
#   C.f. https://code.claude.com/docs/en/setup.md
# - CACHEBUST: `./claude.sh --build` reuses the value recorded in the current image, so
#   this layer stays cached; `./claude.sh --update` passes a new value to force it to
#   re-run (i.e. to update Claude Code) without rebuilding the layers above.
# - `claude --version` makes the build fail if the download silently failed (a failing
#   `curl` on the left of the pipe would otherwise go unnoticed).
ARG CLAUDE_VERSION=latest
ARG CACHEBUST=0
RUN echo "cachebust=${CACHEBUST}" \
 && curl -fsSL https://claude.ai/install.sh | bash -s "${CLAUDE_VERSION}" \
 && claude --version

# RUN pip install --user --no-cache-dir --upgrade pip
# RUN pip install --user --no-cache-dir --upgrade -r requirements.txt

CMD ["claude"]
