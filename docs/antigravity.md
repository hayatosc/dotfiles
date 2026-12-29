# Antigravity config

Antigravity shared settings are managed in [shared/antigravity-settings.json](file:///home/hayato/.dotfiles/shared/antigravity-settings.json) and merged into `~/.gemini/antigravity-cli/settings.json` by `mise dot apply` (`merge = true`, mode `0600`).

> [!IMPORTANT]
> **Do not edit `~/.gemini/antigravity-cli/settings.json` directly for shared settings.**
> Always edit [shared/antigravity-settings.json](file:///home/hayato/.dotfiles/shared/antigravity-settings.json) and run `mise run dot-apply` to deploy changes.

`trustedWorkspaces` is omitted from `shared/antigravity-settings.json`, so local entries in `~/.gemini/antigravity-cli/settings.json` are preserved untouched.
