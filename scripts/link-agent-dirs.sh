#!/bin/sh
set -eu

mkdir -p "$HOME/.agents/skills" "$HOME/.claude" "$HOME/.codex" "$HOME/.gemini" "$HOME/.grok/skills"
ln -sfn "$HOME/.agents/skills" "$HOME/.claude/skills"
ln -sfn "$HOME/.agents/skills" "$HOME/.codex/skills"
ln -sfn "$HOME/.agents/skills" "$HOME/.gemini/skills"
ln -sfn "$HOME/.agents/skills/obelisk" "$HOME/.grok/skills/obelisk"
