# Plan format

**Plans home** holds every spec, plan and STATE file, outside any checkout. Read the `Plans home:` line in the project's memory (CLAUDE.md, AGENTS.md or MEMORY.md). With no such line, use `~/.claude/plans/<repo name>/` and add the line.

**Lanes.** S: the diff fits one sentence; no files. M: one PR; `<slug>-plan.md`. L: several PRs; `<slug>-spec.md`, `<slug>-plan.md`, `<slug>/STATE.md`. One kebab-case `<slug>` per piece of work.

**Approval.** Every file starts at `approved: false`, and any edit sets it back to `false`. It turns `true` only when I say "approve". On "approve" with Open questions left, ask them, write my answers in, empty the section, then set `true`.

## Plan: `<slug>-plan.md`

How, self-contained for a fresh session: exact paths, never a reference to a chat. Frontmatter: `approved`, `base` (branch point; L: slice 1's base), `lane` (M or L), `spec` (the approved spec, when used), `ticket` (M: the ticket key, or `-`). Sections:

1. **Goal**: two to four sentences.
2. **Steps** (M): ordered, with paths and the behavior a test proves. **Slices** (L): one `### Slice <n>: <branch> on <base>` per slice, with what it delivers end to end, paths, and acceptance. Each step or slice names its test's seam and what it fakes (for example, the API at the network); slices take seams from the spec's Testing.
   - Assign each behavior to the highest seam that proves it; a consuming module's test covers only its wiring.
   - A slice adds only what its own acceptance check uses.
   - When a slice adds a library and its first user and the PR grows too big to review, land the library first.
   - Each asset the plan names loads in the environment the change is verified in.
3. **Extra checks**: commands only this work needs, beyond the repo's usual lint, types and tests; empty when none.
4. **Out of scope**.
5. **Open questions**.

## STATE: `<slug>/STATE.md` (L only)

```markdown
# <slug> STATE

| Slice    | Wave | Branch           | Base             | Acceptance       | Size | Ticket  | PR | status |
| -------- | ---- | ---------------- | ---------------- | ---------------- | ---- | ------- | -- | ------ |
| 1 <name> | 1    | feature/<name>-1 | origin/main      | <one-line check> | S    | ABC-123 |    | todo   |
| 2 <name> | 2    | feature/<name>-2 | feature/<name>-1 | <one-line check> | S    | -       |    | todo   |
```

One row per slice in build order.

- Wave: the slices built at the same time, each in its own session. A slice's base slice sits in an earlier wave. At most 3 slices per wave unless I choose more.
- Base: the plan's `base` when the slice builds on no other slice, else that slice's Branch, with no `origin/`.
- Size: S or M. Ticket: the slice's ticket key, or `-`.
- status: `todo`, then `building` once a session claims the slice, `pr` once its PR opens, `landed` once it merges.

Several sessions write STATE.md at once. Change only the cells you mean to, with Edit, right after you read the file, and keep each row's current status in the Edit's old string. When the Edit fails, read the file again and check the rule still holds before you retry.
