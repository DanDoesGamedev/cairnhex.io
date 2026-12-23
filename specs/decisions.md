# Decisions (append-only)

Newest at the bottom. Never edit an old entry; add a new one that supersedes it.

| Date | Decision | Why | Supersedes |
|---|---|---|---|
| YYYY-MM-DD | | | |
| 2026-12-10 | Art modules live in `stack/art/` (SDDM-stack style) and are copied into games with `scripts/art.mjs`; load order `.core`, modules, `.game`; first module `sprite-static`. Prototyped and tested in Kageken first | Swap rendering pipelines per game without changing game logic | |
| 2026-12-21 | Stack is Godot 4.6 with GDScript only (no Mono/C#), web export with Compatibility renderer and threads off | Mono can't export to WebAssembly (Cairnhex-original#10); single-threaded web runs on GitHub Pages without COOP/COEP headers | Cairnhex-original C# stack |
| 2026-12-21 | Platform is web only; portrait 390×844 touch is the primary layout, desktop landscape is secondary | Mobile-first, shipped through the DDGD hub | |
| 2026-12-21 | Prototype both movement models (`slide_all` hero-centred, `line_shift` from the original GDD) behind `movement_model`; a Stage 0 playtest picks one | Sources disagree (GDD vs mockups and devprompts) | |
| 2026-12-21 | Halls of Torment scope: shared stash, keep one item on death, gear raises starting threat; turn-based core. Optional timed mode is a Release-stage issue | User choice | |
| 2026-12-21 | The JS art-module stack (`stack/art`, `scripts/art.mjs`, `validate-art.mjs`) does not apply to a Godot game. Equivalent: code-art painters in `src/art/`, rows in `art/art.json`, palette in data; checked by the GDScript data test | Keeps the "art is a data row, no hard-coded palette" rule in a Godot project | 2026-12-10 art-module row, for this repo only |
| 2026-12-21 | Sim is pure GDScript (`RefCounted`, no nodes) returning an event list per turn; views only animate events | Headless tests, seeded replays, fast-forward on mobile | |
| 2026-12-21 | `.dev/reference/` holds the stage mockups as visual reference only; the simple stage boards are the target, the hi-fi stash render is not | Source zips in Cairnhex-original are prompts and concepts, not spec | |
| 2026-12-23 | A `slide_all` move on radius 3 adds 7 hexes, so threat rises by 7 per move (issues #11 and #12 say 4) | A one-step slide exposes 2 × radius + 1 hexes. `line_shift` adds 1, so the 50-threat steps mean about 7 moves in one model and 50 in the other; tune with `threat_per_hex` after #20 | |
| 2026-12-23 | Cell ids are counted per board, not in a static counter | Same seed + same inputs must give identical events, including ids | Example in #10 |
| 2026-12-23 | Tiles and tokens are built as one triangle list each (`TriBatch`) with soft edges, in 8 cached variants per terrain | One draw call per hex; 2D MSAA isn't available on the web renderer | `draw_colored_polygon` example in #16 |
| 2026-12-23 | One UI pixel is one CSS pixel (scaled up on large screens) instead of stretching a fixed 390×844 base | Keeps text and touch targets at real size on every phone, in both orientations | |
| 2026-12-23 | Landscape puts the direction pad and Hold button at the bottom of the right column, not in a bottom bar | Leaves the full height for the board; fits phones held sideways, where the placeholder panels are hidden | |
| 2026-12-23 | The test runner also fails a test that raises an engine error | A typed GDScript test that crashes still returns `""`, so it would pass | Example in #3 |
| 2026-12-23 | Published as `live` 1.0 with only Stage 0 in it, ahead of the MVP gates (#55, #64) | Dan's call, to playtest movement (#20) on the deployed build | |
| 2026-12-23 | Radius 4 with pointy hexes is 40 px per hex at 390 px wide, under the 48 px touch target; swipes still work. Flat hexes are 66 px at radius 3 against 52 px for pointy | Measured in the phone viewport; input to #20 | |
| 2026-12-23 | Feel values from Dan's playtest: `shift_ms` 200, `blocked_ms` 100, `blocked_nudge_px` 15, `camera_follow` 0 | Dan's choice after playing the live build | Starting values in #15 |
| 2026-12-23 | The direction pad is toggled by a button that is always on screen, not from the menu | Playtest: the pad is useful but took too many taps to show or hide | |
