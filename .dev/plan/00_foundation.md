=== F1 | Foundation: replace the JS template with a Godot 4 GDScript project | infra,P0 | F · Foundation
**Priority:** P0 · **Size:** M · **Depends on:** none · **Supersedes:** DanDoesGamedev/Cairnhex-original#10 (Mono can't export to WebAssembly)

## Goal
cairnhex.io opens in Godot 4.6 as a GDScript-only project that runs an empty `Main` scene.

## Why
Every later issue needs this. The repo is still the JS DDGD template (`game.js`, `index.html`), and the hub currently shows it as "New Game".

## Do
- Create `project.godot` at the repo root (no `[dotnet]` section). Renderer: **Compatibility** (`gl_compatibility` for desktop and mobile; it's the only one that exports to web).
- Folders (lowercase snake_case, which is the Godot convention, unlike the PascalCase C# tree in Cairnhex-original):
  ```text
  src/core/    hex math, board, rng, data (pure RefCounted, no nodes)
  src/sim/     movement, combat, modifiers, match, loot, threat, run
  src/view/    board_view, hex_view, entity_view, fx/
  src/art/     code-art painters + theme builder
  src/ui/      hud, sheets, screens
  src/input/   swipe / tap / keys -> direction
  scenes/      main.tscn, run.tscn, ...
  data/        *.json content + tunables.json
  art/         art.json (code-art rows, palette)
  tests/       headless tests
  ```
- Delete `game.js`. Keep `index.html` only until #{{F3}} replaces it with the export, then delete it.
- `ddgd.json`: `"title": "Cairnhex"`, `"tag": "Hex-sliding roguelite · browser"`, `"detail": "Shift the dungeon around your hero, chain tile combos, loot, die, keep one item."`, keep `"status": "wip"`, `"version": "0.1"`.
- `.gitignore`: `.godot/`, `*.import` caches as the Godot defaults, `_site/`, `export/`.
- Run `node scripts/validate-manifest.mjs`.

## Done when
- [ ] Opening the folder in Godot 4.6 shows no errors; F5 runs an empty dark `Main` scene.
- [ ] No `.cs` files and no `[dotnet]` section.
- [ ] `node scripts/validate-manifest.mjs` passes with the new title.

## Data or code?
- [x] Needs code (project scaffold)

## Example `project.godot` (minimum)
```ini
config_version=5

[application]
config/name="Cairnhex"
run/main_scene="res://scenes/main.tscn"
config/features=PackedStringArray("4.6", "GL Compatibility")

[display]
window/size/viewport_width=390
window/size/viewport_height=844
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
window/handheld/orientation=1

[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
```

=== F2 | Foundation: headless test runner (no addon) | infra,P0 | F · Foundation
**Priority:** P0 · **Size:** S · **Depends on:** #{{F1}}

## Goal
`godot --headless -s tests/run_tests.gd` runs every `tests/test_*.gd` and exits non-zero on any failure.

## Why
The board sim is where bugs hide (shifts, bumps, cascades). Tests let you change rules without replaying by hand. A 25-line runner is simpler than adding GUT or gdUnit4, and that's enough until it isn't.

## Do
- Add `tests/run_tests.gd` (below).
- A test file is a `RefCounted` script; every `test_*` method returns `""` on pass or a failure message.
- Sim code must not depend on autoloads. Pass `data`, `rng` and `tunables` in explicitly, so tests run under `-s`, where autoload order isn't guaranteed.
- Add one smoke test: `test_smoke.gd` → `test_true()` returns `""`.

## Done when
- [ ] The runner prints each failure and `tests done, N failed`.
- [ ] Exit code 0 when everything passes, 1 otherwise (check with a deliberately failing test, then remove it).

## Data or code?
- [x] Needs code

## Example
```gdscript
# tests/run_tests.gd  -  run: godot --headless -s tests/run_tests.gd
extends SceneTree

func _init() -> void:
	var failed := 0
	var dir := DirAccess.open("res://tests")
	for f in dir.get_files():
		if not (f.begins_with("test_") and f.ends_with(".gd")):
			continue
		var t: Object = load("res://tests/" + f).new()
		for m in t.get_method_list():
			if m.name.begins_with("test_"):
				var err: String = t.call(m.name)
				if err != "":
					failed += 1
					printerr("FAIL %s.%s: %s" % [f, m.name, err])
	print("tests done, %d failed" % failed)
	quit(1 if failed > 0 else 0)
```
```gdscript
# tests/test_smoke.gd
extends RefCounted

func test_true() -> String:
	return "" if 1 + 1 == 2 else "maths broke"
```

=== F3 | Foundation: CI exports Godot to web and deploys to Pages | infra,P0 | F · Foundation
**Priority:** P0 · **Size:** M · **Depends on:** #{{F1}}, #{{F2}}

## Goal
Every push to `main` runs the tests, exports the Web build and publishes it to `https://dandoesgamedev.github.io/cairnhex.io/` with the **Quit** link and the version badge.

## Why
The template's deploy is an `rsync` of static files. A Godot game needs an export step, and CLAUDE.md allows a build step only if it is in `.github/workflows/deploy.yml`.

## Do
- `export_presets.cfg` (committed) with one preset named `Web`:
  - `variant/thread_support=false` (single-threaded, so Pages needs no COOP/COEP headers)
  - `vram_texture_compression/for_mobile=true`
  - `exclude_filter="tests/*,.dev/*,specs/*,scripts/*,stack/*"`
  - `html/head_include`: injects the Quit link and `/ddgd-version.js` (below). This is simpler than a custom HTML shell.
- `deploy.yml`:
  - `check` job: keep the manifest validation; add a Godot install (cache it) and `godot --headless -s tests/run_tests.gd`.
  - `deploy` job: `godot --headless --export-release "Web" _site/index.html`, then copy `ddgd.json` into `_site/` (the version badge reads it), then upload.
- Pin `GODOT_VERSION: 4.6-stable` in one env var at the top of the workflow. Download from `github.com/godotengine/godot/releases` (the binary and `export_templates.tpz`). Templates install to `~/.local/share/godot/export_templates/4.6.stable/`.
- Delete the template `index.html` once the export works.

## Done when
- [ ] A PR runs the tests (red on a failing test).
- [ ] `main` deploys; the page loads on desktop Chrome and on a phone (Android Chrome and iOS Safari).
- [ ] The Quit link goes to the hub, and the `Cairnhex v0.1` badge shows bottom-right.
- [ ] The build is under 40 MB uncompressed (log the size in the job summary).

## Data or code?
- [x] Needs code (workflow + export preset)

## Example `head_include`
```html
<style>.quit{position:fixed;top:max(12px,env(safe-area-inset-top));left:12px;z-index:9;padding:6px 12px;
border:1px solid #c9a25a;color:#c9a25a;text-decoration:none;border-radius:6px;background:#0b0d0acc;font:14px system-ui}
:root{--ddgd-version-bottom:8px}</style>
<script>addEventListener('DOMContentLoaded',()=>{const a=document.createElement('a');a.className='quit';a.href='/';a.textContent='Quit';document.body.appendChild(a)})</script>
<script src="/ddgd-version.js" defer></script>
```
## Example workflow step
```yaml
      - name: Install Godot ${{ env.GODOT_VERSION }}
        run: |
          curl -sSL -o g.zip https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip
          curl -sSL -o t.tpz https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_export_templates.tpz
          unzip -q g.zip && sudo mv Godot_v*_linux.x86_64 /usr/local/bin/godot
          mkdir -p ~/.local/share/godot/export_templates/${GODOT_VERSION/-/.}
          unzip -q t.tpz && mv templates/* ~/.local/share/godot/export_templates/${GODOT_VERSION/-/.}/
          godot --headless --import || true
```

=== F4 | Foundation: mobile-first viewport (portrait 390×844, landscape fallback) | infra,ui,P0 | F · Foundation
**Priority:** P0 · **Size:** M · **Depends on:** #{{F1}}

## Goal
One `Main` scene that fills any screen: **portrait phone first**, landscape desktop second, never scrolling sideways, and respecting notches and safe areas.

## Why
Mobile-first is the top platform rule. Every HUD issue reuses this layout switch, so fixing it once saves rework in all six stages.

## Do
- Stretch `canvas_items` + aspect `expand`, base size 390×844 (set in #{{F1}}).
- `src/ui/layout.gd`: on `size_changed`, pick `PORTRAIT` when `width / height < 0.9`, else `LANDSCAPE`; emit `layout_changed(mode)`. HUD scenes re-anchor; they don't duplicate.
- Safe area: `DisplayServer.get_display_safe_area()`; on web also read `env(safe-area-inset-*)` through the head CSS. Pad the top bar and bottom action bar.
- Board scale: the board view fits a hex radius of `board_radius` into `min(width - 24, board_zone_height)`. Hex width must stay **≥ 48 px in portrait** (touch target); if it can't, log a warning in the dev panel.
- Zones (portrait): top bar 64 px · board · event strip 44 px · action bar 128 px · bottom sheets slide over everything.
- Zones (landscape): left panel 280 px · board · right panel 280 px (like the mockups).

## Done when
- [ ] 390×844, 360×740, 430×932 and 1366×768: no clipping, no sideways scroll, and the board stays centred.
- [ ] Rotating a phone switches layout without reloading.
- [ ] iPhone notch: the top bar sits below the notch; the bottom bar sits above the home indicator.
- [ ] Note any desktop-only limitation in `specs/decisions.md`.

## Data or code?
- [x] Needs code. Zone sizes go in `data/tunables.json` (`layout.*`).

## Reference
Portrait is a **re-layout** of the landscape mockup, not a squeeze of it:
![main gameplay target]({{IMG}}stages/target_main_gameplay.jpg)

=== F5 | Foundation: core autoloads (Data loader + seeded RNG + ?seed=) | sim,P0 | F · Foundation
**Priority:** P0 · **Size:** M · **Depends on:** #{{F1}}, #{{F2}}

## Goal
`Data` loads and checks every `data/*.json` and `art/art.json` at boot. `Rng` gives seeded, reproducible randomness, with `?seed=123` read from the URL on web.

## Why
- CLAUDE.md: content is data rows and feel constants are tunables.
- Seeds make bug reports replayable ("seed 8812, 14 swipes, cascade loops forever").

## Do
- `src/core/data.gd` (autoload `Data`): `load_all()` reads `res://data/*.json` into a Dictionary keyed by file stem. Rows with an `id` are indexed by id. Missing required keys raise a readable error listing file, row and key. Exported builds must include the JSON: add `*.json` to the export preset's `include_filter`.
- `src/core/rng.gd` (autoload `Rng`): wraps `RandomNumberGenerator`; `stream(name)` returns a child RNG seeded from `hash(seed, name)`, so spawn rolls don't shift when loot rolls change.
- Seed source, in order: `?seed=` URL param → `--seed=` CLI arg → random. Show it in the dev panel (#{{F6}}).
- Sim classes receive `data`/`rng` as arguments (see #{{F2}}); only views and UI read the autoloads directly.
- Test: the same seed gives the same first 100 rolls on each stream.

## Done when
- [ ] Breaking a JSON file shows a clear error on screen (not a blank canvas).
- [ ] `?seed=42` on the deployed build reproduces the same first board twice.
- [ ] Tests for the loader and RNG streams pass in CI.

## Data or code?
- [x] Needs code (loader); content stays in data

## Example
```gdscript
# src/core/rng.gd  (autoload "Rng")
extends Node

var seed_value: int
var _streams := {}

func _ready() -> void:
	seed_value = _read_seed()

func stream(stream_name: String) -> RandomNumberGenerator:
	if not _streams.has(stream_name):
		var r := RandomNumberGenerator.new()
		r.seed = hash(str(seed_value) + ":" + stream_name)
		_streams[stream_name] = r
	return _streams[stream_name]

func _read_seed() -> int:
	if OS.has_feature("web"):
		var q: String = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('seed') || ''"))
		if q.is_valid_int():
			return q.to_int()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			return a.trim_prefix("--seed=").to_int()
	return randi()
```

=== F6 | Foundation: dev panel + URL flags (?dev=1) | ui,infra,P1 | F · Foundation
**Priority:** P1 · **Size:** M · **Depends on:** #{{F4}}, #{{F5}}

## Goal
A hidden panel (`?dev=1`, or 3-finger tap / backquote key) that shows the seed and FPS and lets you force board states, so tuning doesn't need full runs.

## Why
Dev time is scarce: forcing "enemy adjacent with a fire tile behind it" in one tap beats 5 minutes of play for every bug.

## Do
- Overlay `CanvasLayer` (`src/ui/dev_panel.gd`), collapsible, thumb-reachable in portrait.
- Readouts: seed, FPS, threat, turn, `movement_model`, last 10 sim events.
- Buttons, added as the systems arrive (each later issue adds its own row; the panel just lists rows):
  - Stage 0: toggle `movement_model`, `directions`, `input_sense`; regenerate board.
  - Stage 1+: spawn an enemy on a tapped hex; heal; kill all.
  - Stage 2+: paint a modifier on a tapped hex.
  - Stage 4+: give a random item of a rarity.
  - Stage 5+: set threat; wipe the save.
- Tunables live-edit: pick a key, nudge ±, applied next turn (not saved).
- `?dev=1` also turns on sim event logging to the browser console.

## Done when
- [ ] Hidden by default on the deployed build; `?dev=1` shows it.
- [ ] Usable at 390×844 with one thumb.
- [ ] Toggling `movement_model` in the panel switches models without reloading.

## Data or code?
- [x] Needs code. The list of rows is data (`data/dev_actions.json`) so later stages add a row.

=== F7 | DECISION: carry-over conflicts between the original GDD and the newer notes | decision,P1 | F · Foundation
**Priority:** P1 (answer before the stage named on each row) · **Size:** S (Dan's time: about 30 min) · **Depends on:** none

## Goal
Dan picks an answer per row. Claude logs each one in `specs/decisions.md` and closes this issue.

## Why
The sources in `Cairnhex-original` disagree. Building on the wrong one wastes a stage. Sources: `.github/agent/gdd/*.md` (original GDD), `.dev/rotf-llm-prototype-files-1.zip` (devprompts and devquestions), and the stage mockups.

| # | Question | Original GDD says | Newer notes / mockups say | Needed by | Suggested default |
|---|---|---|---|---|---|
| 1 | Movement model | hero moves, line shifts | board slides, hero centred | S0 | **prototype both** (#{{S0-12}}) |
| 2 | Rarity tiers in MVP | no tiers, prefix/suffix only | 5 tiers (Common→Legendary) | S4 | tiers as **colour + affix count** only |
| 3 | What survives death | meta currency; **no** starting gear | keep 1 item → stash → start with it | S5 | **keep 1 item** (the Halls of Torment ask) |
| 4 | Gold use | must be spent before the next run | not mentioned | MVP | cut from MVP |
| 5 | Chest "gamba" (3 → 2 → 1 rerolls) | MVP must-have | not mentioned | S4 | P2 drop source, after the loot popup |
| 6 | Match-combo layer | Phase 3 (post-MVP) | Stage 3 (pre-MVP) | S3 | **Stage 3** (it's the hook) |
| 7 | Enemies ride the board? | no, unless they have a trait | yes (they slide with their hex) | S1 | tunable `enemies_ride_board`, default yes |
| 8 | Hero classes | base passive + skills, unlockable | 1 hero (Bladebound) shown | MVP | **1 hero** for MVP; 2nd at Release |
| 9 | Energy and skills | not in GDD | energy 3/6 + 5 skills + End Turn | MVP | MVP (#{{M-1}}) |
| 10 | Relics | not in GDD | relics panel shown (inactive) | Release | Release P2 (#{{R-8}}) |
| 11 | Does stronger gear raise starting threat automatically? | n/a | yes ("stronger starts = deeper runs") | S5 | yes, from gear power, tunable |
| 12 | Daily seed / share | n/a | n/a | Release | defer; reuse the seed from #{{F5}} |

## Done when
- [ ] Every row answered in a comment by Dan.
- [ ] Each answer appended to `specs/decisions.md`, and the affected issues edited.

## Data or code?
- [x] Neither: a decision
