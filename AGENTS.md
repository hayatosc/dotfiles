# Dotfiles

Dotfiles live in `home/` with real filenames and are deployed via `mise dotfiles` from `home/.config/mise/config.toml` (expected checkout path: `~/.dotfiles`). Shared config fragments and merge sources live in `shared/`; setup scripts live in `scripts/`. Self-authored skills live in `skills/<name>/` and are declared alongside external skills in `[skills.*]` of `home/.config/mise/config.toml` (`path:` for local, SHA-pinned and locked in `mise.lock` for external). Edit sources here, not deployed files in `~`.

- Deploy with `mise run dot-apply` (or `mise run dot-update` to pull `~/.dotfiles` and run `mise bootstrap --prune-dotfiles`); preview with `mise run dot-diff`.
- `scripts/install-agent-cloud.sh` and CI read `rtk`/skill versions and checksums from `home/.config/mise/{config.toml,mise.lock}`. The installer pins mise itself: when `min_version` in `config.toml` changes, update `mise_version` and both `mise_checksum` values in the script. Test with `sh -n scripts/install-agent-cloud.sh && python3 -m unittest discover -s tests`.
