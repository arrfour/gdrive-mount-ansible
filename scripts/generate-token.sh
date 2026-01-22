#!/bin/bash
# Generate OAuth token for headless servers
#
# Run this on a machine with a browser, then copy the token
# to use with the Ansible playbook.
#
# Usage:
#   ./scripts/generate-token.sh

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_header() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║       Google Drive OAuth Token Generator                     ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

check_rclone() {
    if ! command -v rclone &> /dev/null; then
        echo -e "${YELLOW}rclone not found. Attempting to install...${NC}"
        
        # Try to install rclone
        if command -v curl &> /dev/null; then
            curl https://rclone.org/install.sh | sudo bash
        elif command -v wget &> /dev/null; then
            wget -qO- https://rclone.org/install.sh | sudo bash
        else
            echo -e "${RED}Error: Please install rclone first${NC}"
            echo "  curl https://rclone.org/install.sh | sudo bash"
            exit 1
        fi
    fi
    
    echo -e "${GREEN}✓ rclone found: $(rclone version | head -1)${NC}"
}

generate_token() {
    echo ""
    echo -e "${YELLOW}Generating OAuth token...${NC}"
    echo ""
    echo "A browser window will open for Google authorization."
    echo "After authorizing, the token will be displayed here."
    echo ""
    echo "Press Enter to continue..."
    read
    
    # Run rclone authorize
    TOKEN_OUTPUT=$(rclone authorize "drive" 2>&1)
    
    # Extract the token
    TOKEN=$(echo "$TOKEN_OUTPUT" | grep -o '{.*}' | tail -1)
    
    if [[ -n "$TOKEN" ]]; then
        echo ""
        echo -e "${GREEN}═══════════════════════════════════════════════════════════════${NC}"
        echo -e "${GREEN}Token generated successfully!${NC}"
        echo -e "${GREEN}═══════════════════════════════════════════════════════════════${NC}"
        echo ""
        echo "Copy the token below (entire JSON object):"
        echo ""
        echo -e "${YELLOW}$TOKEN${NC}"
        echo ""
        echo -e "${GREEN}═══════════════════════════════════════════════════════════════${NC}"
        echo ""
        echo "To use this token with the Ansible playbook:"
        echo ""
        echo "  ansible-playbook main.yml -e \"oauth_method=token\" \\"
        echo "    -e \"oauth_token='$TOKEN'\""
        echo ""
        echo "Or paste it when prompted during playbook execution."
        echo ""
        
        # Optionally save to file
        echo "Would you like to save the token to a file? (y/n)"
        read -r SAVE_TOKEN
        if [[ "$SAVE_TOKEN" == "y" || "$SAVE_TOKEN" == "Y" ]]; then
            TOKEN_FILE="$HOME/.gdrive-token.json"
            echo "$TOKEN" > "$TOKEN_FILE"
            chmod 600 "$TOKEN_FILE"
            echo -e "${GREEN}Token saved to: $TOKEN_FILE${NC}"
        fi
    else
        echo -e "${RED}Failed to generate token${NC}"
        echo "Output:"
        echo "$TOKEN_OUTPUT"
        exit 1
    fi
}

# Main
print_header
check_rclone
generate_token
