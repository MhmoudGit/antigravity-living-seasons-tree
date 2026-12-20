#!/usr/bin/env bash
set -euo pipefail

# Install Living Seasons Tree for Antigravity on macOS / Linux and enable 15-minute cron sync.
# Usage: ./install.sh [--no-schedule]

NO_SCHEDULE=0
if [[ "${1:-}" == "--no-schedule" ]]; then
  NO_SCHEDULE=1
fi

TARGET_DIR="$HOME/.gemini/config/plugins/living-seasons-tree"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP_CLONE=""

cleanup() {
  if [[ -n "$TMP_CLONE" && -d "$TMP_CLONE" ]]; then
    rm -rf "$TMP_CLONE"
  fi
}
trap cleanup EXIT

if [[ ! -f "$SCRIPT_DIR/plugin.json" ]]; then
  TMP_CLONE="$(mktemp -d)"
  echo "Downloading Living Seasons Tree from GitHub..."
  git clone --depth 1 "https://github.com/MhmoudGit/antigravity-living-seasons-tree.git" "$TMP_CLONE"
  SCRIPT_DIR="$TMP_CLONE"
fi

echo "Installing plugin to $TARGET_DIR ..."
mkdir -p "$TARGET_DIR"
for item in plugin.json README.md LICENSE themes assets scripts; do
  if [[ -e "$SCRIPT_DIR/$item" ]]; then
    cp -R "$SCRIPT_DIR/$item" "$TARGET_DIR/"
  fi
done
chmod +x "$TARGET_DIR/scripts/sync-living-tree.py"

PYTHON_BIN="$(command -v python3 || command -v python || true)"
if [[ -z "$PYTHON_BIN" ]]; then
  echo "Installed static & initial themes, but python3 was not found for live clock updates."
  exit 0
fi

echo "Syncing theme to your local clock..."
"$PYTHON_BIN" "$TARGET_DIR/scripts/sync-living-tree.py"

if [[ "$NO_SCHEDULE" -eq 0 ]] && command -v crontab >/dev/null 2>&1; then
  CRON_TAG="# antigravity-living-seasons-tree"
  CRON_LINE="*/15 * * * * $PYTHON_BIN \"$TARGET_DIR/scripts/sync-living-tree.py\" >/dev/null 2>&1 $CRON_TAG"
  EXISTING="$(crontab -l 2>/dev/null || true)"
  UPDATED="$(printf '%s\n' "$EXISTING" | grep -v "$CRON_TAG" || true)"
  printf '%s\n%s\n' "$UPDATED" "$CRON_LINE" | awk 'NF' | crontab -
  echo "Registered cron job to sync every 15 minutes."
fi

echo ""
echo "Done! Open Antigravity -> Settings -> Appearance -> Preset and select 'Living Seasons (Live)'."
