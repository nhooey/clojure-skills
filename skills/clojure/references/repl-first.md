# Clojure, REPL-first

_Work in the REPL from the bottom up, and let tools check what reading the code can't: a running REPL answers what a function takes and returns in a second, while a full build takes minutes._

Use the project's dev-shell commands (`menu` lists them, and each accepts `--help`) or the commands in the preferences file rather than the long forms they wrap.
If the nREPL isn't running, start it once in the background and keep it running.

## The loop

1. **Find out before writing.**
   Evaluate the functions to be changed in the nREPL, on real or seeded data, to inspect their inputs and outputs.
   Use `clj-nrepl-eval`, where the dev shell provides it, to evaluate forms with automatic bracket repair.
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
   Run `clj-kondo` over all source directories.
   It takes about a second and catches what a REPL hides: a REPL retains old definitions, so a renamed or deleted var still resolves there until a fresh build fails.
7. **Test.**
   Run tests through the REPL so they exercise reloaded code and fail on regressions; for ClojureScript, also run JS-side tests and compile the app.
8. **Build once, at the end.**
   A full build (such as `nix build`) compiles from scratch and takes minutes: use it as the final check, not for iterative error discovery.
   Restart the app from that build to verify it whole.

## Types at boundaries

Public functions that cross a boundary (an API handler, a queue consumer, a module's entry point) carry a Malli function schema beside them: `(m/=> name [:=> [:cat …] ret])`.
With `(malli.dev/start!)` in the dev `user` namespace, the REPL checks calls against those schemas and emits type metadata for `clj-kondo` to lint against.
