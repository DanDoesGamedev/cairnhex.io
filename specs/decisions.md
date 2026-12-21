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
