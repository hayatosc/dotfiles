#!/bin/bash
set -euo pipefail

if command -v docker &>/dev/null; then
    echo "Docker is already installed, skipping."
    exit 0
fi

if ! grep -qi microsoft /proc/version 2>/dev/null && [ -z "${WSL_DISTRO_NAME:-}" ]; then
    echo "Not running on WSL2; skipping Docker installation."
    exit 0
fi

echo "==> Installing Docker Engine on WSL2..."

sudo apt-get update -y
sudo apt-get install -y ca-certificates curl

DISTRO_ID=$(. /etc/os-release && echo "${ID:-}")
VERSION_CODENAME=$(. /etc/os-release && echo "${VERSION_CODENAME:-}")
case "$DISTRO_ID" in
    ubuntu|debian) ;;
    *)
        echo "Unsupported distro '${DISTRO_ID:-unknown}' for automated Docker install; skipping."
        exit 0
        ;;
esac

sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL "https://download.docker.com/linux/${DISTRO_ID}/gpg" \
    -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] \
    https://download.docker.com/linux/${DISTRO_ID} \
    ${VERSION_CODENAME} stable" \
    | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

sudo apt-get update -y
sudo apt-get install -y \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin

sudo usermod -aG docker "$USER"

if systemctl is-enabled docker &>/dev/null || sudo systemctl enable --now docker; then
    echo "==> Docker daemon enabled via systemd."
else
    echo "==> systemd not available. Start Docker manually with: sudo dockerd &"
fi

echo "==> Docker installation complete."
echo "    Re-login (or run 'newgrp docker') to use docker without sudo."
