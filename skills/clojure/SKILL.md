---
name: clojure
description: "Write, rewrite, or review Clojure, ClojureScript, or Babashka with functional core, idiomatic style, and REPL-first workflows."
tags: [clojure, clojurescript, babashka]
allowed-tools:
  - Bash
---

# Clojure

_Pure functional core in a thin effectful shell, plain-data idioms, and REPL-first changes checked by cljfmt, clj-kondo, and Malli._

## Core invariants

- **Functional core, thin shell:** keep I/O, clocks, environment reads, processes, and mutable state (`atom`, `ref`, `agent`, `volatile!`) at the shell boundary; return core failures as tagged data (`{:ok …}` / `{:error …}` or `:cognitect.anomalies/category`), reserving `ex-info` and `try`/`catch` for bugs and the shell edge.
- **Boundary validation:** attach Malli function schemas `(m/=> name [:=> [:cat …] ret])` (or `clojure.spec`) at boundary entry points and validate external input before passing it into the core.
- **Babashka dependencies:** supply Babashka and extra libraries through Nix rather than `:deps` in `bb.edn`, and use bundled libraries (`babashka.fs`, `babashka.process`, `cheshire.core`, `clj-yaml.core`, `clojure.edn`) instead of shelling out.
- **Warm-REPL three-loop cadence:** keep one worktree-local headless `cider-nrepl` daemon (`--port 0` writing a gitignored `.nrepl-port`, resolved strictly from the active worktree) for sub-second `clj-skill repl eval`, `cider test`, and `cider retest` cycles; run at most one non-blocking background `clj-kondo` plus targeted cold `clojure -M:test --focus` checkpoint per worktree at logical boundaries; gate commits and handoffs on full clean `nix flake check` or `clojure -M:test`.
- **Nix devshell wiring:** wire warm-REPL commands (`repl`, `repl-nrepl`, `repl-eval`, `repl-test`, `clj-skill`, `clojure-lsp`, `clj-kondo`) via `clojure-repl-nix.flakeModules.default` (or `nix-dev-modules.flakeModules.clojure-repl` / `nix-dev-modules.flakeModules.default`) with `clojureRepl.enable = true;`, which ships `clj-skill` by default with no extra `agent-skills-nixpkgs` flake input needed (pass `cljSkillPackage = null;` only to opt out; see [REPL-first workflow](references/repl-first.md)).
- **nREPL reload discipline:** evaluate before editing, reload only changed namespaces (`user/reload` via clj-reload or tools.namespace), never call `(require … :reload-all)`, keep REPL trials as `deftest`s, restart the nREPL daemon when `deps.edn` changes, and tear it down cleanly before releasing the worktree.
- **Formatting and linting:** format with `cljfmt` and enforce zero `clj-kondo` warnings in `nix flake check`.

## Topic references

Load the reference file that matches the task:

| Topic                                             | Load for                                                                                                     |
| ------------------------------------------------- | ------------------------------------------------------------------------------------------------------------ |
| [Functional core](references/functional-core.md)  | Core/shell boundaries, errors as values, Babashka Nix-pinned deps, and direct core tests.                    |
| [Idiomatic style](references/idiomatic-style.md)  | Plain data vs `defrecord`, threading pipelines, nil-punning guards, namespaces, and lints.                   |
| [REPL-first workflow](references/repl-first.md)   | Three-loop warm-REPL cadence, async checkpoints, reload safety, Malli boundary schemas, and full gates.      |
| [Claude Code harness](harness/claude-code.md)     | Claude Code edit-hook bracket repair, cljfmt integration, and `!` preferences injection.                     |
| [Standard-tier examples](model-tiers/standard.md) | Worked Clojure and Babashka code examples for core/shell, Malli, nil-punning, and nREPL.                     |

## Your preferences

!`cat "$(dirname "${CLAUDE_SKILL_DIR}")/clojure.preferences.md" "${CLAUDE_PROJECT_DIR}/.agents/skills/clojure.preferences.md" 2>/dev/null || true`

If your agent doesn't run the line above, read these files yourself if they exist: `clojure.preferences.md` next to this skill's folder, then `.agents/skills/clojure.preferences.md` in the project.
A project's file overrides the user's, and the user's overrides this skill's defaults.

A project's file names its commands for each step (eval, reload, reset, test, lint, build, serve), its nREPL port, its test directory and fixture, and its own rules, such as which store not to touch from the REPL.

## Related skills

When one of these applies and it's in your skill listing, load it without asking.
If it isn't in your listing, tell the user which skill is missing and ask whether to install it from the same collection this skill came from; don't apply it from memory.

- `design-hygiene`: using a format's parser and serializer instead of regular expressions or shell text tools.
- `nix-flakes`: packaging Clojure and Babashka with Nix, pinning dependencies in flakes, and wiring `cljfmt`, `clj-kondo`, and tests into `nix flake check`.
- `xtdb-clojure`: writing the XTQL queries that REPL-first tests verify against a database.
