#!/bin/bash
set -euo pipefail

if ! grep -qi microsoft /proc/version 2>/dev/null && [ -z "${WSL_DISTRO_NAME:-}" ]; then
    exit 0
fi

WIN_USERPROFILE=""

if command -v wslvar >/dev/null 2>&1; then
    WIN_USERPROFILE=$(wslvar USERPROFILE 2>/dev/null)
elif command -v cmd.exe >/dev/null 2>&1; then
    WIN_USERPROFILE=$(cmd.exe /c "echo %USERPROFILE%" 2>/dev/null | tr -d '\r')
fi

if [ -n "$WIN_USERPROFILE" ]; then
    WIN_USERPROFILE=$(wslpath -u "$WIN_USERPROFILE" 2>/dev/null)
fi

if [ -z "$WIN_USERPROFILE" ] || [ ! -d "$WIN_USERPROFILE" ]; then
    echo "[dotfiles] Failed to resolve Windows USERPROFILE; skipped .wezterm.lua sync" >&2
    exit 0
fi

cp -f "$HOME/.wezterm.lua" "$WIN_USERPROFILE/.wezterm.lua"
echo "[dotfiles] Synced .wezterm.lua to Windows USERPROFILE: $WIN_USERPROFILE/.wezterm.lua"
