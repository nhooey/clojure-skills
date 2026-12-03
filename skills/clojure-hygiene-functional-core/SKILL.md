---
name: clojure-hygiene-functional-core
description: "Structure Clojure and Babashka programs as a pure functional core wrapped in a thin effectful shell: immutable data, expressions over statements, atoms and I/O confined to the shell boundary, errors returned as values in the core, explicit boundary validation with Malli or Spec, and Babashka scripts using Nix-pinned dependencies and built-in libraries over shelling out. Use when writing, rewriting or reviewing Clojure, ClojureScript or Babashka architecture, modules, scripts or tests."
tags: [clojure, babashka]
---

# Functional core in Clojure and Babashka

_A program is a functional core of pure functions over immutable data, wrapped in a thin shell at the edges that performs input and output._

## Core and shell boundary

- **Pure core, thin shell:** core functions take plain values and return plain values.
  Reading files, the clock, environment variables, processes or the network, printing, writing and exiting happen only in the shell at the edge, which passes plain values into the core and acts on the result.
- **Immutable values, expressions over statements:** return fresh values with `assoc`, `dissoc`, `update`, `assoc-in`, `update-in` and `merge`.
  Write `let`, `if`, `when`, `cond` and `case` as expressions that yield values directly; reserve `do` and `doseq` for side effects in the shell.
- **No mutable state in the core:** confine `atom`, `ref`, `agent` and `volatile!` to the effectful shell.
  Never use an `atom` or `volatile!` as a local mutable variable inside a pure function.
- **Errors as values in the core:** return failures as tagged maps (such as `{:ok value}` / `{:error {:reason …}}` or anomaly maps with `:cognitect.anomalies/category`) so callers branch on data without catching exceptions.
  Reserve `ex-info` and `try`/`catch` for bugs and the shell's I/O boundary, where the shell prints diagnostics and sets exit codes.
- **Validate at boundaries:** validate external inputs (HTTP payloads, CLI flags, config files, queue messages) at the shell boundary with explicit Malli or `clojure.spec` schemas before passing data into the core.

## Babashka specifics

- **Built-in libraries over shelling out:** use Babashka's bundled libraries (`babashka.fs`, `babashka.process`, `cheshire.core`, `clj-yaml.core`, `clojure.edn`, `clojure.java.io`, `clojure.string`) instead of spawning `jq`, `sed`, `awk`, `find` or `python`.
  See `design-hygiene-parsers-over-regular-expressions` for choosing a format parser over regular expressions.
- **Nix-pinned dependencies:** provide Babashka and any extra dependencies through Nix rather than `:deps` in `bb.edn`, so scripts run offline and reproducibly with no runtime Maven downloads; see `nix-clojure`.

## Testing and review

- **Test the core directly:** call core functions on plain values with `clojure.test`, needing no temporary directories, patched clocks or subprocess mocks.
  Keep filesystem and subprocess tests focused on the shell boundary.
- **Reviewing:** flag I/O, clock reads or `atom`/`volatile!` inside core namespaces, exceptions used for expected core failures, unvalidated external input crossing into the core, shelling out where a Babashka built-in exists, and `:deps` in `bb.edn`.
  For syntax, data modelling and naming conventions, apply `clojure-hygiene-idiomatic-style`.

## When to apply

- Designing or refactoring a Clojure, ClojureScript or Babashka module's core/shell boundary.
- Writing or reviewing a Babashka script or a Clojure core namespace and its tests.

## Related skills

When one of these applies and it's in your skill listing, load it without asking.
If it isn't in your listing, tell the user which skill is missing and ask whether to install it from the same collection this skill came from; don't apply it from memory.

- `clojure-hygiene-idiomatic-style`: idiomatic Clojure syntax, plain-data modelling, threading macros, namespace hygiene and formatting.
- `design-hygiene-parsers-over-regular-expressions`: using a format's parser and serializer instead of regular expressions or shell text tools.
- `nix-clojure`: packaging Clojure and Babashka with Nix and pinning dependencies in flakes.
