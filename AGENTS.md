# Dotfiles

Chezmoi source root is `home/`; self-authored skills live in `skills/<name>/` and external ones in `[skills.*]` of `home/dot_config/mise/config.toml` (locked in `mise.lock`). Edit sources here, not deployed files in `~`.

- Deploy with `chezmoi apply --force` (pass target paths if `chezmoi status` shows unrelated drift); report apply failures separately.
- Keep `scripts/install-agent-cloud.sh` rtk version/checksums synced with `home/dot_config/mise/mise.lock`; test with `sh -n scripts/install-agent-cloud.sh && python3 -m unittest discover -s tests`.
