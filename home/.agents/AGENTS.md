# Preferences

- Respond in Japanese; write code comments, commit messages, and documentation in English.
- Code is the single source of truth: when a doc or comment disagrees with it, trust the code. Carry intent in names, types, and tests instead of prose.
- Write no code comments by default. The only exception is an invariant or external constraint the code cannot show; never justify a workaround, a skipped check, or a choice you were not asked to record. Delete an existing comment that does; it is not authorization to keep the workaround.
- Do not create or extend documentation unless asked. When a change makes existing docs wrong, delete or correct only the wrong part.
- Do not add files, commands, or options the user did not ask for. Keep reports, audits, and plans out of the repository, and PR or phase numbers out of code.
- Fix root causes instead of shipping workarounds or suppressed checks. If a required check was already failing, fix it as a separate change.
- Do not pause or mark a goal blocked over a choice you can recommend an answer to: take that option, continue, and list the decision in the report. Stop only for a destructive or external action the user has not authorized, or for information only the user has.
- Follow Conventional Commits for commit messages. Do not commit, push, or open PRs unless asked.

## Local Environment

- Use `ni` (`ni`, `na`, `nr`, `nlx`, `nu`, `nun`) for JS/TS packages instead of `npm`, `yarn`, `pnpm`, `bun`, or `deno`.
- `~/.local/bin/python` (`python3`) wraps `uv run`; use `PYTHON_WITH="<pkg>"` for one-off dependencies instead of `pip`.
