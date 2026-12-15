# Verify

Used for an app whose `verify` is `VERIFY.md`: the repo has no verification skill or command of its own. Apply the rules below, then read only `verify/<kind>.md` for the app's `kind`.

## Rules

- **Oracle first.** Before running a behavior, write down its expected observable and how the evidence will show it: a state value, a log line, a pixel region, an exit code. A screenshot or output file on its own proves only that the scenario ran.
- **Repeatable.** Seed every RNG, fix the timestep, freeze clocks, and start from a known save or fixture. Run it twice: a check that passes once and fails once is unproven.
- **Base run.** A claim about regressions, performance or new errors needs the same seeded scenario on `<base-sha>` and on HEAD, under the same conditions, with both results saved. Use a detached worktree at `<base-sha>` for the base run.
- **Feel** (responsiveness, weight, difficulty, juice) is always unproven by a machine. List it for a human playtest, with the exact steps: the scene, the inputs, and what to watch for.
- **Results.** Each behavior ends as **passed** (the evidence meets the oracle), **failed** (the evidence contradicts it), or **unproven** (no trustworthy oracle or base run, with the reason). Save every screenshot, log and trace to the evidence folder, named after the behavior.
