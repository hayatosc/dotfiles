# Dotfiles

Chezmoi source root is `home/`; self-authored skills live in `skills/<name>/` and are declared alongside external skills in `[skills.*]` of `home/dot_config/mise/config.toml` (`path:` for local, SHA-pinned and locked in `mise.lock` for external). Edit sources here, not deployed files in `~`.

- Deploy with `chezmoi apply --force` (pass target paths if `chezmoi status` shows unrelated drift); report apply failures separately.
- `scripts/install-agent-cloud.sh` and CI read `rtk`/skill versions and checksums from `home/dot_config/mise/{config.toml,mise.lock}`. The installer pins mise itself: when `min_version` in `config.toml` changes, update `mise_version` and both `mise_checksum` values in the script. Test with `sh -n scripts/install-agent-cloud.sh && python3 -m unittest discover -s tests`.
