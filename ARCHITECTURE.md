# Architecture

Technical architecture documentation for Google Drive Smart Sync Ansible Playbook.

## Overview

This playbook automates the setup of a Google Drive smart sync mount using rclone, FUSE3, and systemd. The architecture is designed for:

- **Idempotency**: Safe to run multiple times
- **Modularity**: Separate roles for each concern
- **Flexibility**: Multiple OAuth methods and configuration options
- **Portability**: Support for multiple Linux distributions

## System Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        User Space                                │
│  ┌─────────────┐    ┌──────────────┐    ┌───────────────────┐   │
│  │ Applications│───▶│ ~/GoogleDrive│───▶│ rclone (FUSE)     │   │
│  │ (ls, cp...) │    │ (mount point)│    │ VFS Cache Layer   │   │
│  └─────────────┘    └──────────────┘    └─────────┬─────────┘   │
│                                                    │             │
│  ┌─────────────────────────────────────────────────┼───────────┐ │
│  │ systemd user service                            │           │ │
│  │ rclone-gdrive.service                           │           │ │
│  │ - Auto-start on login                           │           │ │
│  │ - Restart on failure                            │           │ │
│  │ - Managed via systemctl --user                  │           │ │
│  └─────────────────────────────────────────────────┼───────────┘ │
└────────────────────────────────────────────────────┼─────────────┘
                                                     │ HTTPS
┌────────────────────────────────────────────────────▼─────────────┐
│                     Kernel Space                                  │
│  ┌─────────────┐                                                  │
│  │ FUSE3       │ ◀── /dev/fuse                                   │
│  │ (fusermount3│                                                  │
│  └─────────────┘                                                  │
└──────────────────────────────────────────────────────────────────┘
                                                     │
                                                     ▼
┌──────────────────────────────────────────────────────────────────┐
│                    Google Drive API                               │
│  - OAuth 2.0 authentication                                       │
│  - File metadata queries                                          │
│  - Content streaming                                              │
│  - Trash management                                               │
└──────────────────────────────────────────────────────────────────┘
```

## Role Architecture

```
main.yml
    │
    ▼
┌───────────────────────────────────────────────────────────────┐
│                         ROLES                                  │
├───────────────────────────────────────────────────────────────┤
│                                                                │
│  ┌─────────┐   ┌──────────────────┐   ┌──────────────┐        │
│  │ common  │──▶│ gdrive_dependencies│──▶│ gdrive_oauth │        │
│  │         │   │                  │   │              │        │
│  │ - OS    │   │ - Install rclone│   │ - Browser    │        │
│  │   detect│   │ - Install FUSE3 │   │ - Token      │        │
│  │ - Checks│   │ - Distro-aware  │   │ - Server     │        │
│  └─────────┘   └──────────────────┘   └──────┬───────┘        │
│                                               │                │
│                                               ▼                │
│  ┌─────────────┐   ┌─────────────┐   ┌──────────────┐         │
│  │ gdrive_docs │◀──│gdrive_verify│◀──│ gdrive_mount │         │
│  │             │   │             │   │              │         │
│  │ - Generate  │   │ - Test mount│   │ - Create     │         │
│  │   docs      │   │ - File ops  │   │   service    │         │
│  │ - Summary   │   │ - Validate  │   │ - Start      │         │
│  └─────────────┘   └─────────────┘   └──────────────┘         │
│                                               ▲                │
│                                               │                │
│                                      ┌──────────────┐         │
│                                      │ gdrive_config│         │
│                                      │              │         │
│                                      │ - rclone.conf│         │
│                                      │ - Validate   │         │
│                                      └──────────────┘         │
│                                                                │
└───────────────────────────────────────────────────────────────┘
```

## Execution Flow

### Primary Setup Flow

```
START
  │
  ▼
┌─────────────────────────────────────┐
│ 1. COMMON ROLE                      │
│    - Detect OS family and version   │
│    - Check systemd availability     │
│    - Validate FUSE support          │
│    - Set distribution facts         │
└─────────────────┬───────────────────┘
                  │
                  ▼
┌─────────────────────────────────────┐
│ 2. DEPENDENCIES ROLE                │
│    - Select package manager         │
│    - Install FUSE3 (if missing)     │
│    - Install rclone:                │
│      ├─ Try distro package first    │
│      └─ Fallback to binary install  │
│    - Verify installations           │
└─────────────────┬───────────────────┘
                  │
                  ▼
┌─────────────────────────────────────┐
│ 3. OAUTH ROLE                       │
│    - Check existing valid token     │
│    - If no token, prompt for method:│
│      ├─ Browser: Open auth URL      │
│      ├─ Token: Prompt for paste     │
│      └─ Server: Start OAuth server  │
│    - Validate token with API        │
│    - Store token securely           │
└─────────────────┬───────────────────┘
                  │
                  ▼
┌─────────────────────────────────────┐
│ 4. CONFIG ROLE                      │
│    - Create ~/.config/rclone dir    │
│    - Generate rclone.conf           │
│    - Set permissions (600)          │
│    - Validate configuration         │
└─────────────────┬───────────────────┘
                  │
                  ▼
┌─────────────────────────────────────┐
│ 5. MOUNT ROLE                       │
│    - Create mount point directory   │
│    - Create mount script            │
│    - Create systemd service file    │
│    - Enable and start service       │
│    - Enable user lingering          │
└─────────────────┬───────────────────┘
                  │
                  ▼
┌─────────────────────────────────────┐
│ 6. VERIFY ROLE                      │
│    - Check service status           │
│    - Verify mount is accessible     │
│    - Test file listing              │
│    - Validate safe deletion         │
│    - Report results                 │
└─────────────────┬───────────────────┘
                  │
                  ▼
┌─────────────────────────────────────┐
│ 7. DOCS ROLE                        │
│    - Generate deployment summary    │
│    - Create command reference       │
│    - Write troubleshooting guide    │
│    - Save to ~/gdrive-docs/         │
└─────────────────┬───────────────────┘
                  │
                  ▼
                 END
```

## Variable Resolution Order

Ansible variables are resolved in this order (later overrides earlier):

```
1. Role defaults (roles/*/defaults/main.yml)
        │
        ▼
2. Group vars (group_vars/all.yml)
        │
        ▼
3. Host vars (host_vars/<hostname>.yml)
        │
        ▼
4. Play vars (in playbook)
        │
        ▼
5. Command-line vars (-e "var=value")
        │
        ▼
6. Interactive prompts (vars_prompt)
```

## File Locations

### On Control Machine

```
gdrive-mount-ansible/
├── ansible.cfg              # Ansible configuration
├── main.yml                 # Entry point playbook
├── inventory/hosts.yml      # Host inventory
├── group_vars/all.yml       # Global defaults
├── host_vars/<host>.yml     # Per-host overrides
└── roles/                   # All role definitions
```

### On Target Machine

```
~/.config/
├── rclone/
│   └── rclone.conf          # rclone configuration (chmod 600)
└── systemd/user/
    └── rclone-gdrive.service  # systemd user service

~/.local/bin/
└── rclone-mount.sh          # Mount wrapper script

~/.cache/rclone/
└── vfs/                     # VFS cache directory

~/GoogleDrive/               # Mount point (configurable)

~/gdrive-docs/               # Generated documentation
├── SETUP_SUMMARY.md
├── COMMANDS_REFERENCE.md
└── TROUBLESHOOTING.md
```

## Security Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     Security Layers                              │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │ Layer 1: OAuth 2.0                                         │ │
│  │ - Tokens issued by Google                                  │ │
│  │ - Scoped to Drive access only                              │ │
│  │ - Refresh tokens for persistence                           │ │
│  └────────────────────────────────────────────────────────────┘ │
│                                                                  │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │ Layer 2: File Permissions                                  │ │
│  │ - rclone.conf: chmod 600 (user only)                       │ │
│  │ - Owned by target user (not root)                          │ │
│  └────────────────────────────────────────────────────────────┘ │
│                                                                  │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │ Layer 3: Ansible Vault (Optional)                          │ │
│  │ - Encrypt tokens in host_vars                              │ │
│  │ - AES-256 encryption                                       │ │
│  │ - Password required at runtime                             │ │
│  └────────────────────────────────────────────────────────────┘ │
│                                                                  │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │ Layer 4: User-Level Services                               │ │
│  │ - No root/sudo for runtime                                 │ │
│  │ - systemd user session isolation                           │ │
│  │ - User-owned mount point                                   │ │
│  └────────────────────────────────────────────────────────────┘ │
│                                                                  │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │ Layer 5: Safe Deletion                                     │ │
│  │ - --drive-use-trash=true                                   │ │
│  │ - Deleted files recoverable from Google Drive trash        │ │
│  │ - 30-day trash retention by Google                         │ │
│  └────────────────────────────────────────────────────────────┘ │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

## Distribution Support Matrix

```
┌─────────────────┬─────────────┬─────────────┬─────────────────┐
│ Distribution    │ Package Mgr │ rclone Pkg  │ FUSE3 Package   │
├─────────────────┼─────────────┼─────────────┼─────────────────┤
│ Debian 11+      │ apt         │ rclone      │ fuse3           │
│ Ubuntu 20.04+   │ apt         │ rclone      │ fuse3           │
│ RHEL 8+         │ dnf         │ rclone*     │ fuse3           │
│ CentOS Stream 8+│ dnf         │ rclone*     │ fuse3           │
│ Fedora 38+      │ dnf         │ rclone      │ fuse3           │
│ Arch Linux      │ pacman      │ rclone      │ fuse3           │
│ CachyOS         │ pacman      │ rclone      │ fuse3           │
│ Alpine 3.18+    │ apk         │ rclone      │ fuse3           │
│ openSUSE Leap   │ zypper      │ rclone      │ fuse3           │
└─────────────────┴─────────────┴─────────────┴─────────────────┘

* RHEL/CentOS may require EPEL repository for rclone package
  Fallback: Binary installation from rclone.org
```

## Caching Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    VFS Cache System                              │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  Mode: --vfs-cache-mode writes                                  │
│                                                                  │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ Read Operations                                          │    │
│  │ - Metadata: Cached locally (dir listings)                │    │
│  │ - Content: Streamed on-demand (not cached locally)       │    │
│  │ - Read-ahead: 128MB buffer for streaming                 │    │
│  └─────────────────────────────────────────────────────────┘    │
│                                                                  │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ Write Operations                                         │    │
│  │ - Files cached locally during write                      │    │
│  │ - Uploaded to Google Drive on close                      │    │
│  │ - Cache retained for subsequent reads                    │    │
│  └─────────────────────────────────────────────────────────┘    │
│                                                                  │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │ Cache Limits                                             │    │
│  │ - Max size: 100GB (configurable)                         │    │
│  │ - Max age: 30 days (720h, configurable)                  │    │
│  │ - Location: ~/.cache/rclone/vfs/                         │    │
│  └─────────────────────────────────────────────────────────┘    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

## Error Handling Strategy

```
┌─────────────────────────────────────────────────────────────────┐
│                    Error Handling Flow                           │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  Each task includes:                                             │
│                                                                  │
│  1. Pre-flight checks                                           │
│     - Validate prerequisites                                     │
│     - Check for existing state                                   │
│                                                                  │
│  2. Execution with:                                              │
│     - register: result                                          │
│     - failed_when: specific conditions                          │
│     - changed_when: specific conditions                         │
│                                                                  │
│  3. Verification                                                 │
│     - Confirm expected state                                     │
│     - Test functionality                                         │
│                                                                  │
│  4. Recovery (when applicable)                                   │
│     - block/rescue patterns                                      │
│     - Fallback options                                           │
│     - Clear error messages                                       │
│                                                                  │
│  Example Pattern:                                                │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │ - block:                                                  │   │
│  │     - name: Try distro package                           │   │
│  │       package: name=rclone                               │   │
│  │   rescue:                                                 │   │
│  │     - name: Fallback to binary                           │   │
│  │       get_url: url=https://rclone.org/...                │   │
│  │   always:                                                 │   │
│  │     - name: Verify installation                          │   │
│  │       command: rclone version                            │   │
│  └──────────────────────────────────────────────────────────┘   │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

## Idempotency Design

All tasks are designed to be idempotent:

| Task | Idempotency Strategy |
|------|---------------------|
| Package install | `state: present` (no reinstall) |
| Directory creation | `state: directory` (no-op if exists) |
| File creation | `template` with `backup: yes` |
| Service management | `state: started, enabled: yes` |
| OAuth token | Skip if valid token exists |
| Mount point | Check if mounted before creating |

## Future Architecture Considerations

### Planned Enhancements

1. **Multi-Mount Support**
   - Multiple Google accounts
   - Different mount points per account
   - Separate services per mount

2. **macOS Support**
   - launchd instead of systemd
   - Homebrew for packages
   - macFUSE instead of FUSE3

3. **WSL2 Support**
   - systemd compatibility layer
   - Windows credential integration
   - Path translation

4. **Multi-User Support**
   - System-level service option
   - Per-user configuration
   - Shared mount option
