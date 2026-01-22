# Security Guide

Security considerations and best practices for Google Drive Smart Sync Ansible Playbook.

## Overview

This playbook handles sensitive OAuth tokens that grant access to your Google Drive. This document outlines the security measures in place and best practices for secure deployment.

## Security Model

### What This Playbook Does

1. **Acquires OAuth 2.0 tokens** from Google via user authorization
2. **Stores tokens** in rclone configuration file
3. **Creates user-level services** (no root access at runtime)
4. **Mounts Google Drive** via FUSE in user space

### What This Playbook Does NOT Do

1. Does NOT run as root (except for package installation)
2. Does NOT store credentials in world-readable locations
3. Does NOT transmit credentials over unencrypted channels
4. Does NOT permanently delete files (trash by default)

## Credential Security

### OAuth Token Storage

Tokens are stored in `~/.config/rclone/rclone.conf`:

```
Location: ~/.config/rclone/rclone.conf
Permissions: 600 (rw-------)
Owner: Target user (not root)
Contents: OAuth refresh token, access token
```

The playbook automatically sets secure permissions:

```yaml
- name: Secure rclone config
  file:
    path: ~/.config/rclone/rclone.conf
    mode: '0600'
```

### Token Scope

The OAuth token is scoped to Google Drive access only:

```
Scope: https://www.googleapis.com/auth/drive
Access: Full read/write to user's Google Drive
```

**Note**: This grants full Drive access. If you need restricted access, consider using a service account with limited permissions.

### Token Lifecycle

| Token Type | Lifetime | Storage |
|------------|----------|---------|
| Access Token | 1 hour | Memory only |
| Refresh Token | Indefinite* | rclone.conf |

*Refresh tokens can be revoked by user or Google

## Ansible Vault Integration

For enhanced security, use Ansible Vault to encrypt tokens:

### Creating Encrypted Variables

```bash
# Create encrypted host vars
ansible-vault create host_vars/myserver.yml

# Add token
oauth_token: "your-oauth-token-here"
gdrive_refresh_token: "your-refresh-token-here"
```

### Using Encrypted Variables

```bash
# Run with vault password prompt
ansible-playbook main.yml --ask-vault-pass

# Or use password file
ansible-playbook main.yml --vault-password-file ~/.vault_pass
```

### Vault Password Security

**WARNING**: If you use a vault password file:

```bash
# Secure the password file
chmod 600 ~/.vault_pass

# Consider using environment variable
export ANSIBLE_VAULT_PASSWORD_FILE=~/.vault_pass

# Or use vault-id for multiple vaults
ansible-playbook main.yml --vault-id prod@~/.vault_pass_prod
```

**Best Practice**: Do NOT commit vault password files to version control.

## SSH Security (Remote Deployment)

When deploying to remote hosts:

### SSH Key Authentication

```bash
# Use SSH keys (not passwords)
ssh-keygen -t ed25519 -C "ansible-gdrive"

# Copy to target
ssh-copy-id -i ~/.ssh/ansible_ed25519 user@host
```

### SSH Agent Forwarding

```bash
# Add key to agent
ssh-add ~/.ssh/ansible_ed25519

# ansible.cfg already enables agent forwarding
```

### Inventory Security

```yaml
# inventory/hosts.yml - DO NOT commit sensitive data
all:
  hosts:
    myserver:
      ansible_host: 192.168.1.100
      ansible_user: myuser
      # DO NOT put passwords here
      # Use SSH keys or vault
```

## File System Security

### Mount Point Permissions

```
~/GoogleDrive/
├── Permissions: 755 (rwxr-xr-x) directory
├── Owner: Target user
└── Files inherit Google Drive permissions
```

### Cache Directory

```
~/.cache/rclone/
├── Permissions: 700 (rwx------)
├── Contains: Cached file contents
└── Sensitive: Yes (local copies of Drive files)
```

**Recommendation**: Ensure full-disk encryption on machines with cache.

## Runtime Security

### User-Level Service

The rclone service runs as your user, not root:

```bash
# Check service user
systemctl --user status rclone-gdrive

# Shows: Active: active (running)
# Running as your user, not root
```

### FUSE Security

FUSE mounts are user-specific by default:

```bash
# Only mount owner can access
ls ~/GoogleDrive  # Works for owner
sudo ls /home/user/GoogleDrive  # May fail (FUSE restriction)
```

To allow other users (if needed):

```ini
# /etc/fuse.conf
user_allow_other

# Mount option
--allow-other
```

**Warning**: `allow-other` reduces isolation. Only enable if necessary.

## Network Security

### Traffic Encryption

All Google Drive API traffic uses HTTPS (TLS 1.2+):

```
Client ──── HTTPS ────▶ Google Drive API
       Port 443
       TLS encrypted
```

### Firewall Requirements

Outbound access required:

| Destination | Port | Protocol | Purpose |
|-------------|------|----------|---------|
| googleapis.com | 443 | HTTPS | API access |
| accounts.google.com | 443 | HTTPS | OAuth |
| www.googleapis.com | 443 | HTTPS | Token refresh |

## Audit & Monitoring

### Logging

Service logs available via journald:

```bash
# View logs
journalctl --user -u rclone-gdrive

# Monitor in real-time
journalctl --user -u rclone-gdrive -f
```

### Google Drive Activity

Monitor access in Google Drive:

1. Go to [Google Drive](https://drive.google.com)
2. Click "My Drive" > "Details" (info icon)
3. View "Activity" tab

### Revoking Access

If you suspect token compromise:

```bash
# 1. Stop the service
systemctl --user stop rclone-gdrive

# 2. Remove local config
rm ~/.config/rclone/rclone.conf

# 3. Revoke token in Google
# Visit: https://myaccount.google.com/permissions
# Find "rclone" and click "Remove Access"

# 4. Re-run playbook to generate new token
ansible-playbook main.yml
```

## Safe Deletion

The playbook enables safe deletion by default:

```bash
# rclone mount option
--drive-use-trash=true
```

**Effect**: Deleted files go to Google Drive trash, not permanently deleted.

**Recovery**: Files remain in trash for 30 days.

**To permanently delete**: Empty trash in Google Drive web interface.

## Security Checklist

### Pre-Deployment

- [ ] Review playbook code before running
- [ ] Use SSH key authentication (not passwords)
- [ ] Consider enabling Ansible Vault for tokens
- [ ] Verify target host SSH fingerprints

### Post-Deployment

- [ ] Verify rclone.conf permissions are 600
- [ ] Confirm service runs as user (not root)
- [ ] Test that mount is user-accessible only
- [ ] Enable user lingering for persistence

### Ongoing

- [ ] Regularly check for rclone updates
- [ ] Monitor Google Drive access logs
- [ ] Review connected applications in Google Account
- [ ] Rotate tokens periodically (re-run change-oauth.yml)

## Threat Model

### Threats Addressed

| Threat | Mitigation |
|--------|------------|
| Token theft from config | File permissions 600 |
| Token in transit | HTTPS only |
| Unauthorized mount access | FUSE user isolation |
| Accidental file deletion | Trash enabled by default |
| Token in version control | .gitignore, vault encryption |
| Credential in memory | Limited token lifetime |

### Threats NOT Addressed

| Threat | Recommendation |
|--------|----------------|
| Compromised target host | Use full-disk encryption |
| Root access on target | Limit root access, audit logs |
| Google account compromise | Enable 2FA on Google |
| Physical machine access | Enable full-disk encryption |
| Supply chain attack | Verify rclone checksums |

## Incident Response

### If Token Is Compromised

1. **Immediate**: Revoke token in [Google Account](https://myaccount.google.com/permissions)
2. **Stop service**: `systemctl --user stop rclone-gdrive`
3. **Remove config**: `rm ~/.config/rclone/rclone.conf`
4. **Audit**: Check Google Drive activity for unauthorized access
5. **Re-deploy**: Run playbook with new OAuth flow

### If Machine Is Compromised

1. **Revoke ALL tokens** from Google Account permissions
2. **Change Google password** and enable 2FA
3. **Audit** Google Drive for unauthorized changes
4. **Do NOT re-deploy** to compromised machine

## Reporting Security Issues

If you discover a security vulnerability in this playbook:

1. **Do NOT** open a public issue
2. Email the maintainers directly (see CONTRIBUTING.md)
3. Provide detailed reproduction steps
4. Allow time for a fix before public disclosure
