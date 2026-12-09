---
name: ast-grep
description: Syntax-aware code search, codemods, and YAML lint rules with ast-grep. Use when AST structure matters over plain text.
---

# ast-grep

- CLI patterns (`$VAR`, `$$$ARGS`), outlines, and rewrites: [command-cookbook.md](references/command-cookbook.md)
- YAML scan rules (`relational` / `composite`) and test fixtures: [rule-authoring.md](references/rule-authoring.md)

Preview matches before `--update-all`. `--rewrite` replaces matched AST nodes only without adding imports or declarations—fix missing identifiers in touched files and run typecheck/tests afterward.
