=== S2-1 | S2 Modifiers: modifier data schema + the first 5 modifiers | content,sim,P0 | S2 · Tile modifiers
**Priority:** P0 · **Size:** M · **Depends on:** #{{S1-5}}

## Goal
Hexes can carry a **modifier** defined as a data row with triggers and an effect. Ship five: Poison, Fire, Lightning, Stone, Treasure.

## Why
"Hexes matter" is a design pillar. Modifiers are also what the match layer (Stage 3) matches, so the schema must hold both.

## Do
- `data/modifiers.json` rows: `id, name, desc, triggers{on_enter, on_collide, on_match, on_turn_end}, effect{op, ...}, match_effect{...}, blocks, art`.
- Starter rows (devprompt 2):

| id | Trigger | Effect (one clear thing) |
|---|---|---|
| `poison` | enter, collide | apply 3 poison (max 10) to whoever is on or bumped from the hex |
| `fire` | turn end | 2 damage to occupants of adjacent hexes |
| `lightning` | collide | 3 damage that chains to 1 other enemy on a lightning hex |
| `stone` | none | `blocks: true` → bump event, no damage (a wall you can shatter later) |
| `treasure` | enter (hero only) | +gold (placeholder currency) and a loot roll (once Stage 4 exists) |

- `data/spawn.json` gains `modifier` weights per row.
- An effect `op` is one of a small fixed set (`damage`, `apply_status`, `heal`, `gold`, `loot_roll`, `transform`). New `op`s need code; new modifiers don't.

## Done when
- [ ] A 6th modifier using existing ops is a data row + an art row only (prove it with a throwaway row in a test).
- [ ] Spawn weights respected in a test.

## Data or code?
- [x] Needs code once; then data

## Example
```json
{ "id": "poison", "name": "Poison", "desc": "Moved onto, matched or collided with: apply 3 Poison. Stacks up to 10.",
  "triggers": { "on_enter": true, "on_collide": true, "on_match": true },
  "effect": { "op": "apply_status", "status": "poison", "stacks": 3, "max": 10 },
  "match_effect": { "op": "apply_status", "status": "poison", "stacks": 3, "target": "adjacent_enemies" },
  "art": "mod_poison" }
```

## Reference
![how modifiers work]({{IMG}}ui/s2_how_modifiers_work.jpg)

=== S2-2 | S2 Modifiers: trigger and effect engine (fixed resolve order) | sim,P0 | S2 · Tile modifiers
**Priority:** P0 · **Size:** M · **Depends on:** #{{S2-1}}

## Goal
A small engine that runs modifier effects at fixed points in the turn, in a fixed, documented order, and emits events for each.

## Why
devquestions: *"Is there a priority order for effect resolution?"* Without a fixed order, combos become untestable and unexplainable. Gear (Stage 4) plugs into the same hooks.

## Do
- `src/sim/effects.gd`: `run(op_row, source_cell, target, ctx) -> Array[Dictionary]`.
- Hook points in `turn.gd` (order in `tunables.resolve_order`):
  1. `on_collide` (during the bump)
  2. `on_enter` (hexes that moved onto the hero's position: in `slide_all` that's the cell now under the hero)
  3. matches + cascades (Stage 3)
  4. enemy phase
  5. `on_turn_end` (fire, status ticks)
- Every effect emits `{type:"effect", mod, op, at, target_uid, amount}`, so the log and FX get it for free.
- A guard: max 200 effect events per turn (dev warning if hit).
- Tests per starter modifier: one scripted board → the expected events.

## Done when
- [ ] Tests pass; the order is written in `specs/design.md` §2.
- [ ] The dev panel can paint a modifier onto a tapped hex (#{{F6}}).

## Data or code?
- [x] Needs code

=== S2-3 | S2 Modifiers: status effects (poison, burn) with stacks and ticks | sim,P1 | S2 · Tile modifiers
**Priority:** P1 · **Size:** S · **Depends on:** #{{S2-2}}

## Goal
Hero and enemies can carry stacked statuses that tick at end of turn and show as small badges.

## Do
- `data/statuses.json`: `poison` (1 damage per stack per turn, -1 stack per turn, max 10), `burn` (2 damage, lasts 2 turns, doesn't stack).
- Status ticks run in `on_turn_end` → a `{type:"status_tick", uid, status, dmg, stacks_left}` event.
- View: a badge on the token (icon + stack count), max 2 badges visible, then "+N".

## Done when
- [ ] Tests: poison 3 → deals 3+2+1 over three turns; the cap holds at 10.
- [ ] Badges readable at 390×844.

## Data or code?
- [x] Needs code once; statuses are data rows

=== S2-4 | S2 UI: incoming hex preview at the board edge | ui,sim,P1 | S2 · Tile modifiers
**Priority:** P1 · **Size:** M · **Depends on:** #{{S2-2}}, #{{S1-6}}

## Goal
The player sees the hexes that will enter on each side **before** shifting: a ghosted row just outside the rim.

## Why
The source notes list "incoming hexes preview" as a core UI need, and it turns random spawns into plannable information. That's the difference between a puzzle and a slot machine.

## Do
- Pre-roll the next edge row per direction: `Board.incoming[dir] = Array[Cell]`, generated from the `spawn` stream when the previous turn resolves. Shifting in `dir` consumes `incoming[dir]`, and new incoming rows are rolled for the next turn.
- **Determinism:** pre-rolling keeps seeds reproducible and makes previews 100% accurate (they also replace the "?" in #{{S1-6}}).
- View: ghost hexes at 35% alpha, outside the rim, **only on the side that will enter** for the direction being previewed (#{{S1-6}}); in idle, show all six edges at 15% (tunable, off by default on small screens).
- Tunable `incoming_visible`: `none` / `on_preview` (default) / `always`. The difficulty lever is "how much you see".

## Done when
- [ ] Tests: the preview row == the row that actually enters, over 200 seeded turns.
- [ ] Doesn't overflow the board zone at 390×844 (shrink the board scale if it must).

## Data or code?
- [x] Needs code

=== S2-5 | S2 UI: inspect a tile (long-press bottom sheet, desktop hover) | ui,P0 | S2 · Tile modifiers
**Priority:** P0 · **Size:** M · **Depends on:** #{{S2-1}}, #{{S0-10}}

## Goal
Long-press any hex (or occupant) to see what it is and what it does; hover does the same on desktop.

## Why
"The UI must explain every effect." On a phone there's no hover, so long-press must be reliable and must not trigger a swipe.

## Do
- Touch: hold ≥ 350 ms without moving past `swipe_min_px` → a bottom sheet (about 35% of the screen height) with the icon, name, desc (from data), stacks, and the occupant's HP/ATK/intent. Tap outside or swipe the sheet down to close.
- Desktop: a hover tooltip panel next to the hex, styled like the mockups' "POISON TILE" box.
- Content comes entirely from data rows + `data/strings.json`.
- Doesn't open during animation.

## Done when
- [ ] Long-press never also triggers a move (tested on a real phone).
- [ ] Every terrain, modifier, enemy and status shows text (no blanks).
- [ ] Checked at 390×844 and on desktop.

## Data or code?
- [x] Needs code

## Reference
![poison tooltip]({{IMG}}ui/s2_poison_tooltip.jpg)

=== S2-6 | S2 Art: code-art modifier icons + glowing coloured rims | art,P0 | S2 · Tile modifiers
**Priority:** P0 · **Size:** L · **Depends on:** #{{S0-8}}

## Goal
Each modifier hex looks like the Stage 2 mockup: a bold centred icon (skull, flame, bolt, swirl, chest, cracked stone) and a coloured glowing rim, all drawn in code.

## Why
Modifiers are the language of the board. If they don't read instantly at 48 px, matches (Stage 3) will feel random.

## Do
- `src/art/icon_painter.gd` → `draw_icon(ci, id, size, palette)`. Icons are polygons and arcs only:
  - **skull** (poison): circle cranium + jaw rect + 2 eye ellipses + nose triangle.
  - **flame** (fire): 2 layered teardrop polygons (outer orange, inner yellow) made with a sine-wobble outline.
  - **bolt** (lightning): a 7-point zig-zag polygon.
  - **swirl** (curse/void, spare for later): a spiral polyline of 3 turns, thick, with a fading tail.
  - **chest** (treasure): a box + a lid arc + a gold lock square; small coin circles.
  - **cracked stone** (stone): a grey boulder + 3 crack polylines.
  - **lock** (used by the UI theme, #{{S0-10}}).
- Rim glow: the modifier colour as 3 stacked polylines (3 px @ 100%, 6 px @ 35%, 10 px @ 12%) **or** an additive radial texture. Pick the one that holds 60 fps on a phone (measure both and note it in the PR).
- The modifier hex face darkens 30% so the icon pops (as in the mockups).
- Colour pairs are chosen for colour-blind safety (each icon also differs by **shape**): poison green #7ddc4a, fire orange #ff7a2a, lightning blue #4aa8ff, stone grey #9aa0a8, treasure gold #e8b84a, void purple #a85cff.

## Done when
- [ ] A greyscale screenshot of the Stage 2 board still identifies every modifier (posted here).
- [ ] 60 fps with 20 modifier hexes on the deployed build on a phone.
- [ ] Colours come only from `art/art.json`.

## Data or code?
- [x] Needs code (painters); every modifier look is a data row

## Reference
![stage 2]({{IMG}}stages/stage2_modifiers.jpg)

=== S3-1 | DECISION spike: what counts as a match on a hex board | decision,sim,P0 | S3 · Matches & combos
**Priority:** P0 (gate for the rest of Stage 3) · **Size:** M dev + about 30 min of Dan's time · **Depends on:** #{{S2-2}}

## Goal
Build both match shapes behind a tunable, play both for 10 minutes, and pick one.

## Why
devquestions: *"How does matching work on a hex grid: 3 in a line, clusters of 3+, rings, triangles?"* It decides how often matches happen, which decides balance. That's a playtest question, not a design-doc one.

## Do
- `tunables.match_shape`: `cluster` (3+ connected same-modifier hexes, flood fill) or `line` (3+ in a straight hex axis).
- `tunables.match_min`: 3 (try 3 and 4 for `cluster`).
- `tunables.match_scope`: `modifier` (only modifier hexes match: the default) / `modifier_or_terrain` (terrain matches too, for a weaker effect).
- Measure with the dev panel: matches per 10 turns, % of turns with a match, and "did I cause that on purpose?" (Dan's call).
- Also decide: **matched tiles are consumed** (become `floor`) or **transform** (empowered version). The default is consumed; it's simpler.

## Done when
- [ ] Numbers + choice posted as a comment; decision appended to `specs/decisions.md`.

## Data or code?
- [x] Decision, with a small code spike

=== S3-2 | S3 Combos: match detection after each shift | sim,P0 | S3 · Matches & combos
**Priority:** P0 · **Size:** M · **Depends on:** #{{S3-1}}

## Goal
After the board settles, find every group that meets the match rule and emit one `match` event per group.

## Do
- `src/sim/match.gd`: `find(board, ctx) -> Array[Array[Vector2i]]`.
  - `cluster`: flood fill over `Hex.neighbor` for each unvisited modifier hex; keep groups ≥ `match_min`.
  - `line`: for 3 axes, walk the lines and keep runs ≥ `match_min`.
- Hexes with a **hero or enemy** on them still count (an enemy on a poison hex is part of the match and gets hit first).
- Emit `{type:"match", mod, cells:[...], size}`.
- Tests with hand-built boards: an L-shaped cluster of 3, two separate clusters, a 7-hex ring, a broken line, no match.

## Done when
- [ ] Tests pass for the chosen shape (and the other one, if it's kept as a tunable).

## Data or code?
- [x] Needs code

## Example
```gdscript
static func find_clusters(board: Board, min_size: int) -> Array:
	var seen := {}
	var groups := []
	for h: Vector2i in board.cells:
		var mod: String = board.cells[h].modifier
		if mod == "" or seen.has(h):
			continue
		var group: Array[Vector2i] = []
		var stack: Array[Vector2i] = [h]
		seen[h] = true
		while not stack.is_empty():
			var cur: Vector2i = stack.pop_back()
			group.append(cur)
			for d in 6:
				var n := Hex.neighbor(cur, d)
				if board.cells.has(n) and not seen.has(n) and board.cells[n].modifier == mod:
					seen[n] = true
					stack.append(n)
		if group.size() >= min_size:
			groups.append(group)
	return groups
```

=== S3-3 | S3 Combos: match resolution (each modifier's match effect) | sim,P0 | S3 · Matches & combos
**Priority:** P0 · **Size:** M · **Depends on:** #{{S3-2}}, #{{S2-2}}

## Goal
Each match runs its modifier's `match_effect`, scaled by the group size, then consumes (or transforms) the matched hexes.

## Do
- Starter match effects (data, in `modifiers.json`):
  - **lightning:** 6 damage to every enemy on the group + chains to 2 more enemies anywhere on the board (the mockup's "Chain Damage").
  - **poison:** 3 poison to all enemies adjacent to the group.
  - **fire:** 4 damage to everything adjacent to the group (**including the hero**: the risk).
  - **treasure:** gold × size + 1 loot roll.
  - **stone:** none (stone doesn't match; `matchable: false`).
- Scaling: `amount × (1 + size_bonus × (size - match_min))`, with `size_bonus` a tunable (0.5).
- Consumed hexes become `floor` with a `{type:"consume", cells}` event; this is what opens space for cascades.

## Done when
- [ ] Tests per modifier on a scripted board.
- [ ] Adding a match effect to a new modifier is data only.

## Data or code?
- [x] Needs code once; then data

## Reference
![lightning match]({{IMG}}ui/s3_lightning_panel.jpg)

=== S3-4 | S3 Combos: cascades + combo counter and multiplier | sim,P1 | S3 · Matches & combos
**Priority:** P1 · **Size:** M · **Depends on:** #{{S3-3}}

## Goal
After matches resolve, refill and re-check until stable; each extra wave raises a combo counter that multiplies rewards.

## Do
- Refill rule (choose the simplest that works with the chosen movement model):
  - **Default:** consumed hexes stay `floor` (no gravity); new matches come only from modifiers spreading or transforming, so cascades are rare and readable.
  - **Option** `refill = "from_incoming"`: consumed hexes are refilled by sliding hexes in from the edge along the last shift direction (more 2048/match-3 feel, more chaos).
- Loop: `find → resolve → refill` until no match or `cascade_max` is reached; the combo number = waves this turn.
- `combo_mult = 1 + 0.5 × (combo - 1)` (tunable) applies to match damage and gold.
- Events: `{type:"combo", n}` per wave.

## Done when
- [ ] Tests: a scripted 2-wave cascade gives combo 2; the loop guard stops at `cascade_max`.
- [ ] Refill choice logged in `specs/decisions.md`.

## Data or code?
- [x] Needs code

## Reference
![how combos work]({{IMG}}ui/s3_how_it_works.jpg)

=== S3-5 | S3 UI: event playback sequencer (phases, fast-forward, speed setting) | ui,P0 | S3 · Matches & combos
**Priority:** P0 · **Size:** M · **Depends on:** #{{S3-4}}, #{{S0-7}}

## Goal
Turns with many events (shift → bumps → effects → matches → cascades → enemies → ticks) play as clear, ordered beats that never feel slow, and the player can tap to skip ahead.

## Why
devquestions: *"How much board animation can happen before turns feel slow?"* On mobile, a 3-second turn kills the loop. Time per turn is a budget, so treat it like one.

## Do
- `src/view/sequencer.gd`: takes the event list and groups it into **beats** by phase. Each beat is played (parallel tweens inside a beat, beats in series) and awaited.
- Budget: `turn_budget_ms` (default 900). If the planned total is over budget, scale every beat down proportionally (min 40%).
- Tap anywhere during playback = finish instantly (snap to the final state).
- Settings: animation speed 0.5× / 1× / 2× / instant (wired up in #{{M-5}}).
- Log line, combo callout and FX hook into beats, not into raw events.

## Done when
- [ ] A worst-case turn (combo 4 + 3 enemy attacks) plays in ≤ 1.2 s at 1×.
- [ ] Tap-to-skip never desyncs (dev assert as in #{{S0-7}}).

## Data or code?
- [x] Needs code

=== S3-6 | S3 Art: match highlight, chain lightning, combo callout, particles | art,P1 | S3 · Matches & combos
**Priority:** P1 · **Size:** L · **Depends on:** #{{S2-6}}, #{{S3-5}}

## Goal
Matches look like the Stage 3 mockup: matched hexes get a bright outline glow, lightning arcs between targets, a gold "Combo x2" callout, and particles, all in code.

## Do
- **Match glow:** the matched hexes' rims pulse to 2× width in the modifier colour, plus an outer outline around the **whole group** (trace the group's outer edges: edges not shared by 2 group members).
- **Chain lightning:** a `Line2D` of 8–12 points between targets, re-jittered every 40 ms for 250 ms, plus a wider faint Line2D underneath for glow; colour from the palette.
- **Fire burst:** `CPUParticles2D` with upward embers; **poison:** a green puff of slow particles; **treasure:** coins arcing to the gold counter.
- **Combo callout:** "Combo x2" in the header font, gold with a dark outline, scaling 0.6 → 1.1 → 1.0 over 300 ms near the board centre (portrait: just above the board).
- Respect reduced motion (#{{M-5}}): no shake, half the particles.

## Done when
- [ ] Side-by-side with the Stage 3 mockup posted here.
- [ ] Holds 60 fps during a combo 4 on a phone.
- [ ] Checked at 390×844 and on desktop.

## Data or code?
- [x] Needs code (FX); colours and particle counts are data

## Reference
![stage 3]({{IMG}}stages/stage3_combos.jpg)
![combo counter]({{IMG}}ui/s3_combo_counter.jpg)
