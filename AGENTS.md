# clojure-skills

Coding-agent skills for writing Clojure and ClojureScript, packaged as a Nix flake built by agent-skills-nix.
Each skill is a directory under `skills/` with a `SKILL.md`.
Project AI skills are declared in `.agents/skills.yaml` (the `skill-collections` family from `agent-skills-nixpkgs`) and reconciled into `.agents/skills/` via `nix run github:nhooey/agent-skills-nix#reconcile`.

## Build and test

- `nix develop`: enter the dev shell (prints a reconcile hint when `.agents/skills.yaml` is present and `.agents/skills/` is unreconciled)
- `nix fmt`: format `*.nix` with `nixfmt`, `*.sh` with `shfmt`, `*.yaml` / `*.yml` with `yamlfmt`, and `*.md` with `markdown-sentence-per-line`
- `nix flake check`: the formatting check, a build of every package, `skill-lint` with its tests, `tests/preferences-section-test.sh` (which runs each skill's "Your preferences" line through a symlinked skill folder), lockfile deduplication (`skill-lock`, `dev-skill-lock`), `.agents/skills.yaml` schema validation (`skills-manifest`), and `public-leak`
- `skill-lint`: lint each skill's frontmatter and links (`scripts/skill-lint.sh`, tested by `tests/skill-lint-test.sh`); run `menu` in the dev shell for the other commands
- `nix build .#agent-skill-nhooey-<skill>`: build one skill's package
