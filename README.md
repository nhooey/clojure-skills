# clojure-skills

Coding-agent skills for writing Clojure and ClojureScript, packaged as a
Nix flake.

Each skill is a self-contained directory under [`skills/`](skills/) with a
`SKILL.md` that an agent loads on demand. Skills are built by
[`agent-skill-flake`](https://github.com/nhooey/agent-skill-flake).
Packaging Clojure with Nix has its own skill, `nix-clojure`, in
[nix-skills](https://github.com/nhooey/nix-skills).

## Skills

| Skill                                                                                | What it does                                                                                                                      |
| ------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------- |
| [`clojure-hygiene-functional-core`](skills/clojure-hygiene-functional-core/SKILL.md) | Pure functional core in a thin effectful shell for Clojure and Babashka: immutable data, errors as values and Nix-pinned bb.      |
| [`clojure-hygiene-idiomatic-style`](skills/clojure-hygiene-idiomatic-style/SKILL.md) | Idiomatic Clojure and Babashka style: plain data, threading pipelines, `:as` requires, nil-punning hygiene, cljfmt and clj-kondo. |
| [`clojure-repl-first`](skills/clojure-repl-first/SKILL.md)                           | Change Clojure REPL-first: reload changed namespaces, keep trials as tests, lint and test, build once.                            |

A project names its own dev-shell commands for each step in
`.agents/skills/clojure-repl-first.preferences.md`.

## Install

Every install-side app needs `--scope`: `personal` for
`~/.claude/skills/`, `project` for the repository's `.agents/skills/`, or
`custom --root=<path>`.

```bash
# Preview what installing every skill would change, without writing anything
nix run github:nhooey/clojure-skills#preview -- --scope=personal

# Install all skills into the agent's skill directory
nix run github:nhooey/clojure-skills#install -- --scope=personal

# Remove them again
nix run github:nhooey/clojure-skills#uninstall -- --scope=personal
```

The other apps:

- `reconcile`: install the declared set and sweep stray managed entries
- `reap`: remove broken managed entries
- `purge`: remove every skill this lineage installed in the scope
- `skill-citations`: lock, verify or drift-check a skill's upstream
  citations

Package outputs:

- `agent-skills-nhooey-clojure-all`: the aggregate of every skill (also `default`)
- `agent-skill-nhooey-clojure-hygiene-functional-core`
- `agent-skill-nhooey-clojure-hygiene-idiomatic-style`
- `agent-skill-nhooey-clojure-repl-first`

## Development

```bash
nix develop      # enter the dev shell; run `menu` to list commands
nix fmt          # nixfmt over *.nix, prettier over *.md / *.yaml
nix flake check  # the treefmt check, a build of every package, `skill-lint` over skills/ with its tests, checks/preferences-section-test.sh over skills/, and `skill-citations verify` for each skill with citations
```

Inside the dev shell:

- `check`: `nix flake check`
- `fmt`: format the tree with treefmt
- `update-flake`: update the root flake's inputs
- `reconcile-skills`: install, update and sweep the dev shell's skills,
  as entering the shell does
- `update-skills-devshell`: bump the `skills-devshell/` lock, then
  reconcile the skills
- `reap-skills`: remove every skill the dev shell installed
- `skill-citations`: lock, verify or drift-check a skill's citations
- `skill-lint`: lint each skill's frontmatter and links
  (`checks/skill-lint.sh`, tested by `checks/skill-lint-test.sh`)
