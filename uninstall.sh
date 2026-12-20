#!/usr/bin/env bash
set -euo pipefail

TARGET_DIR="$HOME/.gemini/config/plugins/living-seasons-tree"
CRON_TAG="# antigravity-living-seasons-tree"

if command -v crontab >/dev/null 2>&1; then
  EXISTING="$(crontab -l 2>/dev/null || true)"
  if printf '%s\n' "$EXISTING" | grep -q "$CRON_TAG"; then
    printf '%s\n' "$EXISTING" | grep -v "$CRON_TAG" | crontab - || true
    echo "Removed Living Seasons Tree cron job."
  fi
fi

if [[ -d "$TARGET_DIR" ]]; then
  rm -rf "$TARGET_DIR"
  echo "Removed plugin directory '$TARGET_DIR'."
fi

echo "Living Seasons Tree has been uninstalled."
