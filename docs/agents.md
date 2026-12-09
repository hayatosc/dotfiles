# Agent Prompts and Skills

## Source Ownership

| Surface | Source | Use |
|---|---|---|
| Repository instructions | `AGENTS.md` | Edit locations and chezmoi deployment |
| Shared preferences | `home/dot_agents/AGENTS.md` | Language, local tools, authorization, and completion |
| Agent role prompts and descriptions | `home/.chezmoitemplates/agent_*` | Shared by Codex, Claude Code, and OpenCode wrappers |
| rtk rewrite hooks | `home/.chezmoitemplates/rtk_hook_*.json` | Included by the Claude Code and Codex hook templates and by the [cloud installer](agent-cloud.md#rtk-hooks) |
| Harness role configuration | `home/dot_codex/agents/`, `home/dot_claude/agents/`, `home/dot_config/opencode/agents/` | Models, effort, sandbox/context flags, and tool permissions |
| Self-authored skills | `skills/<name>/SKILL.md` (declared via `path:` in `home/dot_config/mise/config.toml`) | Task-specific routing and completion contracts |
| Supporting knowledge | `skills/<name>/references/` and `assets/` | Examples and details loaded on demand for the selected task |
| External skills | `[skills.*]` in `home/dot_config/mise/config.toml`, locked in `mise.lock` | Pinned to full commit SHAs; mise fetches them, installed copies are not source files |

Chezmoi's `symlink_*` templates link `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.gemini/GEMINI.md`, and `~/.pi/agent/AGENTS.md` to `~/.agents/AGENTS.md`. The corresponding skill links point to `~/.agents/skills/`.

## Deployment

`home/` is chezmoi's source root; `skills/` is outside it. After source edits, inspect `chezmoi status` and run `chezmoi apply --force`. If unrelated destination drift exists, pass the affected target paths to apply rather than overwriting it.

mise (`skills.auto_sync`, `skills.prune`) links both external skills and self-authored `path:` skills into `~/.agents/skills/` on `mise install` and `mise skills sync --global --prune`. [The sync script](../home/.chezmoiscripts/run_onchange_after_link-skills.sh.tmpl) triggers `mise skills sync --global --prune` when `config.toml` changes. Update external skills with `mise skills upgrade` and keep SHA pins in `config.toml`.

## Pi

After changing settings in Pi, use `chezmoi add ~/.pi/agent/settings.json` to capture them; otherwise apply restores the repository version. Pi discovers `~/.agents/skills/` directly, so no skill symlink is needed.

### Language servers

Pi uses TypeScript 7's native LSP (`tsc --lsp --stdio`), not `typescript-language-server` and `tsserver`. TypeScript is installed and versioned globally by `home/dot_config/mise/config.toml` and its lockfile. Pi runs `mise exec -- tsc --lsp --stdio` to resolve the configured compiler even in already-running shells, without duplicating its version in Pi settings. A project-local mise override takes precedence over the global version and must also provide the native LSP. The obsolete `typescript-language-server` package is no longer managed or required.

Bash diagnostics require ShellCheck in addition to `bash-language-server`; both are managed by mise. Rust analysis requires matching standard-library sources (`rustup component add rust-src` for the active toolchain). If rustup reports a file conflict, preserve the existing source tree before repairing it rather than overwriting it blindly.

After changing LSP definitions, run `/reload` in Pi. An instance that failed before configuration changed can retain its unavailable state; `/lsp stop typescript` allows a fresh lazy start. Validate an actual diagnostic or hover response, not just the executable's version. The Python `ty` server registers pull diagnostics asynchronously: an immediate first request can report no pushed diagnostics before registration completes; a subsequent request can use pull diagnostics.

### Extensions

Validate the local RTK hook with Node.js 22.18+ and RTK on `PATH`: `node --test tests/test_pi_rtk.mjs`. To regenerate it, run `rtk init --agent pi --global --hook-only` in a disposable HOME before copying it into the source tree; do not run the initializer against the deployed file.

The local `home/dot_pi/agent/extensions/fast.ts` extension adds `/fast` (toggle) and `/fast on|off|status` for the `openai` and legacy `openai-codex` providers. Other providers produce an error. Fast mode requests `service_tier: "priority"` without changing authentication or reasoning effort; backend support is still required and Pi's cost estimate may not reflect the higher tier. It starts disabled and resets on session start or model selection. Turning it off stops the extension's override; any service tier configured elsewhere still applies. Reload Pi after deployment. Validate with `node --test tests/test_pi_fast.mjs` (Node.js 22.18+).

`home/.chezmoiscripts/run_onchange_after_install-pi-packages.sh.tmpl` runs `pi update --extensions --no-approve` after apply when the package list or Pi executable path changes. It installs/reconciles global packages without loading project-local packages. Unversioned packages update to the latest release when the script runs. If Pi is unavailable, installation is skipped; apply again after installing Pi.

Do not add `auth.json`, `sessions/`, installed packages (`npm/`), provider caches, or extension runtime state such as `claude-bridge.json` to chezmoi. Authentication remains local to each machine. On a new machine, install Pi, apply configuration, then authenticate the providers you use.

## Maintaining Prompts

Empirical evaluations of agent context files ([Gloaguen et al., 2026](https://arxiv.org/abs/2602.11988)), OpenAI's [GPT-6.2 / GPT-6 Astra skill and prompt guidance](https://developers.openai.com/blog/rethinking-skills-and-prompts-for-gpt-6-astra), and Anthropic's [Claude 5.5 / Fable 5.2 prompting best practices](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices) show that redundant or self-evident instructions increase reasoning tokens and tool steps by ~15–20% while hurting task focus. Apply one filter to every line: *would a current frontier agent get this wrong without being told?*

- **`AGENTS.md` holds only non-inferable facts**: language split, comment policy, commit authorization, and non-standard local wrappers (`ni`, `PYTHON_WITH`, `rtk proxy`), or repository-specific deploy/sync invariants. Omit directory overviews, generic testing pep talks, and rules the harness already enforces.
- **Write clear, trigger-rich skill `description` fields (progressive disclosure)**: metadata loads at session start, so include both what the skill does and concrete trigger phrases/contexts to prevent undertriggering; keep `SKILL.md` focused (<500 lines) and move deep domain patterns into `references/` loaded on demand.
- **Omit 101 tutorials in skills and references**: encode only post-cutoff APIs (e.g., Go 1.24–1.27, `tsrs` / TypeScript 7.1), opinionated project conventions (Google Rust Style, `oxlint` + `tsrs` rules, DADS offline contract), and non-obvious failure traps.
- **Never request chain-of-thought dumps in prose**: triggers `reasoning_extraction` safeguard refusals on Claude Fable 5.2; control reasoning depth via `effort` / `model_reasoning_effort`.

### Cross-Model Role Baseline

Shared subagent templates (`explorer`, `coder`, `reviewer`, `deep-reviewer`) specify only role boundaries and return contracts across Codex (`gpt-6-luna`, `gpt-6.2-sol`, `gpt-6.2-astra`), Claude Code (`claude-sonnet-5-5`, `fable`), and OpenCode:

- `explorer` handles bounded or parallelizable read-only lookups (`omitClaudeMd: true` in Claude Code).
- `coder` implements scoped changes and reports `Changes`, `Verification`, and `Limitations`.
- `reviewer` and `deep-reviewer` trigger only when requested (preventing high-effort models from spawning unrequested self-review loops) and require `path:line` evidence plus concrete failure scenarios.

## Maintaining Skills

Follow the [Agent Skills specification & best practices](https://agentskills.io/skill-creation/best-practices), Anthropic's [Skill authoring best practices](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices) / `skill-creator`, and OpenAI's [Codex skill guide](https://developers.openai.com/codex/build-skills). Do not apply the ultra-minimal `AGENTS.md` rule blindly to on-demand skills: `AGENTS.md` pays a token tax on every turn, whereas a skill body only loads when triggered.

### 1. Progressive Disclosure & Budgets

- **Level 1 — Metadata (`name`, `description`)**: Always in context (~100 words). State *what* the skill does, *when* to use it (concrete user phrases/contexts), and *when to skip* it. Make descriptions slightly pushy to counter undertriggering, and never leave a thin, generic skill installed whose metadata eats context without adding real leverage.
- **Level 2 — `SKILL.md` body**: Keep focused on core workflow, invariants, and routing (**<500 lines / <5,000 tokens**). One clear job per skill; prefer imperative steps with explicit inputs, outputs, and completion criteria.
- **Level 3 — `references/`, `scripts/`, `assets/`**: Move deep domain patterns, long checklists, and edge cases into `references/` loaded on demand. Tell the agent *when* to read each file (e.g., `"Read references/concurrency.md when touching goroutines or channels"`), and include a TOC for reference files over 300 lines.

### 2. Authoring & Calibration

- **Explain *why* and match degrees of freedom**: Explain why an invariant matters instead of stacking rigid `MUST`s. Use high freedom (principles/heuristics) for open-ended design, and low freedom (explicit templates, Good/Bad examples, or deterministic `scripts/`) for fragile or repeatable steps (`html-artifacts/scripts/check.py`, verification drivers).
- **Keep real substance, cut only 101 fluff**: Encode post-cutoff APIs, opinionated local conventions, non-obvious failure traps, and concrete output contracts. If a skill shrinks to 3 lines of generic advice a frontier model already follows, either restore its concrete patterns/examples or remove the skill.
- **Preserve canonical upstream prose**: For curated third-party or gist-authored norms kept locally (e.g., `japanese-tech-writing`, `cognitive-rhythm-writing`), keep the canonical text verbatim rather than compressing it into a lossy summary.

### 3. Lifecycle, Evaluation & Hygiene

- **Test trigger accuracy and output delta**: When creating or substantially editing a skill, test realistic prompts against `description` (should trigger / should not trigger) and compare with-skill vs. baseline outputs on real tasks before pruning rules.
- **External vs. local registration**: Pin external skills to full commit SHAs in `home/dot_config/mise/config.toml` (locked in `mise.lock` with `blake3` checksums) and audit any bundled scripts, network calls, or prompt overrides before adding. Declare every self-authored `skills/<name>/SKILL.md` via `source = "path:~/.local/share/chezmoi/skills/<name>"` in `config.toml`; `tests/test_agent_cloud.py` guards 1-to-1 parity.

## RTK

RTK hooks filter supported command output. Use `rtk gain` for usage information or `rtk proxy <command>` when unfiltered output is needed. See [the local RTK reference](../home/dot_agents/private_RTK.md) for hook troubleshooting.
