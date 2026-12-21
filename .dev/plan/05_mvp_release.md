=== M-1 | MVP: Bladebound hero, energy + skill bar with 4 skills | sim,ui,content,P1 | MVP
**Priority:** P1 · **Size:** L · **Depends on:** #{{S5-8}}, #{{F7}} (rows 8–9)

## Goal
One hero (Bladebound) with energy (3, max 6) and 4 active skills on a bottom skill bar; skills spend energy and **bend board rules** (puzzle tools, not just damage).

## Why
The mockups show energy `3/6` + skill slots on every screen. Skills give the player an out when the board is bad, which is the source genre's answer to RNG deaths.

## Do
- `data/heroes.json` `bladebound`: `passive` (e.g. "+1 energy when you bump"), `skills: [...]`.
- `data/skills.json` rows: `id, name, cost, target (none|hex|dir), effect ops`. Starter ideas (all use existing ops plus 2 new board ops):
  - **Cleave** (2): hit all adjacent enemies for atk.
  - **Anchor** (1): the next shift doesn't move the hex under you (new op `pin`).
  - **Rotate** (3): rotate the 6 neighbours one step clockwise (new op `rotate_ring`); this sets up matches.
  - **Ignite** (2): turn a target hex into `fire`.
- Energy: +1 per turn (tunable) and +1 per bump (passive).
- Portrait: 4 round slots above the action bar; tap = select (targeted skills then wait for a hex tap; tap the slot again = cancel); the 5th/6th slots are locked (mockup).

## Done when
- [ ] Each skill has a test on a scripted board.
- [ ] Usable with one thumb at 390×844; desktop keys 1–4.

## Data or code?
- [x] Needs code (2 new ops + the bar); skills are data

## Reference
![skill slot]({{IMG}}ui/skill_slot.jpg) ![energy]({{IMG}}ui/energy_counter.jpg) ![locked]({{IMG}}ui/skill_slot_locked.jpg)

=== M-2 | MVP: depth goal + one boss at threat 200 | sim,content,P1 | MVP
**Priority:** P1 · **Size:** L · **Depends on:** #{{S5-1}}, #{{M-1}}

## Goal
A run has a goal: survive to threat 200, where a boss hex enters; beating it = **run won** (then optional endless). Run progress shows on the HUD.

## Why
devquestions: *"What is the MVP win condition?"* A boss gives the 10-minute run a peak and an ending.

## Do
- The threat breakpoint at 200 (`data/threat.json`) has the op `spawn_boss: "cairn_warden"`.
- Boss = a 2-hex-wide occupant? **No:** keep it 1 hex (much simpler), with phases instead:
  - `data/enemies.json` row `cairn_warden`: hp 120, atk 6, `boss: true`, `phases: [{at_hp: 0.5, op: "spawn_minions", n: 2}, {at_hp: 0.25, op: "transform_ring", mod: "stone"}]`.
  - It is immune to being slid off the board (it **anchors** and the board slides around it; a new rule, tested).
- Run progress bar (mockup "Run Progress"): nodes at 50/100/150/200; the boss icon at the end.
- Win screen = the summary with "Victory" + keep **two** items (tunable `keep_on_win`).

## Done when
- [ ] A scripted test kills the boss and ends the run as a win.
- [ ] Average time to threat 200 in playtests: 8–12 min (record it here).

## Data or code?
- [x] Needs code (boss anchor + phases); the boss stats are data

## Reference
![run progress]({{IMG}}ui/run_progress.jpg)

=== M-3 | MVP: content pass (6 enemies, 8 modifiers, 30 items, 30 affixes) | content,P1 | MVP
**Priority:** P1 · **Size:** M · **Depends on:** #{{S5-8}}, #{{M-2}}

## Goal
Enough content that 5 runs in a row feel different, added as **data rows only** (plus art rows).

## Do
- Enemies +3: `archer` (attacks at distance 2 in a straight line), `wolf` (rides the board +1 extra step, i.e. "fast"), `shaman` (each turn applies 1 poison to adjacent allies' hexes → new poison modifier). Each needs at most one trait op; if a trait needs code, split it into its own issue.
- Modifiers +3: `ice` (frozen: an occupant skips its next attack), `void` (purple swirl: a match teleports the hero's hex contents… **or** simpler: a match pulls all enemies 1 hex inward; pick one in review), `shrine` (enter: heal 5, then becomes floor).
- Items to 30 bases × rarities; affixes to 30 (at least 10 hooks).
- Every new row gets an art row and a strings entry.

## Done when
- [ ] The data test passes (refs resolve, no orphans).
- [ ] Each new row was seen in at least one playtest run (dev panel → spawn it).

## Data or code?
- [x] Data only (split out any code needs)

=== M-4 | MVP: first-run tutorial (4 guided callouts on a scripted board) | ui,P0 | MVP
**Priority:** P0 · **Size:** M · **Depends on:** #{{S5-7}}, #{{S1-8}}

## Goal
A new player understands within 30 seconds: **swipe shifts the board**, **blocked = bump attack**, **new hexes bring enemies**, **match 3 to trigger effects**.

## Why
devquestions: *"What should the first-time user understand within 30 seconds?"* The tutorial mockup already names the 4 lessons.

## Do
- A fixed seed + a scripted board (`data/tutorial.json`: board layout + steps). Each step: a callout panel (mockup style), an arrow pointing to a hex or direction, and the allowed input(s); other inputs are disabled.
- Steps: 1) swipe → board shifts; 2) swipe into a skeleton → bump; 3) note the new hexes at the edge; 4) shift to complete a poison match.
- Shows on the first run only (`Save.meta.tutorial_done`); replay from settings.
- Skippable at any time.

## Done when
- [ ] 3 people new to the game finish it on a phone without help (note it in #{{M-9}}).
- [ ] Checked at 390×844 and on desktop.

## Data or code?
- [x] Needs code once; the steps are data

## Reference
![tutorial]({{IMG}}stages/target_tutorial.jpg)
![callout]({{IMG}}ui/tutorial_callout.jpg)

=== M-5 | MVP: settings (animation speed, reduced motion, haptics, volume, input options) | ui,P1 | MVP
**Priority:** P1 · **Size:** M · **Depends on:** #{{S5-4}}, #{{S3-5}}

## Goal
A settings screen (from the title and pause) whose values persist and are honoured everywhere.

## Do
- Settings (saved in `Save.settings`):
  - Animation speed 0.5× / 1× / 2× / instant (#{{S3-5}})
  - Reduced motion (no shake, fewer particles, no bob; defaults to on if the browser's `prefers-reduced-motion` is set, read via `JavaScriptBridge`)
  - Haptics on/off (Android web only; the toggle is hidden on iOS)
  - Music / SFX volume (wired up when #{{R-7}} lands)
  - Show the direction pad on touch; swipe sensitivity (`swipe_min_px` 16/24/32)
  - Move preview on/off (#{{S1-6}}); incoming hex visibility (#{{S2-4}})
  - Replay tutorial; reset save (double confirm)
- Big touch targets (≥ 44 px rows).

## Done when
- [ ] Every setting changes behaviour immediately and survives a reload.
- [ ] Checked at 390×844 and on desktop.

## Data or code?
- [x] Needs code

=== M-6 | MVP: mid-run save and resume (survive tab kills on mobile) | sim,P1 | MVP
**Priority:** P1 · **Size:** M · **Depends on:** #{{S5-4}}, #{{S0-2}}

## Goal
Closing or killing the browser tab mid-run and coming back resumes the exact run (board, hero, gear, threat, RNG state).

## Why
Mobile browsers kill background tabs all the time; losing a 9-minute run to a phone call breaks the loop.

## Do
- After each turn's sim resolve (before playback), save `{board.snapshot(), run, rng_states}` to `user://run.json`.
- RNG: store each stream's `state` (`RandomNumberGenerator.state`) so the resume is deterministic.
- On boot: if `run.json` exists → "Resume run?" on the title.
- Delete on death or win.

## Done when
- [ ] Test: save → load → the next 20 turns produce identical events to an uninterrupted run.
- [ ] Manual: kill Chrome on Android mid-run → reopen → resume.

## Data or code?
- [x] Needs code

=== M-7 | MVP: mobile web performance budget | infra,P1 | MVP
**Priority:** P1 · **Size:** M · **Depends on:** #{{S3-6}}, #{{F3}}

## Goal
The game loads fast and runs smoothly on a mid-range phone over mobile data.

## Do
- Budgets (fail CI on the size budget):
  - Download (wasm + pck, gzip as served by Pages) **< 15 MB**; time to interactive < 6 s on 4G.
  - 60 fps target on a mid-range Android (an about-2021 device) during a combo-4 turn; never < 30.
  - Memory < 300 MB.
- Levers, in order of simplicity: trim the pck (export filters), compress fonts (subset Cinzel), cap particles, cache hex drawings (bake each hex once into a texture only if profiling shows `_draw` cost).
- A CI step prints the build size into the job summary and fails over budget.
- A loading screen in the HTML head (dark bg + "Cairnhex" + progress) so the first paint isn't white.

## Done when
- [ ] Numbers recorded here from a real phone (model + browser).
- [ ] The CI size check is in place.

## Data or code?
- [x] Needs code (CI + tuning)

=== M-8 | MVP: hub card goes live (status live, version 1.0, shots, og image) | infra,P0 | MVP
**Priority:** P0 · **Size:** S · **Depends on:** #{{M-9}}

## Goal
Cairnhex appears as a live game on the DDGD hub with gameplay screenshots, per the CLAUDE.md rules.

## Do
- `ddgd.json`: `"status": "live"`, `"version": "1.0"` (**ask Dan before bumping**: version prompt rule), a final `tag` and `detail` (≤ 140 chars).
- A `shots` block. The canvas is Godot, so drive it with mouse/keys; the title must accept a tap/Enter to start:
```json
"shots": {
  "steps":   [ { "wait": 6000 }, { "mouse": [195, 600] }, { "wait": 1500 }, { "press": "Enter" }, { "wait": 2500 } ],
  "count":   3,
  "every":   2500,
  "between": [ { "press": "ArrowUp" }, { "wait": 400 }, { "press": "ArrowLeft" } ],
  "clip":    "canvas"
}
```
  (Coordinates assume the 390×844 portrait base; check the hub's capture viewport and adjust.)
- Add a 1200×630 `og.jpg` (a screenshot of the board + wordmark) and replace `REPO` in the Open Graph tags (they move into the export's `head_include`).
- `node scripts/validate-manifest.mjs` passes.

## Done when
- [ ] The hub carousel shows 2–3 gameplay frames after the next capture run.
- [ ] The link preview shows the OG image.

## Data or code?
- [x] Data (manifest + image)

=== M-9 | MVP: external playtest on phones (5 players) + playtest capture | playtest,decision,P0 | MVP
**Priority:** P0 (**gate** for 1.0) · **Size:** M (setup) + Dan's time · **Depends on:** #{{M-1}}, #{{M-2}}, #{{M-3}}, #{{M-4}}, #{{M-5}}, #{{M-6}}, #{{M-7}}

## Goal
Five people play on their own phones; their runs are captured automatically, and the results decide what blocks 1.0.

## Do
- Playtest capture (no server): `?playtest=1` records each run's seed + inputs + summary stats to `user://playtests.json`; an end-of-run "Copy report" button copies the JSON to the clipboard so the tester can paste it into a GitHub comment or message. A seed + inputs replays the whole run (the deterministic sim).
- Script for testers: no explanation, 3 runs, then 4 questions (fun 1–5; what confused you; why did you die; would you play again tomorrow).
- Watch for: tutorial completion, mis-swipes, the time to the first match, deaths that the player blames on the game.

## Done when
- [ ] 5 reports collected and summarised here.
- [ ] Blocking issues filed (one issue each), and a 1.0 go/no-go in `specs/decisions.md`.

## Data or code?
- [x] Needs code (capture) + decision

=== R-1 | Release: headless balance harness (a bot plays 1,000 seeds) | sim,infra,P1 | Release
**Priority:** P1 · **Size:** M · **Depends on:** #{{M-9}}

## Goal
A headless script plays N seeded runs with a simple bot and writes a CSV (seed, turns, threat reached, cause of death, matches, best combo, items found), so balance changes are measured, not guessed.

## Why
The sim is pure and deterministic (#{{S0-2}}), so this is cheap, and it turns every tuning change into a before/after number.

## Do
- `tests/balance/run_bots.gd` (run with `godot --headless -s`): bots `greedy_bump` (always bump if possible), `safe` (min damage taken per the preview), `random`.
- Output `balance/<date>-<git sha>.csv` + a 10-line summary (median threat, p10/p90, top 3 death causes).
- Optional CI job, manual trigger only (`workflow_dispatch`).

## Done when
- [ ] 1,000 runs in < 5 min on CI.
- [ ] The summary is posted here for the current build.

## Data or code?
- [x] Needs code

=== R-2 | Release: balance pass (threat curve, drops, enemy stats) | content,P1 | Release
**Priority:** P1 · **Size:** M · **Depends on:** #{{R-1}}

## Goal
Hit the pacing targets using the harness plus 3 human runs: median run 8–12 minutes, a boss reached in about 40% of runs by a mid-skill player, and no death cause over 35% of deaths.

## Do
- Change data and tunables only (no code); one change set per PR, each with before/after harness numbers.
- Check the anti-dominant-strategy questions from devquestions: *"How do you prevent the best move always being bump the nearest enemy / always avoid combat?"* The harness bots `greedy_bump` vs `safe` must not differ by > 30% in median threat.

## Done when
- [ ] Targets met and recorded here.

## Data or code?
- [x] Data only

=== R-3 | Release: optional timed mode (Halls of Torment pressure) | sim,ui,P2 | Release
**Priority:** P2 · **Size:** M · **Depends on:** #{{R-2}}

## Goal
An opt-in mode where each turn has a timer; when it runs out, the board auto-shifts in a forced direction (or the hero auto-holds), so the turn-based core becomes survivor-like pressure.

## Why
The Halls of Torment half of the pitch, kept **optional** (per the planning answer), so the puzzle core stays intact.

## Do
- `tunables.timed`: `turn_seconds` (4.0), `on_timeout` (`hold` or `drift`: shift in a per-run "drift" direction shown as a wind arrow), `speedup_per_breakpoint` (-0.3 s).
- A timer ring around the hero token (code art: an arc that shrinks).
- Pauses when the app loses focus (`NOTIFICATION_APPLICATION_FOCUS_OUT`).
- A separate best-score table.

## Done when
- [ ] Playable on a phone; the timer is readable; pause is reliable.
- [ ] A decision on whether it ships, logged after one playtest.

## Data or code?
- [x] Needs code

=== R-4 | Release: second hero (proves build variety) | content,sim,P2 | Release
**Priority:** P2 · **Size:** M · **Depends on:** #{{M-1}}

## Goal
A second hero whose passive and skills change *how you read the board* (not just numbers), e.g. a **Cairn Seer** that sees all incoming edges and manipulates matches but has low HP.

## Do
- Data rows in `heroes.json` + `skills.json`; at most one new op (if more, split it).
- Hero select on the loadout screen; the stash stays shared across heroes (as in Halls of Torment).
- Code-art token variant (silhouette + ring colour from art rows).

## Done when
- [ ] Harness median threat within ±20% of Bladebound (#{{R-1}}).

## Data or code?
- [x] Data mostly

=== R-5 | Release: accessibility pass | ui,P1 | Release
**Priority:** P1 · **Size:** M · **Depends on:** #{{M-5}}

## Goal
The game is playable by colour-blind players, people with low vision, and players sensitive to motion.

## Do
- Colour-blind check of every modifier, enemy and rarity (simulate protan/deutan/tritan on screenshots); every distinction must also be **shape or text**.
- A text scale setting (100/115/130%), applied through the theme (#{{S0-10}}).
- Reduced motion already exists (#{{M-5}}); audit that every effect honours it.
- One-handed play: every action reachable in portrait from the bottom 50% of the screen.
- Contrast: body text ≥ 4.5:1 against panels.

## Done when
- [ ] The audit table is posted here with fixes linked.

## Data or code?
- [x] Needs code (small)

=== R-6 | Release: art pass (swap code art for painted art, keep code art as fallback) | art,P2 | Release
**Priority:** P2 · **Size:** L · **Depends on:** #{{M-8}}

## Goal
Replace the highest-impact code-art placeholders (terrain hexes, hero, the 3 most common enemies, modifier icons) with painted images, **through data only**: an `art/art.json` row gains `file`, and the painter draws the image if present, else the code art.

## Do
- Painter contract: `if row.has("file"): draw_texture(...)` else the existing code-art path. Images go in `assets/`.
- Priority order by screen time: terrain (5) → hero → walker/brute/crawler → 5 modifier icons → item icons.
- Style source: the simple stage mockups in `.dev/reference/stages/` (not the hi-fi render), at 2× hex size for crispness on high-DPR phones.
- Licence check for every asset (own work or a clear licence) logged in `assets/CREDITS.md`.

## Done when
- [ ] The performance budget still holds (#{{M-7}}).
- [ ] Deleting a `file` field falls back to code art (test).

## Data or code?
- [x] Data mostly (one painter branch)

=== R-7 | Release: audio (placeholder SFX + one music loop) | art,P2 | Release
**Priority:** P2 · **Size:** M · **Depends on:** #{{M-5}}

## Goal
Short, readable sounds for shift, bump, hit taken, match (one per modifier), combo up, loot by rarity, threat breakpoint, death and win, plus one ambient loop.

## Do
- Generate SFX with an sfxr-style tool (jsfxr) and save `.wav` to `assets/sfx/` (one row each in `data/audio.json`: `id → file, volume, pitch_jitter`).
- The sound plays from sequencer beats (#{{S3-5}}), not from sim events directly.
- Web audio unlock: start audio on the first tap (browsers block autoplay).
- Volume sliders from #{{M-5}}.

## Done when
- [ ] Every beat type has a sound; no sound plays before the first tap; the mute toggle works.

## Data or code?
- [x] Needs code once; sounds are data rows

=== R-8 | Release: relics (run-only passive modifiers) | content,sim,P2 | Release
**Priority:** P2 · **Size:** M · **Depends on:** #{{S4-3}}, #{{F7}} (row 10)

## Goal
Relics: rare run-only pickups (3 slots, as in the mockups' "Relics" panel) that use the same hook engine as gear, but are lost at run end and can't be kept.

## Why
They add in-run build spikes without inflating the stash. Only build this if #{{S5-8}} / #{{M-9}} say runs lack mid-run excitement.

## Do
- `data/relics.json` = hook rows (same schema as affix hooks).
- Source: boss/elite drops + treasure combos ≥ 4.
- A left-panel (landscape) / top-bar chip (portrait) display; long-press for the description.

## Done when
- [ ] 6 relics as data; the hook-engine tests are reused.

## Data or code?
- [x] Data mostly

## Reference
![relics panel]({{IMG}}ui/relics_panel.jpg)

=== R-9 | Release: 1.x release checklist | infra,P1 | Release
**Priority:** P1 · **Size:** S · **Depends on:** #{{R-2}}, #{{R-5}}

## Goal
A repeatable checklist for every notable update after 1.0.

## Do
- [ ] Ask Dan whether `ddgd.json` `version` should bump (CLAUDE.md version prompt rule); never bump silently.
- [ ] Tests + balance harness green; the summary posted on the release PR.
- [ ] Phone check: Android Chrome + iOS Safari, 390×844, portrait and landscape.
- [ ] Desktop check: Chrome + Firefox.
- [ ] Save migration tested from the previous version's save (#{{S5-4}}).
- [ ] `CHANGELOG.md` entry (3–6 bullets, player-facing).
- [ ] The hub `shots` still reach gameplay (#{{M-8}}).
- [ ] `specs/decisions.md` updated for anything decided during the release.

## Done when
- [ ] The checklist is copied into `.github/release-checklist.md` and used for one release.

## Data or code?
- [x] Docs only
