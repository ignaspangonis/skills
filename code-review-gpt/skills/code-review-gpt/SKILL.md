---
name: code-review-gpt
description: Three-axis code review (Standards, Spec, Design) run on GPT via claudex: gpt-6.3-astra for difficult changes, gpt-6.2-sol for straightforward ones. Use when I ask to review a branch, a PR, or work-in-progress changes.
---

Read `~/.agents/skills/code-review/SKILL.md` and follow it, with the overrides below.

## Guard

Before anything else, check that the original still has the headings `### N. Spawn both sub-agents in parallel`, `Identify the spec source`, `Identify the standards sources` and `Aggregate`. If any is missing, stop and tell me: "code-review changed upstream; code-review-gpt overrides no longer match." Don't guess where to apply them.

## Override: setup and lane

Skip the original's issue-tracker line: do not run `/setup-matt-pocock-skills`, and skip issue references in commit messages.

The arguments may include a lane, `S`, `M` or `L`. For `S`, run only the Standards axis and report Spec and Design as `skipped`.

## Override: model

Pick one model for all axes before the preflight:

- **`gpt-6.3-astra`** for a difficult change: lane `L`, or, with lane `M` or no lane, a diff that does any of these:
  - changes state, data flow, caching, concurrency or error handling
  - adds or changes a public API, a shared lib's interface, or a cross-feature dependency
  - touches auth, payments or data migrations
  - spans several features or libs
- **`gpt-6.2-sol`** for everything else: lane `S`, and simple changes such as copy, styling, config, test-only, or a local fix in one module.

When I name a model, use it. When unsure, pick `gpt-6.3-astra`. Prefix the preflight and every `claudex` call with `CLAUDEX_MODEL=<model>`.

## Override: Design axis

Add a third axis, **Design**. It runs next to Standards and Spec and reports under `## Design`. Don't merge or rerank it with the other two. Standards keeps the rest of the smell baseline. Design goes deeper on structure, which diff-only smell matching misses.

On `M` and `L` lanes, remove Shotgun Surgery, Divergent Change, Middle Man and Speculative Generality from the Standards baseline. Design owns them and checks them against callers, not only the hunk. Otherwise the same issue shows up twice, since axes are never merged. On `S`, Standards keeps the full baseline.

Design prompt:

- The diff path, the commit list, and the spec path if there is one.
- "Read the Glossary and Principles sections of `~/.claude/skills/codebase-design/SKILL.md`, and judge depth with its deletion test. Read each touched source file in full, not only the hunks. Skip generated files and lockfiles. Read tests only for checks 6 and 7. For every new export, grep its callers."
- The checks below, pasted in full.
- The brief: "The author values deep modules and few dependencies, and dislikes nitpicks. A false positive costs more than a miss. Report at most five findings, ordered by how much code the fix would remove. A documented repo convention beats these checks. Skip what lint enforces, such as Nx module boundaries. Skip framework shims (one-line `page.tsx` re-exports, `index.ts` barrels) and components extracted to name a block of JSX that has its own state. Phrase each finding as a question to the author, with the file and line, plus one sentence on the simpler shape. If the design holds up, say so in one line. No findings is a valid result. Under 400 words."

Checks:

1. **Dependencies.** For each new package, new lib or workspace dependency, and new import from another feature or lib:
   - Does it earn its place, or would a few local lines or an existing in-repo helper do?
   - Is it the lightest option? Example: a small fetch hook over a full data-fetching library on components shared by high-traffic pages.
   - Does it point the right way? Shared code must not import feature code. A lib must not reach into another lib's internals instead of its entry point.
2. **Depth.** For each new or widened function, hook, component or type:
   - Is the interface nearly as complex as the implementation? Flag pass-through wrappers, hooks that only rename another hook, components that mostly forward props, and options objects that mirror the internals.
   - Would inlining it into its one or two callers lose nothing? Then it's shallow.
   - Does a caller have to know ordering, flags or internals to use it correctly? Then the knowledge leaks out of the module.
3. **Coupling and cohesion.** Does one change force edits across many modules? Does a module now change for two unrelated reasons?
4. **Colocation.** If this diff adds a helper, type, constant or fixture to a shared `utils`, `types` or lib, and it has a single user, ask whether it belongs next to that user.
5. **Assumptions behind generality.** Apply this only where the code is more general than its callers need:

   - a list or map where every caller passes one item
   - an option or flag that every caller sets the same way
   - a generic type with one instantiation
   - a strategy or config map with one entry
   - state with more states than the UI shows

   Name the assumption and check it against the spec and against the callers you grepped. If both need only the simpler case, ask whether that shape would do. Example: the code supports several selected categories, but the spec and every caller select one. Leave edge-case guards and error handling alone.

6. **Owning scope.** Read each touched file's `scope:` tag in its lib's `project.json`. Flag new state, effects or branches in a `scope:A` file that read `scope:B` models, and tests in A that click through or assert B's UI text. Ask whether it belongs in B behind one export.
7. **One seam per behaviour.** Flag the same behaviour asserted at two seams, unless each test proves a different contract or failure mode.

## Override: spec source

Look for the spec in this order, before the original's list:

1. A plan path passed as the argument.
2. `<plans home>/<slug>-plan.md` (the `Plans home:` line in project memory), with `<slug>` taken from the current branch:
   - Strip the `fix/` or `feature/` prefix.
   - Try the result as-is first, so a standalone branch whose name ends in a number still matches.
   - If no file matches, strip a trailing `-<N>` chain suffix and try again (`feature/item-details-svc-2` → `item-details-svc`).

Then fall back to the original's sources, except its last step: when nothing is found, do not ask me. Skip the Spec axis and name the places you looked.

When the plan has a `spec.md` beside it, note its **Decisions** section for the verify step. Reviewers don't get it.

## Override: standards from the base

Find the standards files as the original says, then review against their versions at the fixed point, so a branch can't loosen its own review. Make the review folder now (`mktemp -d`), save each with `git show <fixed-point>:<path>` into it, and give reviewers those copies. A file that exists only on the branch is not a standard for this review. Note every standards file the diff changes for Coverage.

## Override: spawning the reviewers

Replaces the "Spawn both sub-agents in parallel" step. Run each axis through the `claudex` skill (read-only form), not the Agent tool.

1. Run the `claudex` preflight for the model picked in "Override: model". When it fails, stop and show me its message. Run the axes as `general-purpose` Agent calls with `model: "sonnet"` only when I say "use sonnet".
2. Save the diff once: `git diff <fixed-point>...HEAD > <review folder>/review.diff` and note the path.
3. Build each axis prompt exactly as the original describes (Standards gets the standards files and the full smell baseline; Spec gets the spec). Build the Design prompt as described in "Override: Design axis". Each ends with "Give every finding its `file:line` and quote the line it is about. The diff is at <diff path>."
4. Send the three read-only `claudex -p` calls in one message, each with `run_in_background: true`.
5. If a call fails, stop and show me its error, as in step 1.

## Override: verify

Before aggregating, open the cited line of every finding and check it against the code. Drop a finding when:

- it has no `file:line` or quote
- the quoted code isn't in that file near that line, or the code doesn't have the problem
- it only prefers another approach to one the spec's Decisions section chose with a reason (a real defect inside that approach stays; a Design check 6 finding stays, labelled `challenges spec decision`)

Keep the axes separate and count each drop by reason for Coverage. Done when every finding is kept or counted.

## Override: report

Start the aggregated report with one line per axis naming the model that actually ran it:

```
model: standards=gpt-6.3-astra spec=gpt-6.3-astra design=gpt-6.3-astra
```

Use `sonnet` for an axis I told you to run on Sonnet. Use `skipped` for a Spec axis with no spec, and for Spec and Design on an `S` lane. Design still runs when there is no spec. Its assumption check then asks whether the callers need the general case.

Before the summary, add one Coverage line: drops by reason, and each standards file the branch changes, with "base version used". Write `coverage: nothing dropped` when both are empty.

```
coverage: dropped 3 (no quote 1, not in code 1, settled decision 1); AGENTS.md changed on branch, base version used
```

The closing summary line counts kept findings for all three axes and names the worst finding within each one.

Save the report to `<main checkout>/.claude/review-local/<branch with / as ->.md`, replacing any older one, and show it in chat too. The main checkout is the first entry of `git worktree list --porcelain`.

All other steps stay as the original describes.
