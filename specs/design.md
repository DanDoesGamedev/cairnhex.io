# Cairnhex — Design

> **One line:** Shift a hex dungeon around your hero, bump enemies, chain tile combos, loot, die, keep one item, and go deeper.

| Status | Size | Players | Stack | Based on |
|---|---|---|---|---|
| wip | multi-month | solo | Godot 4.6, **GDScript** (no Mono), Web export (Compatibility renderer, single-threaded) | Relics of the Fallen (board-shift turns), Halls of Torment (stash and meta), Diablo 2 (affix loot), match-3 |

**Kill if:** the Stage 0 playtest (#movement decision issue) finds that neither movement model is fun to repeat for 5 minutes with no enemies or loot.

**Platform:** web only (GitHub Pages and the DDGD hub). **Mobile first:** portrait 390×844 touch is the primary layout; desktop landscape is a second layout of the same scenes.

**Visual target:** the *simple* stage mockups in [`.dev/reference/stages/`](../.dev/reference/stages/) (dark dungeon, bevelled hex tiles, gold-trimmed panels, glowing modifier rims). Placeholders are **code art** (drawn with `_draw()`, shaders, `StyleBoxFlat`), no image files until the Release art pass. `hifi_not_target_stash.jpg` is **not** the target.

---

## 1. Core loop

```mermaid
flowchart LR
  A[Loadout from stash] --> B[Swipe / tap a direction]
  B --> C[Step, or bump and shift the line]
  C --> D[Bumps, modifiers, matches, cascades]
  D --> E[Enemies react, threat +1 per new hex]
  E --> F{Hero dead?}
  F -- no --> B
  F -- yes --> G[Run summary, keep 1 item]
  G --> A
```

- **Hook:** you shift the dungeon by what you do in it. Empty ground is free to walk; killing or taking something slides the line and lets a new hex in.
- **Fail state:** hero HP reaches 0.
- **Win state (MVP):** reach the depth goal (boss at threat 200). Endless after that.

## 2. Rules (prototype defaults; every number lives in `data/tunables.json`)

### Turn
1. Player picks one of 6 directions. There is no waiting: the board is paused until it slides.
2. What is on the next hex decides the turn:
   - **Empty:** the hero steps onto it. Nothing slides, unless the whole board is empty.
   - **Enemy:** bump attack. The hero hits; a survivor hits back. If it dies, the hero steps in and the line slides.
   - **Pickup:** the hero takes the effect, steps in and the line slides.
   - **Mountain:** the first bump cracks it, the second turns it to boulders. No slide.
   - **Board edge:** nothing happens and no turn is used.
3. Each new hex that slides in adds **+1 threat**. The board gains a ring at the `grow_at` marks, up to radius 5; ring hexes add no threat.
4. Modifiers trigger (`on_enter`, `on_collide`), then matches (3+ connected same modifier), then cascades, repeated until stable.
5. If the board slid, every enemy that was already on it acts once. A red "!" marks who will hit the hero on the next slide. They only move when their hex slides.
   - **Melee:** attacks if beside the hero.
   - **Shooter:** always fires along the way it faces. The shot stops at the first hero, enemy, item or mountain, and harms it. Nobody aims at items on purpose.
6. Items have HP. One that runs out shatters and its effect is lost.
7. Status ticks (poison, burn). Death check.

### Movement models (`line_shift` chosen in #20; `slide_all` stays as a dev option)
- **A · `slide_all`:** hero fixed at the centre; every hex slides one step opposite the input; the far-edge hexes leave; new hexes enter on the leading edge.
- **B · `line_shift`:** hero moves one hex; only the line the hero moved along shifts; front hex drops off, new hex enters at the back (original GDD).

### Events (what a turn returns)
`Turn.resolve(board, dir, ctx)` changes the board and returns a list of events. Views animate them; tests assert on them.

| Event | Fields |
|---|---|
| `shift` | `dir`, `model` |
| `move` | `uid`, `from`, `to` |
| `step` | `dir`; a move onto empty ground, followed by `hero_move` |
| `spawn` | `uid`, `at`, `offset` (slide direction), `terrain`, `occupant` |
| `grow` | `radius`; always last, followed by a `spawn` per ring hex |
| `bump` | `dir`, `uid`, `at`, `enemy`, `dealt`, `taken`, `hp` (left) |
| `kill` | `uid`, `at`, `enemy`, `by` (`hero` or `shot`) |
| `shot` | `uid`, `at`, `to`, `enemy`, `hit` (`hero`, `enemy`, `pickup`, `terrain` or empty), `target` (uid), `dealt` |
| `hurt` | `uid`, `at`, `dealt`, `hp` (left): harm to an enemy or item from anything but the hero |
| `shatter` | `uid`, `at`, `pickup` |
| `pickup` | `uid`, `at`, `pickup`, `op`, `amount` |
| `crack` | `uid`, `at`, `dir`, `terrain`, `cleared` |
| `enemy_attack` | `uid`, `at`, `enemy`, `dealt` |
| `hero_died` | `cause` (enemy id); always last |
| `despawn` | `uid`, `at`, `offset` |
| `hero_move` | `from`, `to` (`line_shift` only) |
| `recentre` | `offset`; the events after it are a second slide |
| `threat` | `delta`, `total` (once per turn) |
| `blocked` | `at`, `dir`, `reason` (`terrain` or `edge`); always alone, and the board is unchanged |

### Edge cases
- `uid` is the hex's id. An occupant always moves with its hex, so it needs no id of its own.
- Terrain with `blocks` and no `hits` can't be broken.
- Two triggers on one hex: resolve in `data/tunables.json` → `resolve_order`.
- Cascade guard: stop after `cascade_max` loops.

## 3. Content as data

The sim reads rows; it never hard-codes them.

| File | One row is | Key fields |
|---|---|---|
| `data/tunables.json` | one feel constant | see table below |
| `data/terrain.json` | a hex terrain | `id`, `name`, `blocks`, `hits`, `becomes`, `enemy_mult`, `art` |
| `data/pickups.json` | something to walk onto | `id`, `name`, `hp`, `min_threat`, `weight`, `effect{op,amount,stat}`, `art` |
| `data/modifiers.json` | a tile modifier | `id`, `name`, `triggers{on_enter,on_collide,on_match}`, `effect`, `art` |
| `data/enemies.json` | an enemy | `id`, `attack` (`melee` or `shot`), `hp`, `atk`, `armor`, `min_threat`, `weight`, `terrain{id: weight multiplier}`, `art` |
| `data/difficulties.json` | a difficulty | `id`, `name`, `enemy_mult` |
| `data/heroes.json` | a hero | `id`, `hp`, `atk`, `energy`, `passive`, `skills` |
| `data/strings.json` | player-facing text | key: text |
| `data/dev_actions.json` | a dev panel row | `id`, `label`, `type`, `key`, `options` |
| `data/items.json` | an item base | `id`, `slot`, `base_stats`, `art` |
| `data/affixes.json` | an affix | `id`, `kind` (prefix/suffix), `slots`, `stat` or `hook`, `range`, `tier` |
| `data/spawn.json` | a spawn table | `threat_min`, `weights` (terrain), `enemy_chance`, `enemy_share` (share of hexes that should hold an enemy), `pickup_chance` |
| `data/threat.json` | a breakpoint | `at`, `effects[]` |
| `art/art.json` | a code-art painter row | `id`, `painter`, `palette`, `params`, optional `file` override |

```json
{ "id": "poison", "name": "Poison", "triggers": { "on_enter": true, "on_collide": true, "on_match": true },
  "effect": { "op": "apply_status", "status": "poison", "stacks": 3, "max": 10 }, "art": "mod_poison" }
```

### What slides in

Enemy chance for a new hex = `enemy_chance` for the current threat × terrain × difficulty × crowd.

- **Crowd** = enemies this board size should hold (`enemy_share` × hexes) ÷ enemies on it now, kept between `crowd_min` and `crowd_max`. An emptier board fills faster.
- **Which enemy:** `weight` × its multiplier for that terrain, from rows whose `min_threat` has been reached.
- Nothing ever appears on a hex that is already on the board.

### Tunables (`data/tunables.json`), starting values

| Key | Meaning | Start |
|---|---|---|
| `movement_model` | `slide_all` or `line_shift` | `line_shift` |
| `slide_on` | `line_shift`: slide only for `occupied` hexes, or `always` | `occupied` |
| `directions` | 4 or 6 | 6 |
| `hex_orientation` | `pointy` or `flat` | `pointy` |
| `board_radius` | board size at the start of a run (radius 2 = 19 hexes) | 2 |
| `grow_at` | threat at which each radius grows by one | 2: 12, 3: 30, 4: 60 |
| `safe_spawn_radius` | enemies never appear this close to the hero | 1 |
| `enemies_act_on` | enemies act when the board `slide`s, or on every `move` | `slide` |
| `crowd_min`, `crowd_max` | limits of the crowd factor | 0.25, 3 |
| `difficulty` | row in `data/difficulties.json` | `normal` |
| `grow_zoom_ms`, `grow_step_ms`, `grow_flip_ms` | growth: zoom out, gap between hexes, one flip | 350, 20, 200 |
| `shot_ms_per_hex` | shot speed | 45 |
| `preview_enabled`, `preview_ms` | show the turn while a swipe is held this long | on, 180 |
| `shift_ms` | slide tween time | 200 |
| `threat_per_hex` | threat per generated hex | 1 |
| `threat_step` | breakpoint size | 50 |
| `match_min` | cluster size for a match | 3 |
| `cascade_max` | cascade loop guard | 8 |
| `swipe_min_px` | swipe distance threshold | 24 |
| `input_sense` | `walk` (go towards the swipe) or `push` (hexes slide along the swipe) | `walk` |
| `recentre_every` | `line_shift`: bring the hero back to the middle every N moves (0 = never) | 0 |
| `camera_follow` | `line_shift`: how far the camera follows the hero (0 to 1) | 0 |
| `layout.*` | HUD zone sizes in CSS pixels | |

## 4. Screens

```mermaid
flowchart LR
  T[Title] --> L[Loadout / Stash] --> P[Run] --> D[Death: summary + keep 1] --> L
  P --> S[Pause / Settings]
```

Portrait layout (390×844): top bar (HP, energy, threat, depth, menu) → board (about 420 px tall) → event strip (last log line, tap to expand) → action bar (skills, from the MVP) → bottom sheets (Inventory, Stash, Log). Desktop landscape: the same nodes re-anchored into left/right panels, as in the mockups.

## 5. MVP (first build)

See the milestones in the Epic. MVP = Stage 0–5 prototype loop + title/tutorial + 1 hero + 6 enemies + 6–8 modifiers + ~30 items + 1 boss + save + hub `live` 1.0.

## 6. Roadmap

Milestones: `F · Foundation` → `S0 Movement` → `S1 Collision` → `S2 Modifiers` → `S3 Combos` → `S4 Loot` → `S5 Death & Stash` → `MVP` → `Release`. One issue = one thing; see the Epic for the ordered list.

## 7. Inspiration

- **Source notes:** `Cairnhex-original/.dev/*.zip` (devprompts, devquestions, stage mockups). Read as reference, **not spec**.
- **Relics of the Fallen:** the turn is a small board puzzle; movement is the main verb. Take the feel; don't copy names, art or layouts.
- **Halls of Torment:** shared stash; loot matters across runs. Take: keep-one-item, stash, optional timed mode (Release).
- **Diablo 2:** prefix/suffix affixes, rarity colours.

## 8. Open questions

Tracked as `decision` issues so they show up in one filter. Don't answer them in code.
