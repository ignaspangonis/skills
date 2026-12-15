# Verify: web-canvas

The DOM cannot see into a canvas, so the accessibility tree proves nothing about the game. Start the app's `dev` on its port, then, in order of preference:

1. **State hook.** When the game exposes its state on `window` (for example `window.__game`), read it with the browser's JavaScript evaluation tool before and after input. This is the strongest oracle.
2. **Input and pixels.** Send keyboard and mouse events, wait a fixed number of frames, and screenshot the canvas. The oracle is a reference frame from the base run, or a specific region whose expected content you wrote down. Crop to that region.
3. **Frame time**, only on a real GPU. Read the WebGL renderer string (`WEBGL_debug_renderer_info`). When it names a software renderer (SwiftShader, llvmpipe), as headless Chromium does, mark performance unproven and move on. On a real GPU, sample `requestAnimationFrame` deltas for 5 seconds during the changed scene, 3 runs each on base and HEAD. Report p50 and p95 for both against the app's `budget`. Mark failed only when HEAD breaks the budget and base does not, or HEAD's p95 is more than 10% worse than base's. With no budget, report the numbers as unproven.

Also read console errors, and compare them with the base run. When no state hook exists and pixel oracles are weak, say so, and recommend adding a dev-only hook in the report.
