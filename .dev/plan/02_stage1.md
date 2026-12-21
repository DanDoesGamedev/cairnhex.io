=== S1-1 | S1 Collision: hero + enemy data rows and occupants on hexes | sim,content,P0 | S1 · Collision & bump combat
**Priority:** P0 · **Size:** M · **Depends on:** #{{S0-12}}

## Goal
Enemies exist as occupants on hexes, spawned by edge generation from `data/enemies.json`; the hero's stats come from `data/heroes.json`.

## Why
Combat comes from board logic, so enemies must be *board pieces* (occupants that slide with their hex), not free agents.

## Do
- `data/heroes.json`: `bladebound` → `hp 20, atk 4, armor 0, energy 3` (Stage 0 mockup numbers).
- `data/enemies.json`, three starter rows from devprompt 2:
  - `walker` (skeleton): hp 10, atk 2. Plain contact enemy.
  - `brute`: hp 18, atk 4, armor 1. High HP and bump damage.
  - `crawler`: hp 6, atk 1, `traits: ["spreads_on:poison"]` (the trait is inert until Stage 2).
- Each row: `id, name, hp, atk, armor, min_threat, weight, traits[], art`.
- `data/spawn.json` gains an `enemy` weight; `HexGen` picks the enemy by weight among rows with `min_threat <= threat`.
- `enemies_ride_board` tunable (#{{F7}} row 7): `true` = an occupant moves with its cell (default); `false` = occupants stay on board coordinates while terrain slides under them.
- **Safe spawn radius:** never spawn an enemy adjacent to the hero (tunable `safe_spawn_radius = 1`).
- Tests: no enemy at distance ≤ 1 after 500 seeded shifts; weights respected.

## Done when
- [ ] A new enemy type is a data row (+ an art row) only.
- [ ] Tests pass.

## Data or code?
- [x] Needs code once (occupant spawning); then data only

## Example
```json
[
  { "id": "walker",  "name": "Skeleton", "hp": 10, "atk": 2, "armor": 0, "min_threat": 0,  "weight": 6, "traits": [], "art": "enemy_skeleton" },
  { "id": "brute",   "name": "Brute",    "hp": 18, "atk": 4, "armor": 1, "min_threat": 20, "weight": 2, "traits": [], "art": "enemy_brute" },
  { "id": "crawler", "name": "Crawler",  "hp": 6,  "atk": 1, "armor": 0, "min_threat": 10, "weight": 3, "traits": ["spreads_on:poison"], "art": "enemy_crawler" }
]
```

=== S1-2 | S1 Collision: blocked move becomes a bump attack (both sides take damage) | sim,P0 | S1 · Collision & bump combat
**Priority:** P0 · **Size:** M · **Depends on:** #{{S1-1}}, #{{S1-5}}

## Goal
When a shift is blocked by an enemy, the board doesn't change; hero and enemy exchange damage instead ("Blocked move → bump attack").

## Why
This is the core combat rule from every source: *"If something can't move in, it bumps you or an enemy. That's an attack."*

## Do
- In both movement models, replace `blocked` with `bump` when the blocker is an enemy occupant:
  `{type:"bump", attacker:"hero", target_uid, at, dmg_dealt, dmg_taken}`.
- Order (tunable `bump_order`): `hero_first` (default): hero hits; if the enemy survives, it hits back. Alternative `simultaneous`.
- Damage goes through `Combat.damage(attacker, defender, ctx)` (#{{S1-5}}).
- Enemy killed → `{type:"kill", uid}`; the occupant is cleared; **the board still doesn't shift this turn** (killing costs a turn; tune later).
- Blocked by terrain (`mountain`): a `blocked` event, no damage (stone *modifier* bumps arrive in Stage 2).
- Edge-blocked (line_shift): `blocked`, no damage.
- Tests: bump into a walker → walker 10 → 6, hero 20 → 18 with default numbers; killing blow → no retaliation; board snapshot unchanged except HP.

## Done when
- [ ] Tests pass in both models.
- [ ] The view plays the bump: hero lunge 8 px → impact flash → enemy recoil (#{{S1-7}}).

## Data or code?
- [x] Needs code

## Reference
![bump popup]({{IMG}}ui/s1_bump_popup.jpg)

=== S1-3 | S1 Collision: Hold / Attack action (stand still and strike) | sim,ui,P0 | S1 · Collision & bump combat
**Priority:** P0 · **Size:** S · **Depends on:** #{{S1-2}}

## Goal
The player can **Hold**: skip shifting, attack one adjacent enemy (or none), and pass the turn, so they're never forced to shift into danger.

## Why
The devprompt's "Attack / Stand Still" secondary action. It's also the escape valve that stops "every move is bad" deaths.

## Do
- Action `{type:"hold", target_dir: int or -1}`.
  - Portrait: tap the big Hold button = hold with **auto-target** (the lowest-HP adjacent enemy; ties go clockwise from E). Long-press Hold → tap an adjacent enemy to choose.
  - Desktop: Space = auto; Shift + direction = targeted.
- No board shift and **no threat gain** on Hold.
- Hold damage = `atk × hold_mult` (tunable, default 1.0). Enemies still act after (#{{S1-4}}).
- Unlock the button (it was locked in Stage 0).

## Done when
- [ ] Tests: hold with no adjacent enemies = no damage, the turn advances, threat unchanged.
- [ ] Usable one-handed at 390×844; Space works on desktop.

## Data or code?
- [x] Needs code

=== S1-4 | S1 Collision: enemy turn + intent indicators | sim,ui,P1 | S1 · Collision & bump combat
**Priority:** P1 · **Size:** M · **Depends on:** #{{S1-2}}, #{{S1-3}}

## Goal
After the player's action, every enemy adjacent to the hero attacks; enemies that *will* attack next turn show a red "!" intent.

## Why
Without an enemy phase, standing next to enemies is free. Intents keep deaths readable ("I knew that was coming").

## Do
- Turn phases (`src/sim/turn.gd`): player action → resolve → **enemy phase** → end-of-turn ticks.
- Enemy phase: for each enemy at distance 1 that didn't just take a bump this turn (tunable `bumped_enemies_skip`) → `{type:"enemy_attack", uid, dmg}`.
- Intent: after the phase, mark enemies adjacent to the hero → `{type:"intent", uid, kind:"melee", dmg}`. The view shows a red "!" above the token, plus the damage number on long-press.
- No pathfinding in the MVP: enemies move only by riding the board. (Traits such as "approaches 1 hex per turn" are later data.)

## Done when
- [ ] Tests: two adjacent enemies = two attacks; a bumped enemy doesn't double-hit when `bumped_enemies_skip = true`.
- [ ] Intents are visible at 390×844.

## Data or code?
- [x] Needs code

## Reference
![stage 1 board]({{IMG}}ui/s1_board.jpg)

=== S1-5 | S1 Collision: HP, damage calculation and death state | sim,P0 | S1 · Collision & bump combat
**Priority:** P0 · **Size:** S · **Depends on:** #{{S1-1}}

## Goal
One damage function and one death check that every source uses (bump, hold, enemy, modifiers, gear later).

## Why
One place to read "why did I take 7?" Gear (Stage 4) and modifiers (Stage 2) hook into this function, not into its callers.

## Do
- `src/sim/combat.gd`: `damage(src: Dictionary, dst: Dictionary, base: int, tags: Array, ctx) -> Dictionary` returns `{amount, blocked, killed}`.
  - Formula (from the original GDD, simplified): `max(1, round(base × mult) - armor)`; `mult` starts at 1.0. Gear and status hooks adjust it in later stages through a small `modifiers` list on the context, not new branches.
- Hero death → `{type:"hero_died", cause}` → the run ends (placeholder screen until #{{S5-2}}).
- Tests: armor floors at 1 damage; a killing blow sets `killed`; hero death emits once.

## Done when
- [ ] All damage in the codebase goes through `Combat.damage` (grep in review).
- [ ] Tests pass.

## Data or code?
- [x] Needs code

=== S1-6 | S1 UI: preview a move before committing (press-and-hold, hover) | ui,P1 | S1 · Collision & bump combat
**Priority:** P1 · **Size:** M · **Depends on:** #{{S1-4}}, #{{S0-7}}

## Goal
Before committing, the player can see what a direction will do: the ghost slide, the bump damage either way, and which enemies will attack after.

## Why
devquestions: *"Does the player see all consequences before committing to a slide?"* On a phone a mis-swipe that kills you feels unfair. A preview turns death into the player's own mistake, which is the feeling the game is after.

## Do
- The sim runs on a **copy**: `Board.from_snapshot(board.snapshot())` with an RNG copy, so a preview never changes state. Show only deterministic parts; new edge hexes appear as "?" (until #{{S2-4}} adds the incoming preview).
- Touch: **press-and-hold** a swipe (finger down, moved past the threshold, not lifted) → preview shows; lift = commit; drag back to the start = cancel.
- Desktop: hovering a pad button or neighbour hex shows the preview; click commits.
- Preview visuals: affected hexes at 60% alpha offset in the slide direction; damage chips (`-4` / `-2`) on hero and target; red outline on enemies that will attack.
- Tunable `preview_enabled` (on by default).

## Done when
- [ ] The preview always matches what the commit then does (dev assert: preview events == commit events, excluding spawns).
- [ ] Works at 390×844 with one thumb; cancel is reliable.

## Data or code?
- [x] Needs code

=== S1-7 | S1 Art: code-art enemy tokens, HP bars and hit feedback | art,P1 | S1 · Collision & bump combat
**Priority:** P1 · **Size:** L · **Depends on:** #{{S0-9}}, #{{S1-2}}

## Goal
Enemies drawn in code in the mockup style (dark silhouette on a red ring with a small HP bar), plus hit feedback: lunge, flash, floating damage number, small screen shake.

## Why
Combat readability: you must tell enemy from hero, and feel the hit, in a 48 px hex.

## Do
- `token_painter.gd` gains `draw_enemy(ci, size, row)`. A silhouette is chosen by `row.params.shape`:
  - `skeleton`: a skull circle + 2 eye holes + rib lines + a bow/blade line.
  - `brute`: a wide shoulders polygon + horns.
  - `crawler`: a low oval body + 6 leg lines.
  - Ring: `enemy_ring` red, the same fake glow as the hero.
- HP bar: a small 2-tone bar under the token + a heart pip + a number at ≥ 12 px; it hides at full HP in portrait (tunable).
- Hit FX (all in `src/view/fx/`):
  - Floating number: a `Label` tweens up 20 px and fades over 600 ms; red for damage, green for heal; the number scales with damage.
  - Flash: a `modulate` white blink of 60 ms on the hit token.
  - Shake: board `position` jitter of 3 px for 120 ms on hero damage only; off in reduced motion.
  - Impact spark: `CPUParticles2D` (works on Compatibility/web), 8–12 sparks, orange.
- Palette and shapes are rows in `art/art.json`.

## Done when
- [ ] All three enemies are distinguishable in greyscale at 48 px.
- [ ] A bump reads clearly with the sound off.
- [ ] Checked at 390×844 and on desktop.

## Data or code?
- [x] Needs code (painters/FX); enemy looks are data rows

## Reference
![stage 1]({{IMG}}stages/stage1_collision.jpg)

=== S1-8 | S1 UI: combat log + turn/threat counter | ui,P2 | S1 · Collision & bump combat
**Priority:** P2 · **Size:** S · **Depends on:** #{{S1-2}}, #{{S0-3}}

## Goal
A short, readable log of what just happened ("Skeleton bumps into you! You deal 4 damage. It deals 2.") and a visible turn + threat counter.

## Why
It explains outcomes without the player having to watch every animation. The tutorial (#{{M-4}}) reuses its strings.

## Do
- `src/ui/log_formatter.gd`: event → string, using templates in `data/strings.json`. This is the single place for player-facing text, which keeps localisation possible later.
- Portrait: the event strip shows the **last line**; tap → bottom sheet with the last 30 lines.
- Landscape: a panel with the last 5 lines.
- Counter: `Turn N · Threat T` in the top bar; the threat number pulses when it crosses a breakpoint (breakpoints arrive in #{{S5-1}}).

## Done when
- [ ] Every event type from Stages 0–1 has a template (a missing template logs a warning in dev).
- [ ] Readable at 390×844 (≥ 13 px).

## Data or code?
- [x] Needs code once; then strings are data

## Reference
![combat log]({{IMG}}ui/s1_combat_log.jpg)
