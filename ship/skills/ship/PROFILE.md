# Repo profile

A profile is a per-repo cache, kept outside the checkout so team repos stay untouched. The environment is the source of truth. The profile records only what costs real work to find out: which command actually runs, the ports, how to verify, how to land, and gotchas no file states. Where the repo's docs already say it, the profile points there (`check: see AGENTS.md "Done"`) rather than copying.

## Scope

A **scope** is the unit that owns setup and checks:

- **Workspace root.** When the root has `pnpm-workspace.yaml`, a `workspaces` field in `package.json`, `go.work`, a `[workspace]` in `Cargo.toml`, or the like, the root is the single scope. Its packages are not scopes of their own.
- **Nested projects.** Otherwise, a scope is the nearest directory at or above the touched paths that holds a manifest from the table below. A Go service at the root with a Godot game in `game/` makes two scopes. Most repos have one scope: the root.

Each scope gets its own profile at `<project dir>/profiles/<scope path with / as -, root as root>.md`. When the work spans scopes, load each one, and run setup, checks and verification per scope. Inside a scope, **apps** are the things a user runs (a site, a game, a CLI). Each app carries its own `kind`, `dev`, `port`, `verify` and `budget`; libraries need no entry.

## Build it

Work inside the scope. Root files count only when the scope has none of its own.

1. Read the repo's `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, the dev section of the README, and the names of its skills and scripts (`.agents/skills/`, `.claude/skills/`, `.agents/scripts/`). A verification skill there is that app's `verify`. A worktree script there is `worktree`.
2. Read the CI config (`.github/workflows/`, `.gitlab-ci.yml` and similar). The commands CI runs are the checks that matter. When CI runs one command that is the definition of done (`pnpm verify`, `make ci`), that is `check`. Note how long each step takes there.
3. Detect the stack. A `Makefile`, `justfile` or `Taskfile.yml` target beats a guess from the manifest.

   | File | Candidates |
   | --- | --- |
   | `package.json` | its `scripts`. Lockfile picks the runner: `pnpm-lock.yaml` pnpm, `yarn.lock` yarn, `bun.lock*` bun, else npm |
   | `Cargo.toml` | `cargo test`, `cargo clippy -- -D warnings`, `cargo check` |
   | `go.mod` | `go test ./...`, `go vet ./...` |
   | `pyproject.toml` | `pytest`, plus `ruff` or `mypy` when configured there |
   | `project.godot` | headless tests: `godot --headless --path . -s <runner>` with GUT or gdUnit4 from `addons/` |
   | `ProjectSettings/ProjectVersion.txt` | Unity: `<editor> -batchmode -nographics -projectPath . -runTests -testPlatform EditMode -testResults <evidence>/unity.xml`. The editor version is in that file |
   | `*.sln`, `*.csproj` | `dotnet test`, `dotnet build -warnaserror` |
   | `build.gradle*` | `./gradlew test`, `./gradlew lint` |
   | `*.xcodeproj`, `Package.swift` | `xcodebuild test -scheme <scheme>`, `swift test` |

4. Run each candidate once, with a timeout of twice its CI duration, or 10 minutes when CI does not show one. Keep the ones that run. A command that fails on a real test failure still counts as running.
5. When a field stays open (two test runners, no known way to start an app, no frame budget for a game), ask once with every open field in one question. Unattended, append it to the questions file and use the default below, or `none`.
6. Write the file in the format below.

## Format

```markdown
---
checked: <YYYY-MM-DD>
scope: <repo-relative path, or .>
---

# <repo> <scope> profile

- remote: <remote name> | none
- host: github | gitlab | other | none
- setup: <command for a fresh worktree, e.g. dependency install> | none
- check: <one command that is the definition of done> | none
- test: <the suite CI runs, or an affected-only form of it>
- test-one: <command with {path}>
- typecheck: <command> | none
- lint: <command> | none
- worktree: <script call with {dir}, {branch} and {base}>; detached <call with {dir} and {ref}> | none
- size: <command printing non-test changed lines against {base}> | numstat
- size-limit: <lines> | none
- base: <remote>/<default branch>, or a local branch when remote is none
- land: pr | local | integrate <branch> | delegate <command>
- land-loop: /land | none
- questions: <path> | none
- apps:
  - <name> at <path>: kind <kind>; dev <command with {port}> | none; port <n> | none; verify <skill> | <command> | VERIFY.md; budget <ms> | none
- notes:
  - <a gotcha the repo does not state, with its reason>
```

Defaults, each checked before you write it:

- `remote`: the upstream of the default branch, else `origin`, else the only remote, else `none`.
- `host`: from the remote URL.
- `base`: `git symbolic-ref --short refs/remotes/<remote>/HEAD`. With `remote: none`, the main checkout's current branch; ask once when that looks like a feature branch. A plan's `base` and a slice's Base always win over this field.
- `size`: `numstat` means `git diff --numstat {base}` summed over paths that are not tests, snapshots or fixtures. Use the repo's own size script when it has one.
- `land`: `pr` when `host: github` and `gh auth status` passes; `local` with `remote: none`; otherwise ask, offering `delegate` with the host's CLI (`glab mr create --draft` for GitLab). Use `integrate` only when the repo's docs or the plan say work lands in an integration branch.
- `land-loop`: `none`, also when the field is missing. Set `/land` only when asked.
- `questions`: the questions file the repo's docs name, else `none` (SKILL.md then picks the path).
- `kind`: how a user meets the app: `web-dom`, `web-canvas`, `game-engine`, `cli`, `service`, `library` or `mobile`. A browser game is `web-canvas`, not `web-dom`.
- `dev` and `port`: required for any `kind` whose verify file starts the app. Slices scan up from `port + n`, so give the apps in one scope ports at least 50 apart.
- `budget`: frame-time target for game kinds, from the project's settings (a frame-rate cap) or docs, else ask.

## Repair it

Repair a field when its command fails as not found or with a usage error, or when a manifest, CI file or script in the scope changed after `checked` (`git log -1 --format=%cs -- <file>` is newer). Rerun only the matching part of "Build it", edit only that field, and update `checked`.
