# Installation Guide

Complete installation guide for Google Drive Smart Sync Ansible Playbook.

## Prerequisites

### Control Machine (Where Ansible Runs)

1. **Python 3.8+**
   ```bash
   python3 --version
   ```

2. **Ansible 2.14+**
   ```bash
   # Install via pip (recommended)
   pip install ansible

   # Or via package manager
   # Debian/Ubuntu
   sudo apt install ansible

   # Fedora
   sudo dnf install ansible

   # Arch
   sudo pacman -S ansible
   ```

3. **SSH Access** (for remote hosts)
   ```bash
   # Test SSH connection
   ssh user@remote-host
   ```

### Target Machine(s) (Where Mount is Created)

1. **Linux with systemd**
   ```bash
   systemctl --version
   ```

2. **FUSE3 Support**
   ```bash
   # Check if FUSE is available
   ls -la /dev/fuse
   ```

3. **Internet Connection** (for OAuth and Google Drive access)

## Installation Steps

### Step 1: Clone Repository

```bash
git clone https://github.com/yourusername/gdrive-mount-ansible.git
cd gdrive-mount-ansible
```

### Step 2: Install Python Dependencies

```bash
# Create virtual environment (recommended)
python3 -m venv venv
source venv/bin/activate

# Install dependencies
pip install -r requirements.txt
```

### Step 3: Configure Inventory

Edit `inventory/hosts.yml` to add your target hosts:

```yaml
all:
  hosts:
    localhost:
      ansible_connection: local
    
    # Add remote hosts
    myserver:
      ansible_host: 192.168.1.100
      ansible_user: myuser
```

### Step 4: Run the Playbook

```bash
# Interactive mode (recommended for first time)
ansible-playbook main.yml

# Or specify host
ansible-playbook main.yml -l localhost
```

### Step 5: Complete OAuth

Follow the prompts to authorize Google Drive access:

1. **Browser Method**: A URL will be displayed. Open it in your browser and authorize.
2. **Token Method**: Run `rclone authorize drive` on a machine with a browser, then paste the token.

### Step 6: Verify Installation

```bash
# Check mount status
systemctl --user status rclone-gdrive

# List files
ls ~/GoogleDrive
```

## Installation Options

### Local Installation Only

```bash
ansible-playbook main.yml -l localhost
```

### Remote Installation via SSH

```bash
# Single host
ansible-playbook main.yml -l myserver

# Multiple hosts
ansible-playbook main.yml -l "server1,server2"

# All hosts
ansible-playbook main.yml
```

### Non-Interactive Installation

```bash
ansible-playbook main.yml \
  -e "oauth_method=token" \
  -e "oauth_token='paste-your-token-here'" \
  -e "gdrive_mount_point=~/GoogleDrive" \
  -e "gdrive_cache_max_size=100G" \
  -e "gdrive_cache_max_age=720h"
```

### With Ansible Vault (Encrypted Token)

```bash
# Create encrypted variables file
ansible-vault create host_vars/myhost.yml

# Add your token
oauth_token: "your-oauth-token-here"

# Run with vault
ansible-playbook main.yml --ask-vault-pass
```

## Post-Installation

### Enable User Lingering (Recommended)

Allows systemd user services to run without active login:

```bash
loginctl enable-linger $USER
```

### Verify Mount Persistence

```bash
# Reboot and check
sudo reboot

# After reboot
systemctl --user status rclone-gdrive
ls ~/GoogleDrive
```

### Configure Firewall (If Needed)

rclone uses HTTPS (port 443) for Google Drive access. This is typically allowed by default.

## Updating

```bash
# Pull latest changes
cd gdrive-mount-ansible
git pull

# Run update playbook
ansible-playbook playbooks/update.yml
```

## Uninstalling

```bash
# Remove installation (keeps files in Google Drive)
ansible-playbook playbooks/teardown.yml

# Or manually:
systemctl --user stop rclone-gdrive
systemctl --user disable rclone-gdrive
rm ~/.config/systemd/user/rclone-gdrive.service
rm ~/.local/bin/rclone-mount.sh
rm -rf ~/.config/rclone
fusermount3 -u ~/GoogleDrive
rmdir ~/GoogleDrive
```

## Troubleshooting Installation

### Ansible Not Found

```bash
# Install via pip
pip install ansible

# Or add to PATH
export PATH="$HOME/.local/bin:$PATH"
```

### SSH Connection Failed

```bash
# Test connection
ssh -v user@host

# Check SSH key
ssh-add -l

# Copy SSH key
ssh-copy-id user@host
```

### Permission Denied

```bash
# Check sudo access (only needed for package installation)
sudo -v

# Check FUSE permissions
ls -la /dev/fuse
# Should show: crw-rw-rw- or user in fuse group
```

### FUSE Not Available

```bash
# Install FUSE3
# Debian/Ubuntu
sudo apt install fuse3

# Fedora/RHEL
sudo dnf install fuse3

# Arch
sudo pacman -S fuse3
```

### systemd User Session Not Working

```bash
# Enable lingering
loginctl enable-linger $USER

# Check XDG_RUNTIME_DIR
echo $XDG_RUNTIME_DIR
# Should be /run/user/$(id -u)

# If empty, set it
export XDG_RUNTIME_DIR=/run/user/$(id -u)
```

## Next Steps

After successful installation:

1. Read [USAGE.md](docs/USAGE.md) for daily usage tips
2. Review [SECURITY.md](SECURITY.md) for security best practices
3. Check [TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) for common issues
