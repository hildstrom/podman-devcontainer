FROM quay.io/rockylinux/rockylinux:10

# additional CA certs
COPY ca-bundle.crt /etc/pki/ca-trust/source/anchors/
RUN update-ca-trust

# create a non-root dev user with passwordless sudo perms
RUN --mount=type=cache,target=/var/cache/dnf,sharing=locked,Z \
    dnf install -y --setopt=keepcache=1 \
    sudo && \
    useradd dev -G wheel && \
    echo "dev ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/dev

# Build tools (needed to compile Rust crates with native deps)
RUN --mount=type=cache,target=/var/cache/dnf,sharing=locked,Z \
    dnf groupinstall -y --setopt=keepcache=1 \
    "Development Tools"

# PlantUML and its runtime dependencies (Java, Graphviz)
RUN --mount=type=cache,target=/var/cache/dnf,sharing=locked,Z \
    dnf install -y --setopt=keepcache=1 \
    epel-release \
    && dnf makecache \
    && dnf install -y --setopt=keepcache=1 \
    plantuml java-21-openjdk-headless graphviz \
    && plantuml -version

# Homebrew (Linuxbrew) needs these; it installs to /home/linuxbrew/.linuxbrew
RUN --mount=type=cache,target=/var/cache/dnf,sharing=locked,Z \
    dnf install -y --setopt=keepcache=1 \
    procps-ng curl file git && \
    mkdir -p /home/linuxbrew/.linuxbrew && chown -R dev:dev /home/linuxbrew
USER dev
ENV NONINTERACTIVE=1
RUN /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
ENV PATH="/home/linuxbrew/.linuxbrew/bin:/home/linuxbrew/.linuxbrew/sbin:${PATH}"

# install claude code and codex via brew instead of piped shell script
RUN --mount=type=cache,target=/home/linuxbrew/.cache/Homebrew,sharing=locked,Z \
    brew install claude-code codex && \
    claude --version && codex --version

# Rust toolchain via rustup
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --default-toolchain stable
ENV PATH="/home/dev/.cargo/bin:${PATH}"
RUN rustc --version && cargo --version

# ~/.bashrc additions like claude-local and codex-local
RUN --mount=type=bind,source=bashrc-additions.txt,target=/tmp/bashrc-additions.txt cat /tmp/bashrc-additions.txt >> /home/dev/.bashrc

# shell by default and dev user by default
USER dev
ENTRYPOINT /bin/bash

