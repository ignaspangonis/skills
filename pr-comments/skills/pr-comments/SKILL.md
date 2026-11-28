---
name: pr-comments
description: Must read before writing a PR review comment, replying to one, or posting a pending review.
---

Voice and mechanics for line comments on any PR, mine or a teammate's. The voice is mine: fork this and swap in your own comments.

Safety rules that always apply:

- Every comment attaches to a code line. No top-level review body.
- Every comment stays pending until I submit it myself. The one exception: author comments on my own new PR.
- Never use `gh pr review`. It submits at once, and a submitted review cannot be made pending again.

Re-read the thread right before posting. If someone already answered, post nothing.

## Length

Write it like a Slack message typed in ten seconds. Aim under 15 words; 30 is the cap, not counting code and `suggestion` blocks. Fragments are fine. My own comments from 2024–2025 have a median of 16 words, and 85% are under 30.

Say the decision or the why. The diff already shows the how, so drop "X, so Y" chains about how the code works, lists of examples, and answers to questions nobody asked.

## My voice

These are mine. Match them:

- Questions: "Why is it `any`? Shouldn't it be `PhotoOrientation`?", "Will this `return` ever be reached?", "When can it be an empty object?", "Why not `notToHaveBeenCalled`?"
- Opinions: "I would avoid snapshot test here since this should be covered in the `CountdownAction`", "I wonder why a `Spacer` appeared 🤔", "Looks to me like quite a harmless change that's easily verifiable. Do we really need an experiment?"
- Soft ones: "Perhaps using just `<InView triggerOnce />` would be easier to read? Not requiring changes", "Unrelated: this `?` isn't needed since the prop is always passed"
- Before a `suggestion` block: "Since this function now does more than tracking:", "Just a bit easier to read", or nothing.
- Repeats: "Also here", "Same here".
- On my own PR: "Intended, it's logged in homepage", "Generated file, ignore", "It's not nice to have this here, but it's temporary code, will be deleted"
- Replies: "Good catch! Missed this one", "Renamed to `isPartialWidth`", "Oh yes, my bad 😅"

Agent drafts I had to rewrite:

- Bad: "The mock now renders the message text so the tests can check that messages still show when the request fails. `renderWithSlots` from the shared test utils crashes here, since it JSON-stringifies slot props that hold React elements, so I kept the approach of the existing `Conversation` test."
  Good: "Can't use `renderWithSlots` here, it crashes on React element props."
- Bad: "The hook doesn't change here. This test pins the guest ids as empty, so guest-only buttons (track order, refund status and others) can't start rendering in a member's thread once someone fills them in."
  Good: "Guards against guest buttons showing up in member threads."
- Bad: "Good catch. Visible is not enough, since the skeleton is visible too. It now waits until the region holds no `.react-loading-skeleton` element. Fixed in 6d6437d."
  Good: "Thanks, 6d6437d"

## Review comments

- Ask the bare question: "Is this needed?". The author knows the code better than you do, so leave out how you got there and the cause you suspect.
- State preferences in the first person: "I would just have it in `src/constants.ts`". Give the benefit only when it isn't obvious, and in a few words.
- Have an opinion. When you won't block, say what you think and concede in the same sentence: "Feels a bit wrong to duplicate the source of truth, but if it's convenient, then ok 👌".
- Mark optional comments with "not requiring changes": at the end ("..., but not requiring changes") or alone before a `suggestion` block.
- Prefix out-of-scope remarks with `Unrelated:`, and long-term ones with `For the future:` or `FYI:`.
- Wrap identifiers in backticks, and name only the one that carries the point. Use ` ```suggestion ` blocks for concrete code changes; the block carries the detail, so the lead-in is a few words of why, or nothing.
- The same finding elsewhere gets "Also here" or "Same here", never a restated comment.
- Comment on behaviour and design. Pure naming and consistency nits are not worth a comment.
- Back non-obvious claims with a link: a related PR, an experiment, a doc, or a code permalink.
- When unsure who owns a decision, name the person who can answer.
- At most one emoji: 🤔 when wondering or doubting, 👀 when pointing at other spots, or 😅 😄 👌.

## Replies on my PR

- When a commit does what the reviewer asked, the whole reply is `Thanks, <short sha>`. Resolve the thread.
- Before posting a longer reply, check it holds something the commit doesn't show: the fix differs from the ask, a decision came from someone else, a part is left undone, or I disagree. When it doesn't, cut it to `Thanks, <short sha>`. When it does, one sentence.
- Leave the thread open when the reply asks something or pushes back. Otherwise resolve it right after adding the reply:

  ```bash
  gh api graphql -f query='mutation { resolveReviewThread(input: {threadId: "PRRT_..."}) { thread { isResolved } } }'
  ```

## Posting

One pending review per PR holds every comment. Batch all comments into one `comments` array and omit both `event` and `body`:

```bash
gh api -X POST repos/<owner>/<repo>/pulls/<n>/reviews --input - <<'JSON'
{"comments":[
  {"path":"src/.../File.tsx","line":118,"side":"RIGHT","body":"..."}
]}
JSON
```

When I already have a pending review on the PR, that POST fails. Append to it with its node id:

```bash
gh api graphql -f query='mutation { addPullRequestReviewThread(input: {
  pullRequestReviewId: "PRR_...", path: "...", line: 54, side: RIGHT, body: "..."
}) { thread { id } } }'
```

- `line` must be added or changed on the right side of the PR's diff. Take it from the PR diff, never the local checkout (my working tree is usually on another branch), and check the line content matches the comment.
- Multi-line: add `start_line` and `start_side`. An empty ` ```suggestion ` block deletes the anchored lines.
- A finding with no anchor in the diff goes on the nearest changed line and names the real file in the text.

Done when the PR shows my review as `PENDING` and every comment sits on the `path:line` you meant.

Author comments on my own new PR are the one exception: add `"event":"COMMENT"` to the same POST so it is posted at once. Done when the review shows `COMMENTED`.
