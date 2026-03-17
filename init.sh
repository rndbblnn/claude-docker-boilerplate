#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Ask for project name
read -rp "Project name: " PROJECT_NAME

if [[ -z "$PROJECT_NAME" ]]; then
    echo "Error: project name cannot be empty"
    exit 1
fi

# Sanitize: lowercase, replace spaces/special chars with hyphens
PROJECT_SLUG=$(echo "$PROJECT_NAME" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/--*/-/g' | sed 's/^-//;s/-$//')

if [[ -z "$PROJECT_SLUG" ]]; then
    echo "Error: project name resulted in an empty slug"
    exit 1
fi

CONTAINER_NAME="${PROJECT_SLUG}"

echo ""
echo "Project:   $PROJECT_NAME"
echo "Container: $CONTAINER_NAME"
echo ""

# Check if container already exists and is running
if docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo "Container '$CONTAINER_NAME' is already running."
    read -rp "Exec into it? [Y/n] " EXEC_CHOICE
    EXEC_CHOICE="${EXEC_CHOICE:-Y}"
    if [[ "$EXEC_CHOICE" =~ ^[Yy] ]]; then
        exec docker exec -it "$CONTAINER_NAME" zsh
    else
        exit 0
    fi
fi

# Check if container exists but is stopped
if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo "Container '$CONTAINER_NAME' exists but is stopped."
    read -rp "Remove and recreate? [Y/n] " REMOVE_CHOICE
    REMOVE_CHOICE="${REMOVE_CHOICE:-Y}"
    if [[ "$REMOVE_CHOICE" =~ ^[Yy] ]]; then
        docker rm "$CONTAINER_NAME"
    else
        exit 0
    fi
fi

# Export for docker compose
export COMPOSE_PROJECT_NAME="$PROJECT_SLUG"
export CONTAINER_NAME="$CONTAINER_NAME"

# Ensure workspace dir exists
mkdir -p ./workspace

# Run docker compose up with project-specific overrides
docker compose \
    -p "$PROJECT_SLUG" \
    -f docker-compose.yml \
    -f <(cat <<EOF
services:
  app:
    container_name: ${CONTAINER_NAME}
    volumes:
      - claude-config-${PROJECT_SLUG}:/home/node/.claude
      - claude-history-${PROJECT_SLUG}:/commandhistory

volumes:
  claude-config-${PROJECT_SLUG}:
  claude-history-${PROJECT_SLUG}:
EOF
) up -d

echo ""
echo "Container '$CONTAINER_NAME' is up."
echo "Workspace: ./workspace"
echo ""

# Update Claude Code to latest version
echo "Updating Claude Code..."
docker exec "$CONTAINER_NAME" npm install -g @anthropic-ai/claude-code@latest

# Initialize firewall inside the container
echo "Initializing firewall..."
docker exec "$CONTAINER_NAME" sudo /usr/local/bin/init-firewall.sh

echo ""
echo "Firewall active."
echo ""

# Exec into the container
exec docker exec -it "$CONTAINER_NAME" zsh
