# Functional core in Clojure and Babashka

_A program is a functional core of pure functions over immutable data, wrapped in a thin shell at the edges that performs input and output._

## Core and shell boundary

- **Pure core, thin shell:** core functions accept plain values and return plain values.
  Reading files, the clock, environment variables, processes, or the network, as well as printing, writing, and exiting, belong strictly in the shell at the edge.
- **No mutable state in the core:** confine `atom`, `ref`, `agent`, and `volatile!` to the effectful shell.
  Never use an `atom` or `volatile!` as a local mutable variable inside a pure function, and reserve `do` and `doseq` for side effects in the shell.
- **Errors as values in the core:** return expected failures as tagged maps (`{:ok value}` / `{:error {:reason …}}` or anomaly maps with `:cognitect.anomalies/category`) so callers branch on data without catching exceptions.
  Reserve `ex-info` and `try`/`catch` for bugs and the shell's I/O boundary, where the shell prints diagnostics and sets exit codes.
- **Validate at boundaries:** validate external inputs (HTTP payloads, CLI flags, config files, queue messages) at the shell boundary with explicit Malli or `clojure.spec` schemas before passing data into the core.

## Babashka specifics

- **Built-in libraries over shelling out:** use Babashka's bundled libraries (`babashka.fs`, `babashka.process`, `cheshire.core`, `clj-yaml.core`, `clojure.edn`, `clojure.java.io`, `clojure.string`) instead of spawning `jq`, `sed`, `awk`, `find`, or `python`.
  See `design-hygiene` for choosing a format parser over regular expressions.
- **Nix-pinned dependencies:** provide Babashka and extra dependencies through Nix rather than `:deps` in `bb.edn`, so scripts run offline and reproducibly with no runtime Maven downloads; see `nix-flakes`.

## Testing and review

- **Test the core directly:** call core functions on plain values with `clojure.test`, needing no temporary directories, patched clocks, or subprocess mocks.
  Keep filesystem and subprocess tests focused on the shell boundary.
- **Review checklist:** flag I/O, clock reads, or `atom`/`volatile!` inside core namespaces, exceptions used for expected core failures, unvalidated external input crossing into the core, shelling out where a Babashka built-in exists, and `:deps` in `bb.edn`.
