# Codex config

Shared Codex settings are managed in [shared/codex-config.toml](file:///home/hayato/.dotfiles/shared/codex-config.toml) and merged into `~/.codex/config.toml` by `mise dot apply` (`merge = true`, mode `0600`).

> [!IMPORTANT]
> **Do not edit `~/.codex/config.toml` directly for shared settings.**
> Always edit [shared/codex-config.toml](file:///home/hayato/.dotfiles/shared/codex-config.toml) and run `mise run dot-apply` to deploy changes.

Keys not present in `shared/codex-config.toml` (such as `projects.*` and `hooks.*`) are preserved untouched in `~/.codex/config.toml`.
