# Google Drive Smart Sync - Ansible Playbook

Automated setup of Google Drive smart sync mount on Linux systems using rclone and systemd.

## Features

- **Smart Sync**: Files appear instantly but only download when accessed (like iCloud Drive)
- **Multi-Distro Support**: Debian/Ubuntu, RHEL/CentOS/Fedora, Arch/CachyOS, Alpine, openSUSE
- **Multiple OAuth Methods**: Interactive browser, token paste, or automated server
- **Persistent Mount**: Survives reboots via systemd user service
- **Safe Deletion**: Deleted files go to Google Drive trash (recoverable)
- **Idempotent**: Safe to run multiple times
- **Vault Support**: Optional encryption for OAuth tokens

## Quick Start

```bash
# 1. Clone the repository
git clone https://github.com/YOUR_USERNAME/gdrive-mount-ansible.git
cd gdrive-mount-ansible

# 2. Install Ansible (if not already installed)
pip install -r requirements.txt

# 3. Run the playbook (interactive mode)
ansible-playbook main.yml
```

## Requirements

- Python 3.8+
- Ansible 2.14+
- Linux system with systemd
- FUSE3 support
- Internet connection for OAuth

## Supported Distributions

| Distribution | Package Manager | Status |
|--------------|-----------------|--------|
| Debian 11+/Ubuntu 20.04+ | apt | Fully Supported |
| RHEL 8+/CentOS Stream 8+ | dnf | Fully Supported |
| Fedora 38+ / Atomic / Silverblue / Bazzite | dnf/rpm-ostree | Fully Supported |
| Arch Linux/CachyOS | pacman | Fully Supported |
| Alpine 3.18+ | apk | Supported |
| openSUSE Leap 15.5+ | zypper | Supported |

### Atomic / Immutable Distros (Silverblue, Bazzite, etc.)
This playbook automatically handles the nuances of atomic distributions including:
- Identifies read-only filesystem constraints.
- Installs the `rclone` binary to `~/.local/bin/` if `/usr/bin` is not writable.
- Configures systemd user services to reliably locate the `rclone` binary regardless of install path.

## Usage Modes

### Interactive Setup (Recommended for First Time)
```bash
ansible-playbook main.yml
```

### Non-Interactive with Variables
```bash
ansible-playbook main.yml \
  -e "oauth_method=browser" \
  -e "gdrive_mount_point=~/GoogleDrive" \
  -e "gdrive_cache_max_size=100G"
```

### Specific Hosts
```bash
# Run on specific host
ansible-playbook main.yml -l myserver

# Run on localhost only
ansible-playbook main.yml -l localhost
```

### Secondary Playbooks
```bash
# Update existing installation
ansible-playbook playbooks/update.yml

# Change OAuth method/re-authenticate
ansible-playbook playbooks/change-oauth.yml

# Troubleshoot issues
ansible-playbook playbooks/troubleshoot.yml

# Verify installation
ansible-playbook playbooks/verify.yml

# Remove installation
ansible-playbook playbooks/teardown.yml
```

## Configuration

### Default Values (group_vars/all.yml)

| Variable | Default | Description |
|----------|---------|-------------|
| `gdrive_mount_point` | `~/GoogleDrive` | Mount location |
| `gdrive_cache_max_size` | `100G` | Maximum cache size |
| `gdrive_cache_max_age` | `720h` | Cache retention (30 days) |
| `gdrive_read_ahead` | `128M` | Streaming buffer |
| `gdrive_use_trash` | `true` | Safe deletion enabled |
| `oauth_method` | (prompted) | browser, token, or server |

### Per-Host Configuration (host_vars/)

Create `host_vars/<hostname>.yml` for host-specific settings:

```yaml
gdrive_mount_point: /data/gdrive
gdrive_cache_max_size: 50G
oauth_token: !vault |
  $ANSIBLE_VAULT;1.1;AES256
  ...encrypted token...
```

## OAuth Methods

### Method 1: Interactive Browser (Recommended)
- Opens browser for Google authorization
- Best for first-time setup
- Requires display/browser access

### Method 2: Token Paste
- Generate token on another machine with `rclone authorize`
- Paste token when prompted
- Best for headless servers

### Method 3: Automated Server (Advanced)
- Runs local OAuth server
- Best for CI/CD pipelines
- Requires additional configuration

## File Structure

```
gdrive-mount-ansible/
├── README.md              # This file
├── INSTALL.md             # Detailed installation guide
├── ARCHITECTURE.md        # Technical architecture
├── SECURITY.md            # Security considerations
├── ansible.cfg            # Ansible configuration
├── requirements.txt       # Python dependencies
├── main.yml               # Main entry point
├── inventory/             # Host inventory
├── group_vars/            # Global variables
├── host_vars/             # Per-host variables
├── roles/                 # Ansible roles
│   ├── common/            # OS detection
│   ├── gdrive_dependencies/  # Install rclone/FUSE
│   ├── gdrive_oauth/      # OAuth handling
│   ├── gdrive_config/     # rclone configuration
│   ├── gdrive_mount/      # Systemd service
│   ├── gdrive_verify/     # Verification tests
│   └── gdrive_docs/       # Documentation generation
├── playbooks/             # Secondary playbooks
├── scripts/               # Helper scripts
└── tests/                 # Test playbooks
```

## After Installation

Your Google Drive will be accessible at the configured mount point (default: `~/GoogleDrive`).

### Common Commands

```bash
# Check mount status
systemctl --user status rclone-gdrive

# View mounted files
ls ~/GoogleDrive

# Check cache usage
du -sh ~/.cache/rclone/

# Restart mount
systemctl --user restart rclone-gdrive

# View logs
journalctl --user -u rclone-gdrive -f
```

## Troubleshooting

See [TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) for common issues and solutions.

Quick fixes:
```bash
# Mount not working? Check FUSE
ls -la /dev/fuse

# Permission denied? Check user groups
groups | grep -E "(fuse|disk)"

# Systemd issues? Enable lingering
loginctl enable-linger $USER
```

## Security

- OAuth tokens stored in `~/.config/rclone/rclone.conf` (chmod 600)
- Optional Ansible Vault encryption for tokens
- Safe deletion enabled by default (files go to trash)
- No root access required (user-level systemd service)

See [SECURITY.md](SECURITY.md) for detailed security information.

## Contributing

Contributions welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) first.

## License

MIT License - see [LICENSE](LICENSE) for details.

## Acknowledgments

- [rclone](https://rclone.org/) - The Swiss army knife of cloud storage
- [Google Drive API](https://developers.google.com/drive)
- [systemd](https://systemd.io/) - System and service manager
