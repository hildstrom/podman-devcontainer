# Podman Devcontainer

A Rocky Linux 10 development container for running [Claude Code](https://www.anthropic.com/claude-code) and the [Codex CLI](https://github.com/openai/codex) in an isolated environment, built and run with [Podman](https://podman.io/).

This project is the Podman counterpart to [apple-devcontainer](https://github.com/hildstrom/apple-devcontainer), which targets Apple's `container` runtime on macOS.

## Background

Running coding agents with full permissions is much safer inside a container than on the host. This project provides a reusable image that:

- Ships a non-root `dev` user with passwordless `sudo`.
- Includes a full toolchain: the "Development Tools" group, Rust (via rustup), Homebrew (Linuxbrew), PlantUML with Java and Graphviz.
- Installs `claude-code` and `codex` through Homebrew.
- Keeps agent configuration separate from your host configuration, so the container never writes to your real `~/.claude` or `~/.codex`.
- Points Claude Code and Codex at a local model served by LM Studio on the host.
- Trusts corporate TLS interception through an extra CA bundle baked into the image.

## Motivation

This project grew out of working with [apple-devcontainer](https://github.com/hildstrom/apple-devcontainer) on Apple's `container` runtime. Its pain points led to this Podman-based version:

- **Single-file bind mounts** such as `~/.claude.json` were unreliable and needed several workarounds.
- **Container-to-host DNS** had to be set up again after every reboot, and host routing was fragile.
- **Host route setup** for Apple's runtime sometimes broke other software on the host, including VMs and VPN clients.
- **Podman** has caused fewer of these problems in day-to-day use, and the experience has been smoother.
- **The Trail of Bits configuration** used by apple-devcontainer was heavier and slower than this use case needed, so this project keeps the setup minimal.

## Requirements

- [Podman](https://podman.io/docs/installation) on macOS, with a running Podman machine. Podman on macOS runs containers inside a Linux VM, so the machine must be initialized and started before you build:

  ```bash
  podman machine init     # first time only
  podman machine start
  ```

- `python3` on the macOS host (used by the build script to edit agent settings). The Xcode Command Line Tools provide it.
- An existing `~/.claude` and `~/.codex` directory on the host, or the build script will fail when copying them. Run Claude Code and Codex once on the host first if you have not already.
- Optional: [LM Studio](https://lmstudio.ai/) listening on port `1234` on the host, for the local-model commands below.

## Setup

1. **Replace the CA bundle if needed.** `ca-bundle.crt` is copied into the image and trusted at build time. Replace its contents with your own organization's root certificates, or with an empty file if you do not need extra CAs.

2. **Build the image.**

   ```bash
   ./build-devc.sh
   ```

   The script:
   - Seeds `~/.claude-devc`, `~/.claude-devc.json`, and `~/.codex-devc` from your host configuration the first time it runs. Later runs reuse these copies.
   - Sets `DISABLE_AUTOUPDATER=1` in the container's Claude settings, and turns off the Codex background daemon.
   - Runs `podman build` and tags the image as both `devc:<timestamp>` and `devc:latest`.

3. **Add an alias** so you can start the container from any project directory:

   ```bash
   alias devc="/path/to/podman-devcontainer/run-devc.sh"
   ```

   Add this line to `~/.bashrc` or `~/.zshrc`.

4. **Start the container** from your project directory:

   ```bash
   cd /path/to/your/project
   devc
   ```

   The current directory is mounted at `/working` inside the container, and you land in a bash shell as `dev`.

5. **Log in to Claude Code** the first time. Inside the container:

   ```bash
   claude
   # complete /login, then /exit
   ```

   Credentials are stored in `~/.claude-devc` on the host, so you only need to do this once.

## Local models via LM Studio

The container reaches the host through `host.containers.internal`. To use a local model:

1. Start LM Studio's server on port `1234` and load a model. The commands below expect `google/gemma-4-26b-a4b-qat`. Change `--model` in `bashrc-additions.txt` to match your model.
2. Inside the container, run:

   ```bash
   claude-local    # Claude Code against LM Studio
   codex-local     # Codex CLI against LM Studio (--oss, lm_studio provider)
   ```

These shell functions are defined in `bashrc-additions.txt`, which is appended to `/home/dev/.bashrc` at build time. `codex-config.toml` sets the same LM Studio provider in Codex's configuration.

## Other files

- `Containerfile`: image definition.
- `build-devc.sh`: prepares host configuration directories and builds the image.
- `run-devc.sh`: starts a container with your agent configuration and current directory mounted.
- `bashrc-additions.txt`: shell helpers (`claude-local`, `codex`, `codex-local`) appended to the container's `.bashrc`.
- `codex-config.toml`: default Codex configuration, copied into `~/.codex-devc` on first build.
- `ca-bundle.crt`: extra CA certificates trusted by the image.

## Security note

`run-devc.sh` starts the container with `--privileged`, and Codex is configured with `sandbox_mode = "danger-full-access"` and `approval_policy = "never"`. Claude Code is launched by `claude-local` with permissions bypassed. Only run this container against projects you trust, and remember that the mounted project directory is writable from inside the container.

## Status

Work in progress. Written for Podman on macOS.

- The project directory and your home directory (for `~/.claude-devc`, `~/.claude-devc.json`, and `~/.codex-devc`) must be shared into the Podman machine. macOS machines share your home folder by default, so projects under `/Users/...` work without extra setup. Projects elsewhere on the Mac need to be added to the machine's shared folders.
- `host.containers.internal` is how the container reaches LM Studio on the macOS host. If `claude-local` or `codex-local` cannot connect, check that LM Studio's server is running on port `1234` and try `curl http://host.containers.internal:1234/v1/models` from inside the container.
- If the Podman machine is stopped or restarted, run `podman machine start` before using `devc`.
