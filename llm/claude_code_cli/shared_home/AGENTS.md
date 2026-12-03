# AGENTS.md

This file provides guidance to coding agents (Claude Code, Codex CLI, Gemini CLI, …) when working with code in this repository.

## What this repository is

Three shell/container files that package the Claude Code CLI into a rootless Podman container. There is no application code, no test suite, and no build system beyond `podman build`.

Note that the packaged CLI is the *subject* of this repository, not necessarily the agent reading this file. If you are an agent running via `run.sh`, you are executing **inside the very image defined here**: editing `claude.containerfile` changes nothing for the current session — the image must be rebuilt and a new container started to take effect.

## Commands

```sh
./build.sh                                   # podman build -t localhost/claude-code-cli:latest
./build.sh --update                          # same, but force the Claude Code CLI layer to re-run
./run.sh [claude args...]                    # run the CLI with $PWD bind-mounted at /workspace/<directory-name>
./run.sh --claude-volume-name my-vol [args]  # use a different state volume (must precede claude args)
```

`build.sh` can be called from any directory (it resolves its own location). `run.sh` is meant to be called from the project directory to work on.

`run.sh` parses only `--claude-volume-name` (both `--opt value` and `--opt=value` forms) and stops at the first unrecognized argument, forwarding the rest verbatim to `claude`.

## How the pieces fit together

**State persistence.** All CLI state (OAuth token in `.credentials.json`, `.claude.json`, settings, history) is consolidated under a single directory via `CLAUDE_CONFIG_DIR=/home/user/.claude`, which `run.sh` backs with a named Podman volume (`claude-home` by default). The container is `--rm`, so anything written outside that volume or outside the workspace bind mount is lost on exit.

**One workspace path per project.** The state volume is shared by every project, and Claude Code keys its per-project state (history, `--continue`/`--resume`, folder trust, memory) on the working directory path. `run.sh` therefore mounts `$PWD` on `/workspace/<directory-name>` and makes it the working directory, instead of a fixed `/workspace` that would merge all projects under one key. Two projects whose directories have the same name still share a key: give them distinct state volumes with `--claude-volume-name`.

**UID/GID alignment.** `run.sh`'s `--userns=keep-id:uid=1000,gid=1000` maps the invoking host user onto container UID/GID 1000, so files created in the bind-mounted workspace stay owned by the host user. The `CONTAINER_UID`/`CONTAINER_GID` values in `run.sh` must match the `ARG` defaults in `claude.containerfile`; changing one without the other breaks write access to both the workspace and the state volume.

**CLI version.** `DISABLE_AUTOUPDATER=1` — the CLI version is fixed by the image, since in-container auto-updates would vanish with the container. Updating the CLI means re-running the `curl … install.sh` layer, which is why it sits last and is gated by `ARG CACHEBUST`: a new value invalidates only that layer, leaving the apt layer cached. `build.sh` records the value in the image label `claude-code.cachebust`; a plain `./build.sh` reads it back from the current image and reuses it, so the cached CLI layer is kept, while `./build.sh --update` passes the current timestamp to pull a newer release. Reusing the recorded value (rather than a constant) matters: a constant would hit the stale layer of an older build and silently downgrade the CLI after an `--update`. Note that changing a layer *above* the install layer (e.g. the apt package list) re-runs it too; to freeze the CLI regardless, set `ARG CLAUDE_VERSION` in `claude.containerfile` to an exact version number instead of `latest`.

**Base image.** The Debian release is pinned through `ARG DEBIAN_RELEASE` rather than the moving `stable` tag; bump it deliberately.

## Security model

The container limits what the agent can touch on the host; it is not a full sandbox. Keep these limits in mind, especially with `--dangerously-skip-permissions`:

- **The workspace is mounted read-write.** Anything the agent writes there lands on the host, including files that the host later executes: `.git/hooks`, `.git/config`, build scripts, and — when the workspace is this repository — `build.sh` and `run.sh` themselves. Review changes before running them on the host.
- **Outbound network is unrestricted.** A malicious project can exfiltrate whatever the container can read, including the OAuth token stored in the state volume. There is no egress allowlist (the official devcontainer has an `init-firewall.sh` for that).
- **The state volume is shared by all projects**: a session in one project can read the history of the others.
- `run.sh` drops all capabilities, sets `no-new-privileges`, and refuses to mount `$HOME` or `/`. No host secret (`~/.ssh`, cloud credentials, `gh` token) is mounted or forwarded; keep it that way.

## Conventions

- Both `build.sh` and `run.sh` are `/bin/bash` and use bash idioms (`[[ ]]`, arrays) with `set -euo pipefail`; keep new scripts on bash rather than reintroducing a `/bin/sh` variant.
- The image stays deliberately small (`debian:<release>-slim`, `--no-install-recommends`). Tooling installed for in-container agent use: `gh`, `git`, `jq`, `just`, `less`, `make`, `neovim`, `npm`, `pipx`, `python3-pip`, `ripgrep`, `wget`, `wl-clipboard`. Add to that list only when a tool is actually needed at runtime, and keep this list in sync with `claude.containerfile`.
- `wl-clipboard` is installed but `run.sh` does not forward the host Wayland socket, so `wl-copy`/`wl-paste` cannot reach the host clipboard as is. Forwarding it would give the agent read access to the clipboard.
- The container runs as non-root `user`; keep it that way and pre-create any new mount point with the right ownership before the `USER user` switch.
- `EDITOR`/`VISUAL` are set to `nvim` so terminal agents that shell out to an editor for long prompts work out of the box.

## Agent instruction files

`AGENTS.md` is the single source of truth. `CLAUDE.md` is a symlink to it — edit `AGENTS.md` only. If another agent needs its own filename (e.g. `GEMINI.md`), add a symlink rather than a copy.
