---
name: clojure-hygiene-idiomatic-style
description: "Write idiomatic Clojure and Babashka following the Clojure Style Guide and community conventions: plain data over defrecord/deftype, threading macros and sequence or transducer pipelines over manual loop/recur, clean namespace requires with :as aliases, avoiding nil-punning traps, standard naming conventions, and cljfmt plus clj-kondo in nix flake check. Use when writing, rewriting or reviewing Clojure, ClojureScript or Babashka code."
tags: [clojure, babashka]
---

# Idiomatic Clojure style

_Follow Bozhidar Batsov's Clojure Style Guide and community idioms: model with plain data, compose with threading macros and sequence pipelines, keep namespaces clean and let cljfmt and clj-kondo enforce formatting and lint rules._

## Data and pipelines

- **Plain data over custom types:** model domain values with persistent maps, vectors, sets and keywords (namespaced keywords for shared or persisted keys).
  Use `defrecord` or `deftype` only when protocol dispatch or measured performance requires it.
- **Threading and pipelines over `loop`/`recur`:** express multi-step transformations with `->`, `->>`, `some->`, `some->>`, `cond->` and sequence or transducer functions (`map`, `filter`, `keep`, `reduce`, `transduce`, `into`, `mapv`, `filterv`).
  Reserve explicit `loop`/`recur` for genuine tail-recursive state machines that standard sequence combinators obscure.
- **Avoid nil-punning traps:** distinguish missing keys from `nil` or `false` values with `contains?` and `some?`, and guard nullable pipelines with `some->` and `some->>`.

## Namespaces and naming

- **Explicit `:as` aliases:** require every namespace with `:as <alias>`, using short, consistent aliases across the project.
- **Narrow `:refer`:** use `:refer` only for small, well-known symbol sets (such as `clojure.test` macros).
- **No wildcard imports:** never use `:use` or `:refer :all`.
- **Community naming conventions:** use `kebab-case` for namespaces, vars and keywords, end predicates with `?`, end side-effecting or unsafe functions with `!`, and use `_` for ignored destructured bindings.

## Formatting and linting

- **No `#!/usr/bin/env bb` shebangs in `.clj` files:** omit `#!/usr/bin/env bb` shebangs from `.clj` files (they break Clojure syntax highlighting on GitHub and in parsers); invoke Babashka entrypoints via `bb` from a Nix wrapper or thin POSIX `sh` shim instead.
- **Enforce with `cljfmt` and `clj-kondo`:** format source with `cljfmt` and lint to zero `clj-kondo` warnings, wired into `nix flake check` as `nix-clojure` describes.
  When working against a running nREPL, follow `clojure-repl-first` for reloading and linting.
- **Reviewing:** flag `defrecord`/`deftype` where a map suffices, manual `loop`/`recur` replaceable by a pipeline, `:use` or `:refer :all`, nil-punning bugs where `false` or `nil` is valid data, and non-idiomatic naming.
  For core/shell separation, errors as values and Babashka runtime rules, apply `clojure-hygiene-functional-core`.

## When to apply

- Writing, rewriting or reviewing Clojure, ClojureScript or Babashka source or tests.
- Cleaning up namespaces, data shapes, pipelines or naming before linting and formatting.

## Related skills

When one of these applies and it's in your skill listing, load it without asking.
If it isn't in your listing, tell the user which skill is missing and ask whether to install it from the same collection this skill came from; don't apply it from memory.

- `clojure-hygiene-functional-core`: pure functional core, thin effectful shell, errors as values and Babashka dependency rules.
- `clojure-repl-first`: changing Clojure or ClojureScript REPL-first, reloading namespaces and running `clj-kondo` and tests.
- `nix-clojure`: packaging Clojure and Babashka with Nix and wiring `cljfmt`, `clj-kondo` and tests into `nix flake check`.
