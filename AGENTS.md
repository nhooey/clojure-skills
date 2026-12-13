# clojure-skills

Coding-agent skills for writing Clojure and ClojureScript, packaged as a Nix flake built by agent-skills-nix.
Each skill is a directory under `skills/` with a `SKILL.md` and its own `flake.nix`.
Project AI skills are declared in `.agents/skills.yaml` (the `skill-collections` family from `agent-skills-nixpkgs`) and reconciled into `.agents/skills/` via `nix run github:nhooey/agent-skills-nix#reconcile`.

## Build and test

- `nix develop`: enter the dev shell (reconciles `.agents/skills.yaml` when `agent-skills-catalog-reconcile` and a local catalog are present, or prints a sync hint)
- `nix fmt`: format `*.nix` with nixfmt and `*.md` / `*.yaml` with prettier
- `nix flake check`: the formatting check, a build of every package, `skill-lint` with its tests, `checks/preferences-section-test.sh`, which runs each skill's "Your preferences" line through a symlinked skill folder, and `skill-citations verify` for each skill with a `citations.lock.json`
- `skill-lint`: lint each skill's frontmatter and links (`checks/skill-lint.sh`, tested by `checks/skill-lint-test.sh`); run `menu` in the dev shell for the other commands
- `nix build .#agent-skill-nhooey-<skill>`: build one skill's package
