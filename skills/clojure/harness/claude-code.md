# Claude Code harness specifics

_Harness-specific behaviour for running the `clojure` skill in Claude Code._

## Edit hook for brackets and formatting

Where a project installs a Claude Code edit hook that repairs balanced brackets and formats with `cljfmt`, that hook runs automatically around file edits.
Make semantic edits with the edit tool and let the hook handle bracket repair and indentation rather than manually counting parentheses or running a script over source files.

## Preferences injection

Claude Code executes the `!` command span in `SKILL.md`'s `## Your preferences` section at skill-load time, substituting `${CLAUDE_SKILL_DIR}` (preserving symlink paths) and `${CLAUDE_PROJECT_DIR}`.
The user-level file (`~/.agents/skills/clojure.preferences.md`) loads first and the project-level file (`.agents/skills/clojure.preferences.md`) loads second so project settings override user defaults.
