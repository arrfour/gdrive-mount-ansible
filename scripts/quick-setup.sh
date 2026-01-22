#!/bin/bash
# Quick setup script for Google Drive Smart Sync
# This is a convenience wrapper around the Ansible playbook.
#
# Usage:
#   ./scripts/quick-setup.sh              # Interactive setup
#   ./scripts/quick-setup.sh --local      # Local only
#   ./scripts/quick-setup.sh --help       # Show help

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_header() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║       Google Drive Smart Sync - Quick Setup                  ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

print_usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --local       Install on localhost only"
    echo "  --host HOST   Install on specific host"
    echo "  --token       Use token-based OAuth (for headless servers)"
    echo "  --check       Dry run (don't make changes)"
    echo "  --verbose     Verbose output"
    echo "  --help        Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0                        # Interactive setup"
    echo "  $0 --local                # Install on localhost"
    echo "  $0 --host myserver        # Install on 'myserver'"
    echo "  $0 --local --token        # Local install with token auth"
}

check_requirements() {
    echo -e "${YELLOW}Checking requirements...${NC}"
    
    # Check Python
    if ! command -v python3 &> /dev/null; then
        echo -e "${RED}Error: Python 3 is required${NC}"
        exit 1
    fi
    echo -e "  ${GREEN}✓${NC} Python 3 found"
    
    # Check Ansible
    if ! command -v ansible-playbook &> /dev/null; then
        echo -e "${YELLOW}  Ansible not found. Installing...${NC}"
        pip install --user ansible
    fi
    echo -e "  ${GREEN}✓${NC} Ansible found"
    
    # Check project directory
    if [[ ! -f "$PROJECT_DIR/main.yml" ]]; then
        echo -e "${RED}Error: main.yml not found in $PROJECT_DIR${NC}"
        exit 1
    fi
    echo -e "  ${GREEN}✓${NC} Playbook found"
    
    echo ""
}

# Parse arguments
EXTRA_ARGS=""
LIMIT=""
while [[ $# -gt 0 ]]; do
    case $1 in
        --local)
            LIMIT="localhost"
            shift
            ;;
        --host)
            LIMIT="$2"
            shift 2
            ;;
        --token)
            EXTRA_ARGS="$EXTRA_ARGS -e oauth_method=token"
            shift
            ;;
        --check)
            EXTRA_ARGS="$EXTRA_ARGS --check"
            shift
            ;;
        --verbose|-v)
            EXTRA_ARGS="$EXTRA_ARGS -v"
            shift
            ;;
        --help|-h)
            print_usage
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            print_usage
            exit 1
            ;;
    esac
done

# Main
print_header
check_requirements

# Build command
CMD="ansible-playbook $PROJECT_DIR/main.yml"
if [[ -n "$LIMIT" ]]; then
    CMD="$CMD -l $LIMIT"
fi
CMD="$CMD $EXTRA_ARGS"

echo -e "${YELLOW}Running: $CMD${NC}"
echo ""

# Execute
cd "$PROJECT_DIR"
eval "$CMD"

echo ""
echo -e "${GREEN}Setup complete!${NC}"
echo ""
echo "Next steps:"
echo "  - Check status: systemctl --user status rclone-gdrive"
echo "  - View files:   ls ~/GoogleDrive"
echo "  - View logs:    journalctl --user -u rclone-gdrive -f"
