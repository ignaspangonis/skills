---
name: land
description: Own the post-push loop on a PR. Watch CI, triage review-bot comments, fix real issues, repeat until every blocking check is green. No check-ins. Use right after opening a PR, or when I ask to land one.
argument-hint: "[pr-number] (defaults to the PR for the current branch)"
---

Take the PR **$ARGUMENTS** (if empty, resolve it from the current branch with `gh pr view --json number`) to a landable state without involving me. Do not end your turn to report "CI is running" or "expect more bot comments". That is the babysitting this skill exists to remove. One exception: when the app's Auto-fix is on, end the turn after each push with no report. Its wake-up starts the next pass, so keep following this skill on every wake-up until the exit criteria hold.

Terms used below:

- `<n>`: the PR number. `<branch>`: its head branch. `<base>`: its `baseRefName`, read fresh each time, since GitHub retargets a stacked PR once its base PR merges.
- `<main checkout>`: the first entry of `git worktree list --porcelain`.
- `<notes>`: `<main checkout>/.claude/land/`. Keep it out of git (add it to `.git/info/exclude`).

## Screenshots gate

Before the loop, check the `## Screenshots` section of the PR body when the diff changes what a page renders. It passes when it holds an uploaded image (`https://github.com/user-attachments/assets/...`), or a single `No visual change: <reason>` line and the diff truly renders nothing different (types, test ids, a pure move). When a diff that says `No visual change` adds a new component file, warn me unless the PR is a refactor.

On FAIL, capture Before and After shots with your screenshot skill or browser tools and add them as the `writing-prs` skill says. When you cannot capture or upload them, keep going and list the gap at the top of the final report.

## Security gate

Before the loop, after the screenshots gate, review the PR head once:

1. Look for `<notes>/<branch with / as ->-security-<sha>.md` where `<sha>` is a commit on this PR (`git merge-base --is-ancestor <sha> HEAD`, and not on `origin/<base>`). When one exists, the PR is already reviewed: read that report and skip to step 3.
2. Run the `security-review` skill on `git diff origin/<base>...HEAD` and save its findings to `<notes>/<branch with / as ->-security-<full HEAD sha>.md`, or `No findings.` when there are none. Without that skill, review the diff yourself for injection, auth and access checks, secrets, unsafe deserialization, and XSS, and say so in the report.
3. Triage each finding like a bot comment: verify it in the code, then fix it as a fixup commit or note why it does not apply in the report.

## Stack

A PR is stacked when its base is not the default branch, or when it is the base of another open PR. Move changes along the stack by merge, never by rebase.

- **Down, before the gates and the loop, and before each push:** `git fetch origin`, then:
  1. Merge `origin/<branch>` when it has commits the local branch lacks: a land Up from the base PR pushes there, even after the base PR merged.
  2. When GitHub retargeted this PR away from a base PR that was squash- or rebase-merged, record that merge first, or step 3 replays its commits as conflicts. Find the base PR with `gh pr list --head <old base branch> --state merged --json number`, then read `gh pr view <m> --json mergeCommit,headRefOid`. With `M` its merge commit, `H` its final head, and `P` the commit on the default branch just before its commits landed (`M~1` for a squash, `M~<its commit count>` for a rebase):
     ```bash
     git merge --no-edit -m "Merge the final head of #<m>" <H>
     git merge --no-edit -m "Merge the base of #<m> before it merged" <P>
     git merge --no-edit -s ours -m "Record #<m> as merged" <M>
     ```
     Skip it when `M` is already an ancestor of `HEAD`. Resolve any conflict, commit, and continue.
  3. When the PR is stacked or step 2 recorded a merge, merge `origin/<base>` when it has commits the branch lacks.

  When Down merged commits, validate (Loop step 6), then push before the loop.
- **Up, once the exit criteria hold:** for each open PR in `gh pr list --base <branch> --json number,headRefName`, merge `<branch>` into its `<head>`. Another session may be building the head in its own worktree, so build the merge commit without any checkout:
  1. `git fetch origin`. Skip this head when `git merge-base --is-ancestor origin/<branch> origin/<head>` exits 0.
  2. `tree=$(git merge-tree --write-tree origin/<head> origin/<branch>)`. Exit 1 means a conflict: skip this head and report it; its own land run settles it.
  3. `sha=$(git commit-tree "$tree" -p origin/<head> -p origin/<branch> -m "Merge <branch> into <head>")`, then `git push origin "${sha}:refs/heads/<head>"`.
  4. When the push is rejected, go back to step 1. After 3 rejections, skip this head and report it.

  Then run Up for the PRs based on each head you pushed, with that head as `<branch>`.
- On a conflict the plan and the code do not settle, stop and ask me.

## Loop

Repeat until the exit criteria below hold:

1. Wait for CI on the latest commit. If your harness has a PR monitor that wakes you on CI changes (the Claude desktop app's Auto-fix), use it and do not poll. Otherwise poll `gh pr checks <n>` in the background, at most 30 times, 60 seconds apart, until no blocking check is pending. If checks are still pending after 30 polls, report that and stop. A check on a superseded commit stays `in_progress` forever, so never wait on one.
2. Read what is new since your last pass, skipping your own posts (`gh api user --jq .login`). Keep the time of each pass in `<notes>/seen-<n>.txt`.
   - Failing or pending checks: `gh pr checks <n> --json name,bucket,link`.
   - Line comments: `gh api --paginate repos/{owner}/{repo}/pulls/<n>/comments`.
   - Reviews with a body: `gh api --paginate repos/{owner}/{repo}/pulls/<n>/reviews`.
   - Conversation comments: `gh api --paginate repos/{owner}/{repo}/issues/<n>/comments`.
3. Triage findings in one `Agent` with `model: "opus"` per pass, whatever model this session runs on. Send it every new bot finding: do not filter, rank or summarize them. Give it the checkout path, `<n>`, `<base>`, and each comment's full body and file:line as fetched. Prompt: "Bot claims are often right about the location and wrong about the rationale. For each finding, verify it empirically (read the code, run the test, reproduce) before you touch anything. Real: fix it and commit a fixup; do not push. Wrong or out of scope: change no code and draft a one-line reply saying why. Fix only what the finding names. Return per finding: real or dismissed, the fixup SHA or the draft reply, in under 150 words." Then act on its verdicts:
   - **Real** → once the fix is pushed, reply `Thanks, <short sha>` and resolve the thread.
   - **Wrong or out of scope** → post its draft reply as pending (see **Pending replies**).
4. Fix every failing blocking check. Failures caused by your own commits are yours.
5. Commit the fixes as fixups on the same branch, then run Stack Down.
6. Validate locally before pushing: the repo's build prep step if it has one, then its type check, the affected tests, and the linter on touched code.
7. Push. When the push is rejected, go back to step 5, at most 3 times, then stop and report it. Never rebase or force-push a pushed PR. Go back to step 1.

## Blocking vs non-blocking

Blocking, must be green: type checks, lint, unit tests, builds, deploy previews, review-bot checks, and any check the repo marks required.

Out of scope: e2e test runs. A red e2e check never blocks the exit criteria and never appears in the final report. An e2e lint check is lint, so it blocks.

Non-blocking, report the status, do not block on it, do not chase flakes: anything `skipping`, and optional checks unrelated to the diff.

## Exit criteria

Stop when all six hold:

- Local `HEAD` is the PR head, and the screenshots gate passes on it.
- Every finding in the security report is fixed or noted.
- Every blocking check passes on the latest commit.
- Every legitimate bot finding is either fixed or has a pending reply explaining the dismissal.
- No new comments have landed since your last pass.
- Stack Up has run.

## Pending replies

Put every reply in one pending review. Omitting `event` keeps it pending:

```bash
gh api -X POST repos/<owner>/<repo>/pulls/<n>/reviews --input - <<'JSON'
{"comments":[{"path":"src/file.ts","line":118,"side":"RIGHT","body":"..."}]}
JSON
```

Confirm the response says `"state": "PENDING"`. Never use `gh pr review`: it submits at once, and a submitted review cannot be made pending again.

## Boundaries

- **Never submit a review or a reply.** Every reply stays pending, and I press send. Resolving a thread is fine.
- Never merge the PR.
- Do not expand scope: fix what CI and the reviewers flag, nothing adjacent.
- Stop and ask only if you are genuinely blocked: an infra failure you cannot act on, a finding that needs a product decision, or CI that will not run.

## Final report

One block: blocking checks status, each finding with fixed / dismissed-with-reason, commits pushed, the non-blocking failures I should glance at, any screenshot gap, each stacked PR you merged into (each needs its own land run), and each head Up skipped with the reason.
