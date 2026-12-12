# Base image: Go on Debian (bookworm), not Alpine.
ARG GO_VERSION=1
FROM golang:${GO_VERSION}-bookworm

ARG NODE_MAJOR=26

ENV DEBIAN_FRONTEND=noninteractive

# Wails v2 system dependencies on Linux:
#   - gtk3: UI toolkit
#   - webkit2gtk-4.0: required by wails v2.8.0 (version pinned in lpedit/go.mod)
#   - webkit2gtk-4.1: required by the wails CLI installed below (>= 2.9)
#   - libasound2-dev: lpedit-lib/hw links against ALSA (-lasound)
#   - mesa/egl + fonts: WebKitGTK needs them to draw text and windows
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
        pkg-config \
        git \
        openssh-client \
        ca-certificates \
        curl \
        gnupg \
        libgtk-3-dev \
        libwebkit2gtk-4.0-dev \
        libwebkit2gtk-4.1-dev \
        libasound2-dev \
        libglx-mesa0 \
        libgl1-mesa-dri \
        libegl1 \
        libgles2 \
        fontconfig \
        fonts-dejavu-core \
        x11-utils \
        wayland-utils \
        xvfb \
    && rm -rf /var/lib/apt/lists/*

# Node.js + Yarn 1 (lpedit/frontend/yarn.lock is a v1 lockfile)
RUN curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | bash - \
    && apt-get install -y --no-install-recommends nodejs \
    && npm install --global yarn@1.22.22 \
    && npm cache clean --force \
    && rm -rf /var/lib/apt/lists/*

# Wails v2 CLI
RUN go install github.com/wailsapp/wails/v2/cmd/wails@latest

# Mistral Vibe CLI: the installer ships uv and lands vibe in /root/.local/bin.
# The directory must be on PATH first, the installer fails if it is not.
ENV PATH=/root/.local/bin:$PATH
RUN curl -LsSf https://mistral.ai/vibe/install.sh | bash

# Debian's /etc/profile rewrites PATH for root: re-inject the tool directories
# so `go`, `wails` and `vibe` stay available in a login shell.
RUN printf '%s\n' \
        '# Debian default that rewrites PATH for root' \
        'for dir in /usr/local/go/bin /go/bin /root/.local/bin; do' \
        '    case ":$PATH:" in *":$dir:"*) ;; *) PATH="$dir:$PATH" ;; esac' \
        'done' \
        'export PATH' \
        > /etc/profile.d/00-path.sh
