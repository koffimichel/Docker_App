# 🐳 Docker Auto-Installer

A portable Bash script to install Docker (and optionally Docker Compose) on multiple Linux distributions, with support for rootless mode and version pinning.

---

## 📋 Supported Operating Systems

| OS | Version |
|---|---|
| Ubuntu | All LTS versions |
| Debian | All stable versions |
| CentOS | **9 only** |
| Amazon Linux | 2+ |

> ⚠️ CentOS versions below 9 are **not supported** and will cause the script to exit.

---

## 🚀 Quick Start

```bash
# Clone or download the script
chmod +x install_docker.sh

# Basic install (latest Docker, current user)
./install_docker.sh
```

---

## ⚙️ Options

| Flag | Argument | Description | Default |
|---|---|---|---|
| `--version` | `<version>` | Install a specific Docker version | Latest |
| `--compose` | — | Also install Docker Compose | Disabled |
| `--rootless` | — | Enable rootless Docker mode | Disabled |
| `--user` | `<username>` | Target user for docker group | Current user |
| `--help` | — | Show usage message | — |

---

## 📖 Usage Examples

```bash
# Install latest Docker
./install_docker.sh

# Install a specific Docker version
./install_docker.sh --version 24.0.5

# Install Docker + Compose
./install_docker.sh --compose

# Install for a specific user
./install_docker.sh --user alice

# Full install: specific version, Compose, rootless, custom user
./install_docker.sh --version 24.0.5 --compose --rootless --user alice
```

---

## 🔄 What the Script Does

1. **Detects the OS** via `/etc/os-release`
2. **Installs Docker** using the appropriate package manager:
   - `apt-get` for Debian/Ubuntu (with official Docker GPG key + APT repo)
   - `dnf` for CentOS 9 (with official Docker repo + CRB dependencies)
   - `yum` + `amazon-linux-extras` for Amazon Linux
3. **Enables and starts** the Docker systemd service
4. **Adds the target user** to the `docker` group (no `sudo` required after re-login)
5. *(Optional)* **Installs Docker Compose** from the latest GitHub release
6. *(Optional)* **Configures rootless mode** using `dockerd-rootless-setuptool.sh`
7. **Verifies** the installation by printing the Docker version

---

## 🔐 Rootless Mode

When `--rootless` is passed, Docker runs without root privileges — recommended for improved security.

After installation, export the socket path:

```bash
export DOCKER_HOST=unix:///run/user/$(id -u)/docker.sock
```

Add this line to your `~/.bashrc` or `~/.zshrc` to make it permanent.

> **Dependencies**: `uidmap` (Debian/Ubuntu) or `shadow-utils` (CentOS) are installed automatically.

---

## 👤 User Group

The script adds the target user to the `docker` group so Docker commands can be run without `sudo`.

This change takes effect after logging out and back in, or by running:

```bash
newgrp docker
```

---

## 🛠️ Requirements

- A supported Linux distribution (see above)
- `sudo` privileges
- Internet access (to fetch packages and Docker repos)
- `curl` (used for GPG key and Compose binary download)

---

## ⚠️ Known Limitations

- CentOS support is restricted to **version 9 only**
- Rootless mode installation relies on `dockerd-rootless-setuptool.sh` being available after the Docker install
- Amazon Linux install uses `amazon-linux-extras` and does **not** support version pinning via `--version`

---

## 📄 License

MIT — free to use, modify, and distribute.