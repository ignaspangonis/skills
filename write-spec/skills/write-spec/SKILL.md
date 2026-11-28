---
name: write-spec
description: Write or revise a spec in the plans home from this chat and the codebase, then stop for review.
disable-model-invocation: true
---

Turn this chat into a spec for L work, or M work when I ask. You **synthesize**: the chat and the codebase are your inputs, and I am not. Write the spec straight away; what you cannot settle goes in Open questions.

## Ground rules

- **Plans home:** where every spec and plan lives, outside any checkout. Read the `Plans home:` line in the project's memory (CLAUDE.md, AGENTS.md or MEMORY.md). With no such line, use `~/.claude/plans/<repo name>/` and add the line.
- **Lanes:** S is a diff that fits one sentence and needs no spec. M is one PR. L is several PRs. One kebab-case `<slug>` per piece of work.
- **Approval:** the spec starts at `approved: false`, and any edit sets it back to `false`. It turns `true` only when I say "approve".

## 1. Pick the slug

Use the argument, else pick a short name. When `<plans home>/<slug>-spec.md` exists, this is a revision: update it in place.

## 2. Explore the area

Read the code the work touches until you can name things with the repo's **domain words** and pick the test seams.

## 3. Write the spec

Write `<plans home>/<slug>-spec.md`. It says what and why, with no code steps or paths. Add a prototype snippet only when it pins a decision better than prose. Frontmatter: `approved`. Sections:

1. **Problem**: from the user's side.
2. **Solution**: from the user's side.
3. **User stories**: numbered `As a <actor>, I want <feature>, so that <benefit>`, one per behavior added or changed.
4. **Decisions**: modules, interfaces, contracts, data shapes and flags, each choice with its reason. Content, copy and behavior live in the module that owns their domain; a host module only places and wires them.
5. **Testing**: the seams (highest existing first, fewest wins), the stories each test proves, and prior-art tests.
6. **Out of scope**.
7. **Open questions**. A conflict with a source doc (an RFC, a design, a ticket) goes here until I settle it; then it moves to Decisions with its reason.

Check each Decision and Testing line against the user stories: a behavior with no story gets one.

Print the path and a three-to-five-line summary. Stop for my review.

## 4. Review loop

- **Change requests:** edit, print what changed, stop again.
- **"approve":** with Open questions left, ask them, write my answers in and empty the section. Then set `approved: true` and tell me the next step: `/write-plan <slug>`, best in a fresh session.
