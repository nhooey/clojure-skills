# Idiomatic Clojure style

_Follow the Clojure Style Guide and community idioms: model with plain data, compose pipelines, keep namespaces explicit, and enforce formatting and lint rules with cljfmt and clj-kondo._

## Data and pipelines

- **Plain data over custom types:** model domain values with persistent maps, vectors, sets, and keywords (using namespaced keywords for shared or persisted keys).
  Use `defrecord` or `deftype` only when protocol dispatch or measured performance requires it.
- **Pipelines over manual recursion:** prefer threading macros (`->`, `->>`, `some->`, `some->>`, `cond->`) and sequence or transducer pipelines over manual `loop`/`recur`.
  Reserve explicit `loop`/`recur` for tail-recursive state machines that standard combinators obscure.
- **Nil-punning hygiene:** distinguish missing keys from `nil` or `false` values with `contains?` and `some?`, and guard nullable pipelines with `some->` and `some->>`.

## Namespaces

- **Explicit `:as` aliases:** require namespaces with short, consistent `:as <alias>` aliases across the project.
- **Narrow `:refer`:** restrict `:refer` to small, well-known symbol sets (such as `clojure.test` macros).
- **No wildcard imports:** never use `:use` or `:refer :all`.

## Formatting and linting

- **Enforce with `cljfmt` and `clj-kondo`:** format source with `cljfmt` and lint to zero `clj-kondo` warnings, wired into `nix flake check` as `nix-flakes` describes.
- **Review checklist:** flag `defrecord`/`deftype` where a map suffices, manual `loop`/`recur` replaceable by a pipeline, `:use` or `:refer :all`, and nil-punning bugs where `false` or `nil` is valid data.
