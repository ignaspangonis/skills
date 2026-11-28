---
name: write-plan
description: 'Turn an approved spec, or work described in chat, into a plan a fresh session can build.'
disable-model-invocation: true
---

[FORMAT.md](FORMAT.md) defines the plans home, lanes, approval, the plan and STATE.md. Read it first and follow it. You write plan files only.

## 1. Load the work

- **`/write-plan <slug>`:** read `<plans home>/<slug>-spec.md`.
- **No slug:** the work in chat is the input. Pick a slug and say it.
- When `<slug>-plan.md` exists, this is a **revision**: read it and STATE.md first. When the spec changed after the plan, say so.

## 2. Set the lane

Say the lane and why in one line, then:

- **S:** write nothing. Tell me to build it directly and stop.
- **M:** plan from the chat, or from the spec when one exists.
- **L:** needs a spec.
- A spec that is missing (L) or has `approved: false` (M or L): tell me to write or approve it with `/write-spec <slug>` and stop.

## 3. Explore

Read the code each step or slice touches. Done when every step (M) or slice (L) names exact paths and one behavior a test proves at a named seam, and a fresh session with no chat could build it from the plan alone.

Look for a **prefactor**: make the change easy, then make the easy change. It goes first, as step 1 or slice 1.

When the work is tracked in tickets (Jira, Linear, GitHub issues), find the ticket for each slice (L) or for the plan (M): from the spec, the chat, or the epic's children. Ask me for any you cannot find. `-` means no ticket.

## 4. Cut slices (L only)

Cut **tracer bullets**: each slice is a narrow, complete path through every layer it touches, from data to UI and tests.

- One slice is one PR that I can test end to end on its own.
- One slice fits one build session. Cut a bigger one again.
- A **wide refactor** (one mechanical change that breaks call sites across the codebase) goes **expand–contract**: expand (add the new form beside the old), migrate callers in batches sized by blast radius, contract (delete the old form). Each phase is its own slice and keeps CI green.

Suggest **waves**: the slices that can be built at the same time, each in its own session. Put each slice in a later wave than its base slice, at most 3 slices per wave unless I choose more. A slice gets code only from its Base branch. When it needs code from two slices, chain them: base the second on the first and move it to a wave after the first, then base the slice on the second. The plan heading and the STATE Base cell name the same base.

Show me the slices grouped by wave, one line per STATE row plus its ticket and what it delivers:

```
Wave 1: 1 auth-api (ABC-1), 3 copy-tweaks (ABC-3)
Wave 2: 2 auth-ui on 1 (ABC-2), 4 settings on 3 (ABC-4)
Wave 3: 5 cleanup on 4 (ABC-5)
```

Ask:

- Does the granularity feel right, too coarse or too fine?
- Does each base only depend on slices that truly gate it?
- Should any slices merge or split?
- Do the waves match how you want to review?

When I move a slice into the same wave as its base slice, or an earlier one, say why it cannot start there and keep it a wave later.

Iterate until I agree. Write files only after that.

## 5. Write

Write `<slug>-plan.md`, and for L, `<slug>/STATE.md` with the agreed waves and every status `todo`. In a revision, change only `todo` rows and their slices in the plan; keep every other row and its slice as is.

Print the paths and stop for my review.

## 6. Review

- **Change requests:** edit the plan, and STATE.md when slices change. Print the paths again.
- **"approve":** approve as FORMAT.md says, then tell me to start building, best in a fresh session. For L, one session per slice, a wave at a time.
