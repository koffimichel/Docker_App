#!/bin/bash

set -e

# ==============================
# DEFAULT VALUES
# ==============================
DOCKER_VERSION=""
INSTALL_COMPOSE=false
ROOTLESS=false
TARGET_USER=$(whoami)

# ==============================
# HELP FUNCTION
# ==============================
usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --version <version>   Install specific Docker version"
    echo "  --compose            Install Docker Compose"
    echo "  --rootless           Enable rootless Docker"
    echo "  --user <username>    Target user (default: current user)"
    echo "  --help               Show this help message"
    exit 1
}

# ==============================
# PARSE ARGUMENTS
# ==============================
while [[ $# -gt 0 ]]; do
    case $1 in
        --version)
            DOCKER_VERSION="$2"
            shift 2
            ;;
        --compose)
            INSTALL_COMPOSE=true
            shift
            ;;
        --rootless)
            ROOTLESS=true
            shift
            ;;
        --user)
            TARGET_USER="$2"
            shift 2
            ;;
        --help)
            usage
            ;;
        *)
            echo "❌ Unknown option: $1"
            usage
            ;;
    esac
done

# ==============================
# DETECT OS
# ==============================
echo "🔍 Detecting OS..."

. /etc/os-release
OS=$ID
VERSION=$VERSION_ID

echo "✅ OS: $OS ($VERSION)"

# ==============================
# INSTALL FUNCTIONS
# ==============================

install_amazon() {
    echo "📦 Amazon Linux Docker install..."
    sudo amazon-linux-extras enable docker
    sudo yum clean metadata
    sudo yum install -y docker
}

install_debian() {
    echo "📦 Debian/Ubuntu Docker install..."

    sudo apt-get update
    sudo apt-get install -y ca-certificates curl gnupg lsb-release

    sudo mkdir -p /etc/apt/keyrings

    curl -fsSL https://download.docker.com/linux/$OS/gpg | \
        sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg

    echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
    https://download.docker.com/linux/$OS \
    $(lsb_release -cs) stable" | \
    sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

    sudo apt-get update

    if [ -n "$DOCKER_VERSION" ]; then
        sudo apt-get install -y docker-ce=$DOCKER_VERSION docker-ce-cli=$DOCKER_VERSION containerd.io
    else
        sudo apt-get install -y docker-ce docker-ce-cli containerd.io
    fi
}

# 🔴 CentOS 9 ONLY
install_centos9() {
    echo "📦 CentOS 9 Docker install..."

    # Ensure dnf plugins
    sudo dnf install -y dnf-plugins-core

    # Enable CRB repo (important for dependencies)
    sudo dnf config-manager --set-enabled crb || true

    # Add Docker repo
    sudo dnf config-manager \
        --add-repo https://download.docker.com/linux/centos/docker-ce.repo

    # Install dependencies sometimes required
    sudo dnf install -y device-mapper-persistent-data lvm2

    # Install Docker
    if [ -n "$DOCKER_VERSION" ]; then
        sudo dnf install -y \
            docker-ce-$DOCKER_VERSION \
            docker-ce-cli-$DOCKER_VERSION \
            containerd.io
    else
        sudo dnf install -y \
            docker-ce \
            docker-ce-cli \
            containerd.io
    fi
}

# ==============================
# INSTALL ROUTER
# ==============================
case "$OS" in
    amzn)
        install_amazon
        ;;
    ubuntu|debian)
        install_debian
        ;;
    centos)
        # Check version = 9
        MAJOR_VERSION=$(echo $VERSION | cut -d'.' -f1)

        if [[ "$MAJOR_VERSION" == "9" ]]; then
            install_centos9
        else
            echo "❌ This script supports ONLY CentOS 9 (detected: $VERSION)"
            exit 1
        fi
        ;;
    *)
        echo "❌ Unsupported OS: $OS"
        exit 1
        ;;
esac

# ==============================
# START DOCKER
# ==============================
echo "🚀 Starting Docker..."
sudo systemctl enable docker
sudo systemctl start docker

# ==============================
# USER CONFIG
# ==============================
echo "👤 Adding $TARGET_USER to docker group..."
sudo usermod -aG docker $TARGET_USER

# ==============================
# INSTALL DOCKER COMPOSE
# ==============================
if [ "$INSTALL_COMPOSE" = true ]; then
    echo "📦 Installing Docker Compose..."

    sudo curl -L \
    https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m) \
    -o /usr/local/bin/docker-compose

    sudo chmod +x /usr/local/bin/docker-compose

    docker-compose --version
fi

# ==============================
# ROOTLESS MODE
# ==============================
if [ "$ROOTLESS" = true ]; then
    echo "🔐 Enabling rootless Docker..."

    sudo apt-get install -y uidmap 2>/dev/null || true
    sudo dnf install -y shadow-utils 2>/dev/null || true

    dockerd-rootless-setuptool.sh install

    echo "👉 Run:"
    echo "export DOCKER_HOST=unix:///run/user/$(id -u $TARGET_USER)/docker.sock"
fi

# ==============================
# VERIFY
# ==============================
echo "🔎 Docker version:"
docker --version || true

echo ""
echo "✅ INSTALLATION COMPLETE"
echo "⚠️ Logout/login or run: newgrp docker"