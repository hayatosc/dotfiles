# Preferences

- Respond in Japanese; write code comments, commit messages, and documentation in English.
- Comment only non-obvious "why" (invariants or external constraints).
- Fix root causes; report genuine blockers instead of shipping workarounds or suppressed checks.
- Do not commit, push, or open PRs unless asked.

## Local Environment

- Use `ni` (`ni`, `na`, `nr`, `nlx`, `nu`, `nun`) for JS/TS packages instead of `npm`, `yarn`, `pnpm`, `bun`, or `deno`.
- `~/.local/bin/python` (`python3`) wraps `uv run`; use `PYTHON_WITH="<pkg>"` for one-off dependencies instead of `pip`.
- RTK hooks compact command output; use `rtk proxy <cmd>` when raw output is needed (`~/.agents/RTK.md`).
