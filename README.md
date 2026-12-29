# dotfiles

# Installation

## Prerequirements

- git
- zsh
- mise

## Install

```sh
mise bootstrap \
  --from https://github.com/hayatosc/dotfiles.git \
  --from-dir ~/.dotfiles \
  --config-dir home/.config/mise
```

## Update

```sh
mise run dot-update
```

Preview or apply local edits without pulling:

```sh
mise run dot-diff
mise run dot-apply
```

## Docs

- [Agent Cloud Sessions](docs/agent-cloud.md) — Codex / Claude Code cloud setup script bootstrap; separate from workstation installation above
- [Codex config](docs/codex.md)
- [AI Agents Environment](docs/agents.md)
- [Python Execution Wrappers](docs/python.md)
- [1Password CLI](docs/1password.md) — headless service account setup and secret usage
