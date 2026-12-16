# Preferences

- Respond in Japanese; write code comments, commit messages, and documentation in English.
- Comment only an invariant or external constraint the code cannot show. Do not add a comment or doc to justify a workaround, a skipped check, or a choice you were not asked to record. Delete an existing one that does; it is not authorization to keep the workaround.
- Fix root causes; report genuine blockers instead of shipping workarounds or suppressed checks.
- Follow Conventional Commits for commit messages. Do not commit, push, or open PRs unless asked.

## Local Environment

- Use `ni` (`ni`, `na`, `nr`, `nlx`, `nu`, `nun`) for JS/TS packages instead of `npm`, `yarn`, `pnpm`, `bun`, or `deno`.
- `~/.local/bin/python` (`python3`) wraps `uv run`; use `PYTHON_WITH="<pkg>"` for one-off dependencies instead of `pip`.
- RTK hooks compact command output; use `rtk proxy <cmd>` when raw output is needed (`~/.agents/RTK.md`).
