# Verify: game-engine

Run the game headless or in batch mode, with a fixed seed and timestep, a scripted input sequence, and a fixed frame or tick count. Run the same scenario on base and HEAD. Prove behavior from the engine's own output:

- **State**: log or dump the state you need at the end of the run, then assert on it.
- **Frames**: capture the frame that shows the behavior. Godot: `get_viewport().get_texture().get_image().save_png(path)`. Unity: `ScreenCapture.CaptureScreenshot` in a play-mode test. Bevy: its screenshot API. Headless runs with no renderer cannot capture frames: mark those behaviors unproven, or run windowed.
- **Performance**, only with a real GPU: read frame time from the engine's profiler or monitors over the scripted run, 3 runs each on base and HEAD. Mark failed only when HEAD breaks the app's `budget` and base does not, or HEAD's p95 is more than 10% worse than base's. Otherwise, or with no budget, report the numbers as unproven.
- **Errors**: list engine log errors and warnings present on HEAD and absent on base.
