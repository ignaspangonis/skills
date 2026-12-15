---
name: ship
description: 'Build an approved plan or a one-sentence task in any repo: test-first, verified, reviewed, landed.'
disable-model-invocation: true
---

One call takes one plan, one slice of an L plan, or one S task from a branch to a landed change, in any repo and stack. The process lives here; everything repo-specific lives in the repo **profile**. An orchestrator or subagent may read this file and follow it with the same arguments.

## Rules for every step

- Each step ends on a **Done when** line. When a step cannot meet it, **stop**: name the step, what failed, and the last command output.
- **Cap.** Unless a step says otherwise, a failing command or behavior gets the first attempt plus two repairs, then you stop. A TDD cycle that moves to a new behavior starts a new cap.
- **Checked HEAD.** A check result belongs to the commit it ran on. Any code change after a check makes that result stale: commit the change and rerun the checks it touches. Review and land start from a clean tree, and the report names the SHA that was checked.
- **`none`** in the profile means the capability does not apply: skip it, record it as not applicable, and leave it out of every Done-when line.
- **Checks** means the profile's `check` when it has one, else its `test`, `typecheck` and `lint`.
- **Detached worktree.** Make it with the profile's `worktree` detached call when it has one, else `git worktree add --detach <path> <ref>`. Then run `setup` in it. Remove it when done.
- **Subagent.** When you cannot start a subagent (you already are one, or the harness has none), run steps 7 and 8 inline and keep only the summary they would have returned.

## Unattended mode

On when the arguments include `--auto`, when the caller says no human is watching, or when you cannot ask questions. In it:

- Each **ask** below takes the default it names. A question with no default goes to the **questions file**: the profile's `questions`, else `<plans home>/<slug>/QUESTIONS.md`, else `<evidence>/QUESTIONS.md`. Append it with the step and the options, then continue when the work allows, else stop.
- Each **stop** is a **block**: write the step, the reason and the last output to `<plans home>/<slug>/blocked/<n>.md` (M plan: `blocked/plan.md`; S task: `<evidence>/blocked.md`), set an L slice's STATE status to `blocked`, and end the run.
- Save the final report to `<evidence>/report.md` as well.

Interactive runs ask with the options picker and stop by reporting.

## Paths

- `<main checkout>`: the first entry of `git worktree list --porcelain`.
- `<project dir>`: `~/.claude/projects/<main checkout, each non-alphanumeric char → ->/`.
- `<remote>`: the profile's `remote`. `<base-sha>`: `git rev-parse <base>` after the latest fetch.
- **Evidence folder**: `<plans home>/<slug>/evidence/<n or plan>/` for plan work, else `<project dir>/evidence/<branch with / as ->/`. Everything this skill saves goes there.

## 1. Load the work

- **`/ship <slug>`**: read `<plans home>/<slug>-plan.md`. The `write-plan` skill's `FORMAT.md` defines the plans home, the plan and STATE. Stop when the frontmatter lacks `approved: true`. For `lane: L`, start the next wave (below).
- **`/ship <slug> <n> [claimed]`**: slice n of an L plan, checked the same way. Its branch, Base and acceptance come from its row in `<slug>/STATE.md`. By status:
  - `todo`: ready when its Base is a plain ref (`origin/main`), or names another slice whose PR is open or merged, or that is `landed`. A Base slice that is `blocked`, or whose PR closed unmerged while its status is not `landed`, blocks this one. With `land: integrate`, a Base slice is ready only when it is `landed`, and `<base>` is then `<remote>/<integration branch>`. Not ready: name what it waits on and stop. Ready: claim it before any other write, with one Edit from `todo` to `building`. When that Edit fails because the status changed, another run claimed it: say so and end the run.
  - `building`: with `claimed`, the caller claimed it for you: go on. Without, another run may own it: ask "Resume" or "Leave it" (default). To take over a crashed run's slice, Resume, or rerun with `claimed`.
  - `pr`: when its PR is merged, set `landed`, say so and stop. Otherwise as `building`.
  - `blocked`: say so with the reason from its `blocked/<n>.md`, and stop. Unblocking is the caller's call.
  - `landed`: say so with its PR and stop.
- **`/ship "<task>"`**: an S task. You must be able to state the diff in one sentence. Otherwise stop and ask for a plan.

  "Leave it" and a lost claim end the run without writing anything: they are not blocks.

**Next wave**, for `/ship <slug>` on an L plan. Build nothing here. Take the lowest wave with a `todo` slice; with none, say so and stop. When an earlier wave still has a `building` slice, or a `todo` slice of this wave is not ready, name it and stop. Otherwise set every `todo` slice of the wave to `building` in one Edit, start each as a run of `/ship <slug> <n> claimed`, list them, and stop:

- Desktop app: `start_session` with `initiation: "user_asked"`, `context: "fresh"`, `effort: "medium"`, `use_worktree: false`, `title: "<SLUG> | <n> <name>"`, and the prompt "Invoke the `ship` skill with the Skill tool, args `<slug> <n> claimed`, and follow it." When the app refuses, propose each as a card (`initiation: "own_initiative"`) with the same fields.
- Elsewhere: print `claude --effort medium "/ship <slug> <n> claimed"` per slice, each in its own `bash` block.

**Done when** you can state the behavior to build, the check that proves it, and the paths it will touch.

## 2. Profile

Load the profile with [PROFILE.md](PROFILE.md). It builds the profile when missing and repairs stale fields. The repo's own `AGENTS.md`, `CLAUDE.md` and skills win over the profile wherever they disagree.

**Done when** each touched scope has a profile that names `remote`, `host`, `setup`, `check`, `test`, `test-one`, `typecheck`, `lint`, `worktree`, `size`, `base`, `land`, `land-loop` and `questions`, and an `apps` entry for each app the work touches, each a value or `none`.

## 3. Preflight

1. Stop when this is not a git repo. `git fetch <remote>` unless `remote: none`.
2. `<base>`, in order: the slice's Base, the plan's `base`, the profile's `base`. When the Base names another slice's branch: while that PR is open, use `<remote>/<that branch>`; once it merged or landed, use that slice's own resolved base. Resolve again after each fetch.
3. Branch: the slice's Branch, else a name from the `git-conventions` skill.
4. **Resume check.** Look for the branch in `git worktree list --porcelain`, in local refs, in `<remote>/<branch>`, and, on `host: github`, in `gh pr list --head <branch> --state all`. When any exists: for a slice, step 1 already settled who owns it, so resume; otherwise ask "Resume" (default) or "Leave it" (stop). On Resume, keep uncommitted changes and skip each step whose Done-when line already holds at the current HEAD.
5. Checkout. Pick the first that applies:
   - A worktree already has the branch: work there.
   - No branch, and this session is in a non-main worktree with a clean tree: `git switch -c <branch> <base>` in place.
   - The profile's `worktree` script: run it as its entry says. It may wire things a bare worktree lacks (ignored asset folders, env files).
   - Only a local branch: `git worktree add <dir> <branch>`.
   - Only `<remote>/<branch>`: `git worktree add <dir> -b <branch> <remote>/<branch>`.
   - No branch: `git worktree add <dir> -b <branch> <base>`.

   `<dir>` is `<main checkout>/.claude/worktrees/<branch with / as ->` when `git check-ignore -q` confirms that path is ignored, else `<main checkout>/../<repo name>-worktrees/<branch with / as ->`. Run `setup` in the checkout unless the worktree script already did.
6. Ports, for each touched app with a `port`: scan upward from `port + n` for slice n, else from `port`, for the first port where `lsof -t -iTCP:<port> -sTCP:LISTEN` prints nothing, at most 20 tries. Use those ports everywhere below.

**Done when** you are on the branch in its own checkout, `setup` exited 0, and the ports are free.

## 4. Baseline

Record what already fails on `<base-sha>`, so this change is never blamed for it. Run the checks on a tree at exactly `<base-sha>`: the fresh branch itself when it has no commits yet, else a detached worktree at `<dir>-base` on `<base-sha>`. Save each output to `<evidence>/baseline-<name>.txt`, starting with the base SHA, the command and its exit code.

Reuse a saved baseline only when its SHA and command match. A check that fails here is **pre-existing**: list it and leave it out of scope. A failure counts as pre-existing only when the same check fails in the baseline. When a command cannot run at all (missing tool, wrong flags), repair that profile field with PROFILE.md.

**Done when** the checks ran on `<base-sha>` and the pre-existing failures are listed (often none).

## 5. Build test-first

Use the `tdd` skill, plus the repo's own testing skill when it has one. With a plan, its seams and fakes are agreed: do not ask to confirm them again. For an S task, pick the one public seam that shows the behavior, and name it in the report.

1. **Red first**, for plan work: write the acceptance test, run it, and save the output to `<evidence>/red.txt`. It must fail on the assertion about the behavior; a compile or import error proves nothing, so add the stub it needs to reach the assertion. Commit the test on its own and keep that SHA for the report.
2. Sort the behavior into two kinds:
   - **Testable**: rules, state, data, math, parsing, anything with an output you can assert. Test it first.
   - **Observable-only**: rendering, animation, layout, timing, game feel. List it for step 7, each with its expected observable (what a user would see). It gets no stand-in test (no snapshot of a canvas, no test that only proves a draw call happened).
3. Build in red-green cycles, running `test-one` on the file in front of you.
4. Run the `simplify` skill on the diff, unless it is under about 20 lines, snapshots excluded. Then run the checks and the plan's Extra checks, and commit.
5. **Size.** Count the non-test lines changed against `<base-sha>` with the profile's `size`. The limit is the plan's, else `size-limit`, else none. Over the limit: interactive, propose a split or say in one line why the diff is one change; unattended, stop.

**Done when** the work is committed, the tree is clean, the checks at HEAD show no failure missing from the baseline, and the size is within the limit.

## 6. Prove the test guards the fix

For an S bug fix (a `fix/` branch, or a bug in the task), from a clean tree:

1. `git diff <base-sha> -- <changed non-test paths> > <evidence>/fix.patch`
2. `git apply -R <evidence>/fix.patch`, run the new test, and save its output to `<evidence>/revert-proof.txt`. It must fail on the assertion about the bug, never on a compile or import error.
3. `git apply <evidence>/fix.patch` and run the test again.

When the test still passes with the fix reverted, the test is wrong: fix the test, not the proof. Plan work skips this step: its red-first commit is the proof. S features skip it too.

**Done when** the test failed with the fix reverted and passed after, and `git status --porcelain` is empty.

## 7. Verify

Prove each behavior a user would see: the plan's acceptance, or the S task, plus the observable-only list from step 5. For each touched app, use its `verify`: the repo's own verification skill or command, else [VERIFY.md](VERIFY.md) for its `kind`. Skip this step when the change has no observable behavior (an internal refactor, a library change with no new API), and say so.

Run it in a subagent on a cheaper model, so browser and log output stay out of this session (in Claude Code: `Agent` with `model: "sonnet"`). Its prompt names the checkout, the HEAD SHA, `<base-sha>`, the app and its port, the method, the evidence folder, and each behavior with its expected observable. It gives this skill's folder as an absolute path, and says: "Read `VERIFY.md` in that folder and `verify/<kind>.md` next to it, and follow their rules on oracles and base runs. Return under 150 words: passed, failed or unproven for each behavior, with its evidence file, and every console, runtime or log error you saw."

On a failure, fix the code here, then follow the checked-HEAD rule before a new subagent, at most 3 rounds. **Unproven** is a valid result: report it with its reason and never round it up to passed. When most behaviors come back unproven because the repo has no way to drive the app, recommend `pstack:create-verification-skill` in the report.

**Done when** each behavior is passed, or unproven with a reason, none failed, and the results name the current HEAD.

## 8. Review

Run the `code-review-gpt` skill in a subagent on a cheaper model, so the review's reads stay out of this session (in Claude Code: `Agent` with `model: "sonnet"`). The subagent only drives the review; `code-review-gpt` runs it on GPT. Its prompt names the checkout, the branch, `<base-sha>`, the plan path (none for S) and the lane (S for a task, M for an M plan, the slice's Size for a slice), and says: "From <checkout>, run the `code-review-gpt` skill with <plan path> as the argument, `<base-sha>` as the fixed point and lane <lane>. When its claudex preflight fails, stop and return `claudex down: <its message>` as the first line. Edit no code and commit nothing. Return under 200 words: the model line, each kept finding as one line with its axis and `file:line`, and the report path."

On `claudex down`: interactive, show the message and ask "Retry", "Use Sonnet" (rerun the subagent with "use sonnet" added) or "Skip review"; unattended, block with that message so the caller can retry later.

Read the cited lines. Fix the findings that hold up in one round, then follow the checked-HEAD rule. When a fix changes observable behavior, rerun its step 7 check. Note each other finding in one line.

**Done when** each finding is fixed or noted, the tree is clean, and the checks at HEAD match the baseline.

## 9. Land

**Push.** Right before each push, `git fetch <remote>`, and merge `<remote>/<branch>` when it has commits the branch lacks. When the Base slice's PR merged or landed since the last push, merge the new `<base>` too; on a conflict the plan does not settle, stop. When that PR was squash- or rebase-merged on `host: github` (its merge commit has one parent), first run `STACK_REMOTE=<remote> <skill dir>/scripts/stack-catchup.sh --merged <that PR>` from the checkout, where `<skill dir>` is this skill's folder: exit 1 is a conflict to resolve, commit and rerun; exit 2, stop. Rerun the affected checks when a merge brought commits. Never rebase or force-push. When the push is rejected, do this again, at most 3 times.

**PR**, for `pr` and `integrate`, on `host: github`: write it with the `writing-prs` skill, leaving out its team line in a repo without `CODEOWNERS`. Check the base branch exists on `<remote>`, then open it as a draft with `gh pr create --draft --base <base branch name>`, or reuse the PR the resume check found. For an L slice, write the PR number into STATE.md and set its status to `pr`. Then, when no slice of this or an earlier wave is `todo` or `building` and a later wave has a `todo` slice, say `Wave <w> ready: run /ship <slug>`.

**CI.** In the Claude desktop app, when you are not a subagent and the mode is `pr`: `get_status`, then `bind_pr` when it does not list this PR, and let Auto-fix watch it. Otherwise poll `gh pr checks <n>` for the head commit in the background, at most 30 times, 60 seconds apart. Rerun a failing check once before you treat it as real: one that passes on rerun is flaky, so report it and leave it. Fix failures this branch caused, following the checked-HEAD rule, at most 3 rounds. A PR with no checks has the local checks at HEAD as its CI.

Then follow the profile's `land`:

- **`local`**: stop at the commits; skip Push, PR and CI.
- **`pr`**: Push, PR, CI. With `land-loop: /land`, run the `land` skill on the PR in place of CI until its exit criteria hold, then set an L slice to `landed`. The PR stays a draft: a human marks it ready and merges it.
- **`integrate <branch>`**: the work lands in an integration branch, not the default one. Push, PR (based on `<branch>`), CI. Once CI is green at HEAD and every earlier step's Done-when holds, squash it in:
  1. `git fetch <remote>`, then make a detached worktree at `<dir>-integrate` on `<remote>/<branch>`. Detached, so it never touches a checkout that has `<branch>` open. In it, `git merge --squash <your branch>`, and commit with the PR title and number.
  2. Run the checks there. A failure that the baseline lacks: remove that worktree and stop.
  3. `git push <remote> HEAD:<branch>`. When rejected, remove the worktree and go back to sub-step 1, at most 3 times.
  4. Remove the worktree. Comment the squash SHA on the PR, close it, and set an L slice's status to `landed`.
- **`delegate <command>`**: the repo has its own landing flow (a GitLab merge request, a team `/land`). Push, then run that command and follow it.

**Done when** the mode's last action finished: the commits exist, the draft PR is open with CI green or handed to Auto-fix, `/land` exited, the squash is pushed to the integration branch, or the delegated command finished.

## Report

- The PR link or the squash SHA, or the branch and its checkout, and the checked HEAD SHA.
- The seam, for an S task.
- Pre-existing failures from the baseline.
- The red-first commit and `red.txt`, or the revert-proof path.
- Each verified behavior with its result. List the unproven ones with the steps to check them by hand.
- The review model line, and each finding noted but not fixed.
- Questions appended to the questions file.
- The evidence folder, and any profile created or repaired.
