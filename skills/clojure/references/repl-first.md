# Clojure, REPL-first

_Work in the REPL from the bottom up, and let tools check what reading the code can't: a running REPL answers what a function takes and returns in a second, while a full build takes minutes._

Use the project's dev-shell commands (`menu` lists them, and each accepts `--help`) or the commands in the preferences file rather than the long forms they wrap.
If the worktree's nREPL isn't running, start one headless daemon in the background and keep it warm until the worktree is released.

## Three-loop cadence

| Loop | Latency | Primary commands | When to run |
| --- | --- | --- | --- |
| Inner | Sub-second | `clj-skill repl eval`, `cider test`, `cider retest` | Default edit-reload-test cycle in a warm worktree-local `cider-nrepl` |
| Middle | Seconds (async) | `clj-kondo` + targeted cold `clojure -M:test --focus ...` | Non-blocking background checkpoint at logical boundaries |
| Outer | Minutes | Full clean `nix flake check` / full `clojure -M:test` | Final gate before commit, PR, or handoff (or in a dedicated verifier) |

- **Inner loop (default, sub-second):** start one worktree-local headless `cider-nrepl` daemon with `--port 0` writing a gitignored `.nrepl-port` file.
  Resolve `.nrepl-port` strictly from the active worktree and never connect to a parent checkout's REPL.
  Use `clj-skill repl eval`, `cider test`, and `cider retest` for edit-reload-test cycles instead of repeated cold `clojure -M:test` invocations.
  Restart the nREPL daemon whenever `deps.edn` changes, and tear it down cleanly before releasing the worktree.
- **Middle loop (non-blocking async checkpoints):** kick off clean-process checks (`clj-kondo` plus targeted cold `clojure -M:test --focus ...`) asynchronously in the background, keeping at most one active background check per worktree.
  Trigger a checkpoint at logical boundaries:
  - **Completed unit:** after finishing a namespace or leaf change.
  - **Symbol churn:** after deleting or renaming public symbols, which a warm REPL can keep resolved until a fresh process catches them.
  - **Dispatch or resource edits:** after editing `defprotocol`, `defmulti`, or `resources/`.
  - **Periodic drift check:** every ~5–10 REPL edits.
  Continue iterating in the warm REPL while the background check runs unless it wakes with a failure.
- **Outer loop (PR and handoff gate):** run the full clean `nix flake check` or full `clojure -M:test` suite before committing, opening a PR, or handing off to a dedicated verifier.
  Keep heavy AOT and native-image targets (GraalVM `native-image`, JDK Leyden `-XX:AOTCache`) strictly at this outer PR, CI, or release gate, never in the warm-REPL inner edit loop.
  Whenever a change adds new Java interop, reflection, resource loads, or CLI subcommands in a repository with a `native-image` target, refresh `reachability-metadata.json` via the tracing agent before merging so native-image checks do not drift on the default branch.

## GraalVM native-image build mitigations

Two partial mitigations reduce GraalVM `native-image` build latency in `clj-nix` projects:

- **Quick-build mode (`-Ob`):** usable today in `clj-nix` by adding `"-Ob"` to `nativeImage.extraNativeImageBuildArgs` for local native smoke builds, roughly halving compile time at the cost of a larger, slightly slower binary; keep default `-O2` for release packages.
- **Layered Native Images (upstream GraalVM experimental feature):** splits a native binary into a cached base layer (JDK plus third-party dependencies) and a thin application layer so application edits avoid re-analyzing and recompiling the JDK and dependencies.
- **Required `clj-nix` support for layered builds:**
  1. Split `mkCljApp`'s `nativeImage` build into a base-layer derivation keyed only on locked dependencies (`deps-lock.json`) and GraalVM/JDK (`--layer-create` / `-H:LayerCreate`), plus a thin application-layer derivation compiling project sources against that base layer (`--layer-use` / `-H:LayerUse`).
  2. Expose a `nativeImage.layered` module option in `mkCljApp` gated on a GraalVM version that supports layers.
  3. Verify compatibility with Clojure's `--initialize-at-build-time` across base and application layers as upstream GraalVM stabilizes layered images.

## Nix devshell wiring

In Nix flake Clojure repositories, wire up the warm-REPL devshell commands (`repl`, `repl-nrepl`, `repl-eval`, `repl-test`, `clj-skill`, plus `clojure-lsp` and `clj-kondo`) instead of hand-rolling per-repo wrapper scripts.
Import `clojure-repl-nix.flakeModules.default` from `github:nhooey/clojure-repl-nix` directly for standalone use, or `nix-dev-modules.flakeModules.clojure-repl` / `nix-dev-modules.flakeModules.default` when already using `nix-dev-modules`, and enable `clojureRepl.enable = true;`.
Enabling `clojureRepl.enable = true;` ships `clj-skill` by default with no extra `agent-skills-nixpkgs` flake input needed; pass `cljSkillPackage = null;` only to opt out.

## The loop

1. **Find out before writing.**
   Evaluate the functions to be changed in the nREPL, on real or seeded data, to inspect their inputs and outputs.
   Use `clj-skill repl eval` (or `clj-nrepl-eval` where the dev shell provides it) to evaluate forms in the active worktree's nREPL.
2. **Write small functions, bottom up.**
   Each function does one thing, with a docstring stating what it gives the caller rather than how it works.
   Place implementation notes in `;;` comments only where the code does something surprising.
3. **Edit with the edit tool.**
   Never rewrite source files with a script, and avoid fixing brackets by hand when the project's edit hook handles bracket repair and `cljfmt` formatting.
4. **Reload, then try it.**
   Reload only the namespaces that changed, with `clj-reload` or `tools.namespace` (`user/reload` in most projects).
   Never run `(require … :reload-all)`: it reloads transitive dependencies too, and a library holding state (such as a database node) can hang the JVM.
   Try the change against a throwaway in-memory instance of any store, never the store the running app holds.
5. **Keep what you tried.**
   Turn a REPL trial worth keeping into a `deftest` beside the code's other tests, with a fixture giving each test fresh data.
   Add a test for every data query (XTQL, HoneySQL, Datalog) when writing or changing it: only executing the query catches forms the database rejects.
   See `xtdb-clojure` when writing XTQL queries.
6. **Lint: zero warnings.**
   Run `clj-kondo` over all source directories (including as part of middle-loop async checkpoints).
   It takes about a second and catches what a REPL hides: a REPL retains old definitions, so a renamed or deleted var still resolves there until a fresh process fails.
7. **Test.**
   Run `cider test` and `cider retest` through the warm REPL so they exercise reloaded code and fail fast on regressions, and back them with targeted cold `clojure -M:test --focus ...` checkpoints in the middle loop; for ClojureScript, also run JS-side tests and compile the app.
8. **Build once, at the end.**
   Run the outer-loop gate (full clean `nix flake check`, full `clojure -M:test`, or `nix build`) once before committing or in a dedicated verifier, not for iterative error discovery.
   Restart the app from that build to verify it whole.

## Types at boundaries

Public functions that cross a boundary (an API handler, a queue consumer, a module's entry point) carry a Malli function schema beside them: `(m/=> name [:=> [:cat …] ret])`.
With `(malli.dev/start!)` in the dev `user` namespace, the REPL checks calls against those schemas and emits type metadata for `clj-kondo` to lint against.
