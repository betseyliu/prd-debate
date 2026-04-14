#!/usr/bin/env bash
set -euo pipefail

# ─────────────────────────────────────────────
# prd-debate installer
# Installs the debate skill into Claude Code
# via symbolic link.
# ─────────────────────────────────────────────

SKILL_NAME="debate"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

usage() {
  cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Install / uninstall the debate skill for Claude Code.

Options:
  -g, --global      Install globally (~/.claude/skills/$SKILL_NAME)
                    Default: project-level (.claude/skills/$SKILL_NAME)
  --uninstall       Remove the installed skill (symlink only)
  -h, --help        Show this help message

Examples:
  # Project-level install (run inside your project)
  ./install.sh

  # Global install
  ./install.sh --global

  # Uninstall
  ./install.sh --uninstall
  ./install.sh --uninstall --global
EOF
}

GLOBAL=false
UNINSTALL=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    -g|--global)  GLOBAL=true; shift ;;
    --uninstall)  UNINSTALL=true; shift ;;
    -h|--help)    usage; exit 0 ;;
    *)            echo "Unknown option: $1"; usage; exit 1 ;;
  esac
done

if $GLOBAL; then
  TARGET_DIR="$HOME/.claude/skills/$SKILL_NAME"
else
  TARGET_DIR="$(pwd)/.claude/skills/$SKILL_NAME"
fi

if $UNINSTALL; then
  if [ -L "$TARGET_DIR" ]; then
    rm "$TARGET_DIR"
    echo "Uninstalled: removed symlink $TARGET_DIR"
  elif [ -d "$TARGET_DIR" ]; then
    echo "Warning: $TARGET_DIR is a directory (not a symlink). Remove it manually if needed."
    exit 1
  else
    echo "Nothing to uninstall: $TARGET_DIR does not exist."
  fi
  exit 0
fi

# Create parent directory if needed
mkdir -p "$(dirname "$TARGET_DIR")"

# Remove existing link/directory
if [ -L "$TARGET_DIR" ]; then
  rm "$TARGET_DIR"
elif [ -d "$TARGET_DIR" ]; then
  echo "Warning: $TARGET_DIR already exists as a directory."
  echo "Remove it first or use --uninstall."
  exit 1
fi

ln -s "$SCRIPT_DIR" "$TARGET_DIR"

echo "Installed $SKILL_NAME skill:"
echo "  $TARGET_DIR -> $SCRIPT_DIR"
echo ""
if $GLOBAL; then
  echo "The skill is now available globally in Claude Code."
else
  echo "The skill is now available in this project."
fi
echo "Use '/debate' or describe your PRD needs to trigger it."
