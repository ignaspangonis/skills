# skills

Skills I created and use daily, packaged as a plugin marketplace.

## How I split work across PRs

![The team decides in rounds with /grill-board. I approve the spec from /write-spec and the plan from /write-plan. Then /ship starts parallel sessions, one draft PR per slice.](assets/workflow.svg)

I run `/ship <slug>` once per wave. Each slice gets its own session to write tests, build, verify and review the change, then open a draft PR.

Once those PRs are open and the next slices have their base branches, I can start another wave while [`/land`](land/skills/land/SKILL.md) watches CI and handles review bot comments.

For one PR, I start at `/write-plan`. For a task I can describe in one sentence, I use `/ship "<task>"`.

## Install

In Claude Code:
```
/plugin marketplace add ignaspangonis/skills
/plugin install <name>@ignaspangonis-skills
```

Or copy any `<name>/skills/<name>` folder into `~/.agents/skills/` or `~/.claude/skills/`.

## Skills

| Skill | Invoke | What it does |
|---|---|---|
| `break-ui` | `/break-ui <component>` or auto | Stress-tests a component with realistic worst-case data (long names, unbreakable emails, counts of 1, empty lists, emoji) behind a Demo / Worst case toggle, then reports each break with its cause and fix. |
| `code-review-gpt` | `/code-review-gpt [S\|M\|L]` | Reviews a branch on three axes: Standards, Spec and Design. Runs each axis on GPT through `claudex`: `gpt-6.3-astra` for hard changes, `gpt-6.2-sol` for simple ones. Checks every finding against the code, and drops the ones that don't hold. Design checks dependencies, module depth, coupling and needless generality. Needs other skills, see [code-review-gpt dependencies](#code-review-gpt-dependencies). |
| `git-conventions` | auto | An example, not a standard: my branch prefixes, numbered stacked branches, and PR-title format. Fork it and put in your own rules. |
| `grill-board` | `/grill-board [board url]` | Moves grilling onto a shared claude.ai decision board. The team answers each round of questions as tickets; the next run folds the decisions in and posts the next round. Needs Claude's Artifact tools. |
| `grilling` | `/grilling` or auto | Interviews you relentlessly about a plan or decision until you reach shared understanding. Asks in rounds: every question it can ask now, each with a recommended answer. |
| `land` | `/land [pr]` | Owns the post-push loop on a PR: checks screenshots, runs a security pass once per PR, keeps stacked PRs in sync by merge (squash merges included), watches CI, triages review-bot comments, fixes real issues, repeats until every blocking check is green. Drafts replies but never submits them, never merges. Renamed from `until-green`. |
| `listen` | `/listen [show] [focus]` | Reads the current problem or open question aloud in plain words: where we are, the options, a pick, and the exact question. `show` opens a page that plays each part and highlights it, with code, tables, and diagrams. macOS only. |
| `save-tokens` | `/save-tokens` | Runs the session on a small token budget. Delegates legwork to subagents on cheaper models and keeps interfaces between agents small. |
| `ship` | `/ship <slug> [n]` or `/ship "<task>"` | Takes a plan, one slice of a multi-PR plan, or a one-sentence task from branch to landed change in any repo. Builds a per-repo profile of commands, records a baseline, builds test-first, verifies what a user would see, reviews, then lands it locally, as a draft PR, or into an integration branch. Starts a plan's next wave of slices in parallel sessions. Needs other skills, see [ship dependencies](#ship-dependencies). |
| `tech-writing` | `/tech-writing` or auto | Writes and edits docs by Google's technical writing rules: says each idea once, cuts empty words, swaps vague terms for concrete ones, keeps commands safe to paste. |
| `unslop` | `/unslop` or auto | Cuts AI tells from writing: puffery, filler, em dash overuse, chatbot phrases. Then adds voice back. |
| `wayfind` | `/wayfind` | Turns a foggy idea into a plan. Names the destination, lists the decisions in the way, and resolves them one at a time in a single markdown doc. |
| `write-plan` | `/write-plan [slug]` | Turns an approved spec, or work described in chat, into a plan a fresh session can build. For multi-PR work it cuts tracer-bullet slices, groups them into waves you can build in parallel, and tracks them in a STATE.md table. |
| `write-spec` | `/write-spec [slug]` | Turns the chat and the codebase into a spec for work that spans several PRs: problem, solution, user stories, decisions, test seams and open questions. Stops for your review and approval. |
| `writing-prs` | auto | Holds a PR description to a budget: two sentences of context, three of change, no narrating the diff. Adds at most 3 author comments, only where a reviewer would stop. |

## code-review-gpt dependencies

`code-review-gpt` overrides another skill and calls others. Install these first:

- **`code-review`** at `~/.agents/skills/code-review/SKILL.md`: the base review skill from [mattpocock/skills](https://github.com/mattpocock/skills). `code-review-gpt` stops if its headings change.
- **`claudex`**: a skill that runs a prompt on GPT through the claudex proxy, with a preflight check and a read-only `claudex -p` form. Without it, say "use sonnet" to run the axes on Sonnet subagents.
- **`codebase-design`** at `~/.claude/skills/codebase-design/SKILL.md`: the Design axis reads its Glossary, Principles and deletion test. From [mattpocock/skills](https://github.com/mattpocock/skills).
- **Plans home** (optional): a `Plans home:` line in project memory, with plans at `<plans home>/<slug>-plan.md`, as `write-plan` writes them. The Spec axis looks there first. Without it, the Spec axis falls back to the base skill's sources or is skipped.

## ship dependencies

`ship` calls other skills. Install these first:

- **`write-plan`**: its `FORMAT.md` defines the plans home, plan and STATE that `/ship <slug>` reads. Not needed for `/ship "<task>"`.
- **`tdd`**: a test-first skill that step 5 follows.
- **`simplify`**: built into Claude Code; step 5 runs it on the diff.
- **`code-review-gpt`**: the review step. It needs `claudex`; without it, pick "Use Sonnet" when asked.
- **`git-conventions`**: names the branch for a one-sentence task.
- **`writing-prs`**: writes the PR description.
- **`land`** (optional): the post-push loop, when the profile sets `land-loop: /land`.
- **`gh`** CLI: PRs, CI and the stacked-PR catch-up on GitHub.

## License

MIT
