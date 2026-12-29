#!/bin/sh
set -eu

mkdir -p "$HOME/.agents/skills" "$HOME/.claude" "$HOME/.codex" "$HOME/.gemini"
ln -sfn "$HOME/.agents/skills" "$HOME/.claude/skills"
ln -sfn "$HOME/.agents/skills" "$HOME/.codex/skills"
ln -sfn "$HOME/.agents/skills" "$HOME/.gemini/skills"
