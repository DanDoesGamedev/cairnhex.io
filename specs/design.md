# Cairnhex — Design

> **One line:** Shift a hex dungeon around your hero, bump enemies, chain tile combos, loot, die, keep one item, and go deeper.

| Status | Size | Players | Stack | Based on |
|---|---|---|---|---|
| wip | multi-month | solo | Godot 4.6, **GDScript** (no Mono), Web export (Compatibility renderer, single-threaded) | Relics of the Fallen (board-shift turns), Halls of Torment (stash and meta), Diablo 2 (affix loot), match-3 |

**Kill if:** the Stage 0 playtest (#movement decision issue) finds that neither movement model is fun to repeat for 5 minutes with no enemies or loot.

**Platform:** web only (GitHub Pages and the DDGD hub). **Mobile first:** portrait 390×844 touch is the primary layout; desktop landscape is a second layout of the same scenes.

**Mood:** dark supernatural horror in a muted, Diablo 2-like palette. Nothing glows brightly; a modifier marks the ground with a thin rim, a motif and slow movement, never a big icon. The hero wears what is equipped.

**Minimalist UI:** show only what the player needs right now; no taglines, nothing said twice. Whatever is tucked away must be **as easy to reach by touch as by mouse**: a tap or a long press, never hover alone.

**Visual target:** the *simple* stage mockups in [`.dev/reference/stages/`](../.dev/reference/stages/) (dark dungeon, bevelled hex tiles, gold-trimmed panels, glowing modifier rims). Placeholders are **code art** (drawn with `_draw()`, shaders, `StyleBoxFlat`), no image files until the Release art pass. `hifi_not_target_stash.jpg` is **not** the target.

---

## 1. Core loop

```mermaid
flowchart LR
  A[Loadout from stash] --> B[Swipe / tap a direction]
  B --> C[Step, or bump and shift the line]
  C --> D[Bumps, modifiers, matches, cascades]
  D --> E[Enemies react, threat +1 per round]
  E --> F{Hero dead?}
  F -- no --> B
  F -- yes --> G[Run summary, keep 1 item]
  G --> A
```

- **Hook:** every step slides the line you walk along and lets a new hex in, so each move also reshapes the dungeon.
- **Fail state:** hero HP reaches 0.
- **Win state (MVP):** reach the depth goal (boss at threat 20). Endless after that.

## 2. Rules (prototype defaults; every number lives in `data/tunables.json`)

### Turn and round

A **turn** is one hex move. A **round** is 10 turns. **Threat** starts at 1 and rises by 1 every 3 rounds.

1. Player picks one of 6 directions. There is no waiting. Walking at the board edge does nothing and uses no turn.
2. **Faster enemies act** (Speed above the hero's), fastest first. No enemy may hit the hero on the turn they first come within its reach (`arrival_grace`).
3. **The hero moves.** What is on the next hex decides how:
   - **Empty or a pickup:** the hero steps in (taking the effect) and the line slides.
   - **Enemy:** bump attack. The hero hits, a survivor hits back unless it is a pacifist or has already acted. If it dies, the hero steps in and the line slides.
   - **Mountain:** the first bump cracks it, the second turns it to boulders. No slide.
   - **Cracked stone:** the bump caves it in and leaves a hole. No slide.
   - **Hole:** the hero steps in and the line behind closes the gap. Nothing beyond the hole moves.
4. **Matches go off**, one at a time (see *Matches and combos*).
5. **The other enemies act**, fastest first. Whoever slid in this turn waits. Nobody attacks twice in a turn, except through Speed.
6. End of turn, in this order: modifiers with `turn_end` (fire), lit fuses, conditions and regen (hero first).
7. Every 10th turn ends the round. The board gains a ring at the `grow_at` marks open to this run (see *After a run*). The next incoming hexes are rolled.

**What a slide moves**

| Where | The hex | Whoever stands on it |
|---|---|---|
| Behind the hero | slides along | rides with it |
| Ahead of the hero | slides on, or fills the first hole ahead | **stays put**; the ground changes under them |

Nothing is ever pushed off the board. A mountain that slides under someone breaks into boulders. Items have HP; one that runs out shatters and its effect is lost.

### Modifiers (`data/modifiers.json`, run by `src/sim/effects.gd`)

| Moment | When |
|---|---|
| `enter` | the hero steps onto the hex, just before the slide |
| `under` | the hex slides under an enemy or item |
| `bump` | the hero bumps the hex, or whoever stands on it (after the blows) |
| `turn_end` | every turn |
| `match` | it is part of a match; the effects run once for the whole group |

| Modifier | Does |
|---|---|
| Poison | enter, under, bump: Poisoned 2 (stacks to 10; loses as much health as turns left) |
| Fire | enter, under: Burning for 2 turns. Turn end: 1 damage to everything next to it, items too |
| Lightning | enter, under, bump: 3 damage to the nearest enemy within 2, then one jump. Works once |
| Cracked stone | blocks. bump, under: caves in; whoever stood there is lost, with their gold |
| Treasure | enter: 3 to 6 gold. Works once |

A condition starts to count the turn after it lands. Effects are the ops in `Effects.OPS`; a new op needs code, a new modifier doesn't.

### Matches and combos (`src/sim/matches.gd`)

Hexes with the same modifier match when they form the shape set by `match_shape`. Whoever stands on them doesn't matter. Cracked stone never matches.

| `match_shape` | Matches |
|---|---|
| `trio` (default) | `match_min` or more touching, however they lie |
| `triangle` | three that all touch each other |
| `line` | `match_min` or more in a straight row |
| `flower` | one hex and all six around it |
| `either` | `line` or `flower` |

| Match | Does |
|---|---|
| Poison | Poisoned 3 for every enemy on or next to the group |
| Fire | 4 damage to everything on or next to the group, **the hero too** |
| Lightning | 6 damage to every enemy on the group, then to the 2 nearest others |
| Treasure | 5 to 8 gold for each hex |
| Forest, Boulders, Pool | 1 gold for each hex; only with `match_scope` on `terrain_too` |

- **Strength:** × (1 + `match_size_bonus` for each hex over `match_min`) × (1 + `combo_step` for each step of the combo).
- **Afterwards** the modifiers are used up (`match_leaves`: `one` keeps the hex nearest the hero). `match_refill`: `regrow` rolls new ones in their place.
- **Cascade:** the board is searched again after each match, at most `cascade_max` times. Each further match in the turn raises the **combo**; with `combo_window` above 0, so does a match within that many turns.
- A new board or ring never holds a ready-made match.
- The preview outlines what will match, so a match is always a choice.

### Gold and abilities

- **Gold:** an enemy that dies leaves a pile (`gold: [least, most]` on its row), unless it fell into a hole. A killing bump steps onto it at once.
- **Abilities** (`data/abilities.json`): `death` runs when the enemy dies (Rotling: poison on its hex). `fuse` lights when the hero comes within `reach` and goes off `turns` later (Emberling: 4 damage around it, then a hole). Lit fuses show a countdown and hatching.

### Incoming hexes

The hex behind the board for each of the 6 steps is rolled in advance (`board.incoming`) and shown small on the rim while a move is previewed (`incoming_visible`: `none`, `on_preview`, `always`). It changes only when the hero moves.

### Stats

Hero and enemies share one stat block (`src/sim/stats.gd`; words in `data/stats.json`).

| Stat | Rule |
|---|---|
| Strength | Melee damage = Strength + melee weapon + melee modifiers, at least 1. A row without it can't bump or hit back |
| Perception | Ranged damage = Perception + ranged weapon + ranged modifiers. Greyed out without a ranged weapon |
| Arcana | Spell power = Arcana + spell + spell modifiers. Shows `-` until spells exist |
| Vitality | Max HP = 10 + Vitality × Level for heroes and bosses, Vitality + Level for enemies |
| Speed | Higher acts first. At least twice the opponent's Speed: attack twice |
| Block | Each hit loses this much, to a minimum of 1 |
| Accuracy | 100% unless changed. A hit misses if d100 + the target's Dodge beats it |
| Dodge | See Accuracy. 0% never avoids a 100% attacker |
| Armour | Lost before HP; doesn't regenerate, can be added to. Shown as steel plates on the hero and over HP bars; losing it floats up in steel blue, and the last point breaks off in shards |
| Regen | HP per round, tracked in tenths |

The last five show only when they differ from normal. Each enemy level is +1 HP, Strength and Perception; threat breakpoints add levels (below).

Gear and perks can also give flat **Health**, which is not multiplied by level as Vitality is.

### Loot

- **Item** = `{base, level, affixes: [{id, value}], ancestral}`. Rarity is counted from its affixes: none is plain, up to one of each kind is magic, more is rare (at most two of each). Resolved numbers are never saved, so a rebalance reaches old items.
- **Item level** = threat. An affix value is its `roll`, plus 1 for every `grow` item levels.
- **Sources** (`data/drops.json`): any kill, a brute, an elite (always), stepping on treasure, a treasure match (always), and a **chest**, an item you walk onto.
- **When:** finds wait in `hero.finds` until the turn has played, then open one at a time: wear, put in the bag, or leave.
- **Bag:** a `bag_size` grid. Items take up cells by slot (`data/slots.json`). Wearing something is free, but not while a turn plays.
- **Worn armour** is topped up at the start of each round.

### Gear and perks: one engine (`src/sim/gear.gd`)

An affix or perk row has exactly one of:

| Field | Does |
|---|---|
| `stat` | Adds to a stat, or to `health` |
| `rule` | Changes how the board works, e.g. lightning is wild in matches, fire triggers twice, enemies arrive poisoned |
| `hook` | `{on, id?, op, condition?}`: an effect at a moment (`match`, `kill`, `hit`, `struck`, `crack`, `round`) |

A hook never sets off other hooks. The Viper Loop from the mockup, as an item:

```json
{ "base": "band", "level": 5, "ancestral": false,
  "affixes": [ { "id": "serpents", "value": 3 }, { "id": "thorned", "value": 4 }, { "id": "venom", "value": 2 } ] }
```

### Experience and perks

- A kill gives the enemy's `xp`, more for its level. `data/levels.json` holds what each level needs; the last row repeats.
- A level raises max health and heals by as much, then opens the **perk flower**: 7 perks whose `needs` are met, leaning (`perk_path_lean`) towards paths already begun.
- A **reroll** never shows the perks just turned down, and shrinks the flower: 7, 5, 3, 1 (`perk_flower`).
- Four paths of three (blade, venom, storm, stone), plus small perks that can be taken again.

### Threat breakpoints (`data/threat.json`)

| Threat | What changes, for **new** hexes only |
|---|---|
| 3 | Enemies are 2 levels higher |
| 6 | 3 more levels, and elites: `elite_bonus` more of every stat, a gold ring, always a drop |
| 9 | 4 more levels, 20% more enemies, 30% more modifiers |
| 12 | 5 more levels, twice the elites |
| 15, then every 3 | 7 more levels |

### After a run

- **Summary:** counted from the events of the run (`src/core/run_stats.gd`).
- **Reaper:** see *Equipment and death* below. **Stash:** `stash_size` items.
- **Next run:** bring up to `loadout_slots` ancestral items, one for each slot. Starting threat = 1 + their power × `threat_per_power`, at most `start_threat_max`. The board starts at the size that threat has, as far as growth is unlocked.
- **Board growth unlocks by playing:** the first ring (threat 4) is open to everyone. The rings at threat 8 and 12 each open for good once a run has reached that threat, and count from the next run on. The summary says when one opens; the threat popup says what opens the next.
- **Ancestral gear is never lost:** what you bring is a copy, so the stash only grows. The reaper adds to it. `ancestral_returns` (dev panel) can switch this off: then what you bring has to be won back.
- **Save:** `user://save.json` (IndexedDB in a browser), versioned, with a migration for each step (`src/core/save_file.gd`).

### Traits (`data/traits.json`)

| Trait | Rule |
|---|---|
| Aggressive | Attacks when next to the hero, or when the hero is in its line if ranged (it turns to aim) |
| Ranged (x) | Fires up to x hexes at the first hero, enemy, item or mountain. Without Aggressive it fires the way it faces, every turn |
| Pacifist | Never attacks, even when hit |

**Warnings:** "!" on an enemy that will hit the hero if nothing changes (red: before your move, orange: after it), and red hatching along the line of a shot and around a lit fuse. Selecting a shooter outlines every hex it can reach.

### Movement models (`line_shift` chosen in #20; `slide_all` stays as a dev option)
- **A · `slide_all`:** hero fixed at the centre; every hex slides one step opposite the input; the far-edge hexes leave; new hexes enter on the leading edge.
- **B · `line_shift`:** hero moves one hex; only the line the hero moved along shifts; front hex drops off, new hex enters at the back (original GDD).

### Events (what a turn returns)
`Turn.resolve(board, dir, ctx)` changes the board and returns a list of events. Views animate them; tests assert on them.

| Event | Fields |
|---|---|
| `shift` | `dir`, `model` |
| `move` | `uid`, `from`, `to` |
| `spawn` | `uid`, `at`, `offset` (slide direction), `terrain`, `occupant` |
| `grow` | `radius`; always last, followed by a `spawn` per ring hex |
| `bump` | `dir`, `uid`, `at`, `enemy`, `dealt`, `taken`, `hp` (left), `swings[{by, chance, miss, dealt, hp, armour}]` |
| `kill` | `uid`, `at`, `enemy`, `cause` (`hero`, `shot`, `hole`, or a modifier, condition or ability id) |
| `stay` | `uid` (hex it stood on), `to_uid` (hex now under it), `at`: an occupant kept its place in a slide |
| `trigger` | `uid`, `at`, `modifier`: followed by what it did |
| `bolt` | `at`, `to` |
| `hero_hurt` | `dealt`, `soaked`, `hp`, `armour`, `cause`: harm to the hero from anything but an attack |
| `paint`, `destroy`, `crumble` | `uid`, `at`, and the new `modifier` or `terrain` |
| `match` | `id`, `terrain` (is it ground, not a modifier), `cells[]`, `size`, `combo`: followed by what it did |
| `flatten` | `uid`, `at`, `terrain`: matched ground is used up |
| `drop`, `gold` | `uid`, `at`, `occupant` or `amount` |
| `fuse`, `blast` | `uid`, `at`, `enemy`, `left` |
| `nudge` | `at`, `dir`: a bump into a blocking modifier |
| `shot` | `uid`, `at`, `to`, `dir`, `enemy`, `miss`, `hit` (`hero`, `enemy`, `pickup`, `terrain` or empty), `target` (uid), `dealt` |
| `hurt` | `uid`, `at`, `dealt`, `soaked`, `hp` (left), `cause`: harm to an enemy or item from anything but the hero |
| `shatter` | `uid`, `at`, `pickup` |
| `pickup` | `uid`, `at`, `pickup`, `op`, `amount` |
| `crack` | `uid`, `at`, `dir`, `terrain`, `cleared` |
| `enemy_attack` | `uid`, `at`, `enemy`, `dealt`, `swings` |
| `condition` | `uid` (-1: the hero), `at`, `condition`: someone gains it |
| `regen` | `uid` (-1: the hero), `amount`, `hp` |
| `hero_died` | `cause` (id of an enemy, modifier, condition or ability); always last |
| `despawn` | `uid`, `at`, `offset` |
| `hero_move` | `from`, `to` (`line_shift` only) |
| `recentre` | `offset`; the events after it are a second slide |
| `round` | `round`, `threat`, `rose`: a new round begins |
| `breakpoint` | `id`, `threat`: threat crossed a row of `data/threat.json` |
| `loot` | `uid`, `at`, `item`: something was found; the player chooses after the turn |
| `gear` | `from` (affix or perk id), `op`, `amount`: gear did something (log only) |
| `plate` | `amount`, `armour`: worn armour topped up |
| `level_up` | `level` |
| `blocked` | `at`, `dir`, `reason` (`terrain`, `edge` or `no_strength`); always alone, and the board is unchanged |

### Edge cases
- `uid` is the hex's id. An occupant can change hexes in a slide; `stay` says from which to which. What must follow a unit (`acted`, `ready`, `fuse`) is kept on the unit.
- `slide_all` (dev option) keeps the old rule: occupants always ride their hex and can leave the board.
- Terrain with `blocks` and no `hits` can't be broken.
- Two triggers on one hex: resolve in `data/tunables.json` → `resolve_order`.
- Cascade guard: stop after `cascade_max` matches.

## 3. Content as data

The sim reads rows; it never hard-codes them.

| File | One row is | Key fields |
|---|---|---|
| `data/tunables.json` | one feel constant | see table below |
| `data/terrain.json` | a hex terrain | `id`, `name`, `blocks`, `hits`, `becomes`, `enemy_mult`, `art` |
| `data/pickups.json` | something to walk onto | `id`, `name`, `text`, `hp`, `min_threat`, `weight`, `effect{op,amount,stat,condition}`, `art` |
| `data/stats.json`, `data/traits.json` | a stat or trait and its words | `id`, `name`, `icon`, `text`, `detail` |
| `data/weapons.json` | a weapon | `id`, `name`, `kind` (`melee` or `ranged`), `damage`, `inflicts` |
| `data/conditions.json` | a buff or debuff | `id`, `name`, `good`, `icon`, `turns`, `text`, `stats{stat: change}`, `damage`, `stacks`, `max`, `cause` |
| `data/modifiers.json` | a tile modifier | `id`, `name`, `text`, `detail`, `cause`, `rules[{on[], effects[{op, ...}]}]`, `blocks`, `spent` (works once), `art` |
| `data/abilities.json` | an enemy ability | `id`, `name`, `icon`, `text`, `detail`, `cause`, `when` (`death` or `fuse`), `reach`, `turns`, `effects[]` |
| `data/enemies.json` | an enemy | `id`, `level`, `stats{}`, `traits{id: x}`, `abilities[]`, `gold[least, most]`, `melee`, `ranged`, `min_threat`, `weight`, `terrain{id: weight multiplier}`, `text`, `art` |
| `data/difficulties.json` | a difficulty | `id`, `name`, `enemy_mult` |
| `data/heroes.json` | a hero | `id`, `level`, `stats{}`, `traits{}`, `melee`, `ranged`, `text`, `art`; later its skills and energy source |
| `data/strings.json` | player-facing text | key: text |
| `data/dev_actions.json` | a dev panel row | `id`, `label`, `type`, `key`, `options` |
| `data/slots.json` | an equipment slot | `id`, `name`, `size` (cells in the bag) |
| `data/items.json` | an item base | `id`, `name`, `slot`, `level_min`, `weight`, `weapon`, `stats{}`, `art` |
| `data/affixes.json` | an affix | `id`, `name`, `kind` (prefix/suffix), `slots`, `level_min`, `weight`, `roll[least, most]`, `grow`, `text`, and `stat`, `rule` or `hook` |
| `data/drops.json` | a source of loot | `id`, `chance`, `rare` (added to the chance of a rare) |
| `data/levels.json` | a hero level | `xp` needed for the next |
| `data/perks.json` | a perk | `id`, `name`, `path`, `needs[]`, `repeat`, `icon`, `text`, `value`, and `stat`, `rule` or `hook` |
| `data/spawn.json` | a spawn table | `threat_min`, `weights` (terrain), `enemy_chance`, `enemy_share` (share of hexes that should hold an enemy), `pickup_chance`, `modifier_chance`, `modifiers` (weights) |
| `data/threat.json` | a breakpoint | `at`, `every`, `name`, `icon`, `text`, `effects[{op, amount}]` (`level`, `elite`, `enemies`, `modifiers`) |
| `art/art.json` | a code-art painter row | `id`, `painter`, `palette`, `params`, optional `file` override |

```json
{ "id": "poison", "name": "Poison", "cause": "poison", "art": "mod_poison", "text": "...", "detail": "...",
  "rules": [ { "on": ["enter", "under", "bump"], "effects": [ { "op": "condition", "condition": "poisoned", "turns": 2 } ] } ] }
```

### What slides in

Enemy chance for a new hex = `enemy_chance` for the current threat × terrain × difficulty × crowd.

- **Crowd** = enemies this board size should hold (`enemy_share` × hexes) ÷ enemies on it now, kept between `crowd_min` and `crowd_max`. An emptier board fills faster.
- **Which enemy:** `weight` × its multiplier for that terrain, from rows whose `min_threat` has been reached.
- Nothing ever appears on a hex that is already on the board, except gold and what a dying enemy leaves.
- Enemies and modifiers never arrive next to the hero.

### Tunables (`data/tunables.json`), starting values

| Key | Meaning | Start |
|---|---|---|
| `movement_model` | `slide_all` or `line_shift` | `line_shift` |
| `directions` | 4 or 6 | 6 |
| `hex_orientation` | `pointy` or `flat` | `pointy` |
| `board_radius` | board size at the start of a run (radius 2 = 19 hexes) | 2 |
| `grow_at` | threat at which each radius grows by one | 2: 4, 3: 8, 4: 12 |
| `grow_open` | how many of those marks are open from the first run (0 switches growth off) | 1 |
| `safe_spawn_radius` | enemies never appear this close to the hero | 1 |
| `crowd_min`, `crowd_max` | limits of the crowd factor | 0.25, 3 |
| `difficulty` | row in `data/difficulties.json` | `normal` |
| `grow_zoom_ms`, `grow_step_ms`, `grow_flip_ms` | growth: zoom out, gap between hexes, one flip | 350, 20, 200 |
| `shot_ms_per_hex` | shot speed | 45 |
| `preview_enabled`, `preview_ms` | show the turn while a swipe is held this long | on, 180 |
| `shift_ms` | slide tween time | 200 |
| `round_turns`, `rounds_per_threat` | turns in a round, rounds for each point of threat | 10, 3 |
| `arrival_grace` | no hits on the turn the hero comes within reach | on |
| `incoming_visible` | when to show the hex about to slide in | `on_preview` |
| `effect_ms` | pause after each effect that hurts or destroys | 220 |
| `dev_paint` | dev panel: inspecting a hex paints this modifier | `off` |
| `drop_rate`, `xp_rate` | multiply every drop chance and all experience | 1, 1 |
| `rare_chance`, `rare_per_level`, `two_affix_chance` | how good a find is | 0.12, 0.02, 0.4 |
| `bag_size` | cells across and down | 4, 3 |
| `perk_flower`, `perk_path_lean` | flower size after each reroll; pull towards started paths | 7, 5, 3, 1; 2 |
| `elite_bonus` | extra share of every stat for elites | 0.5 |
| `loadout_slots`, `stash_size` | items to bring; items kept | 2, 20 |
| `threat_per_power`, `start_threat_max` | how far strong gear starts you | 0.5, 10 |
| `ancestral_returns` | ancestral gear can't be lost, and is never offered again | on |
| `reaper_items`, `reaper_gold` | items offered; percent of gold offered | 3; 25 to 50 |
| `long_press_ms` | how long to hold to inspect | 400 |
| `match_shape`, `match_min` | what counts as a match, and how many hexes it takes | `trio`, 3 |
| `match_scope` | `modifier`, or `terrain_too` | `modifier` |
| `match_leaves`, `match_refill` | what stays (`nothing`, `one`) and grows back (`none`, `regrow`) | `nothing`, `none` |
| `match_size_bonus`, `combo_step` | extra strength for each hex over the minimum, and for each combo step | 0.5, 0.5 |
| `combo_window` | turns a combo survives without a match (0: it ends with the turn) | 0 |
| `cascade_max` | most matches in one turn, and the highest combo | 8 |
| `modifier_rate` | multiplies `modifier_chance` | 1 |
| `match_ms` | pause on each match | 300 |
| `turn_budget_ms` | a longer turn is played faster to fit, down to 40% of its length | 900 |
| `anim_speed`, `tap_skips` | animation speed (0: none); whether a move or tap finishes the turn being shown | 1, on |
| `swipe_min_px` | swipe distance threshold | 24 |
| `input_sense` | `walk` (go towards the swipe) or `push` (hexes slide along the swipe) | `walk` |
| `recentre_every` | `line_shift`: bring the hero back to the middle every N moves (0 = never) | 0 |
| `camera_follow` | `line_shift`: how far the camera follows the hero (0 to 1) | 0 |
| `layout.*` | HUD zone sizes in CSS pixels | |

## 4. Screens

```mermaid
flowchart LR
  T[Title] --> L[Next run + stash] --> P[Run] --> D[Summary] --> R[Reaper] --> L
  T --> P
  P --> S[Menu: pause, sound, abandon]
  S --> D
```

- With an empty stash the title goes straight into a run. Abandoning a run skips the reaper.
- **Back** (Esc, the browser's or phone's back button): opens or closes the menu during a run, goes one screen back elsewhere, and leaves the page only from the title.
- The HTML **Quit** link shows on the title, and during a run on desktop-sized screens only; the menu has it too.

Portrait layout (390×844): top bar (HP, energy, threat, depth, menu) → board (about 420 px tall) → event strip (last log line, tap to expand) → action bar (skills, from the MVP) → bottom sheets (Inventory, Stash, Log). Desktop landscape: the same nodes re-anchored into left/right panels, as in the mockups.

### Input and inspecting

| Do this | Mouse | Touch |
|---|---|---|
| Move | click a hex, drag, arrow keys, QWEASD, pad | tap, swipe, pad |
| Inspect a hex, enemy or item | right-click | long press |
| Hovertext on an icon | hover or click | tap |
| Icon's full popup | right-click, double-click or long press | long press or double tap |

- **Info panel:** docked under the board on wide screens and starts on the hero; over the bottom of the board on phones. `i` opens every number explained, `X` closes it.
- **Playback:** `Sequencer` splits a turn into beats and speeds up crowded ones. The next move, or a tap on the hero, finishes the turn being shown at once.
- **Long press** always shows `HoldRing`: an open ring, smaller than its target, that brightens as it fills. Released early, it drains twice as fast; once full, it is gone at once.
- **Hovertext** is for display elements only (`Tips.put`); buttons keep their own press.

## 5. MVP (first build)

See the milestones in the Epic. MVP = Stage 0–5 prototype loop + title/tutorial + 1 hero + 6 enemies + 6–8 modifiers + ~30 items + 1 boss + save + hub `live` 1.0.

## 6. Roadmap

Milestones: `F · Foundation` → `S0 Movement` → `S1 Collision` → `S2 Modifiers` → `S3 Combos` → `S4 Loot` → `S5 Death & Stash` → `MVP` → `Release`. One issue = one thing; see the Epic for the ordered list.

### Classes, skills and energy
- Each class starts with its own skills. Perks change them, improve them or unlock more.
- Energy pays for skills. **Each class earns it differently:** when hurt, by bumping, as turns or rounds pass.

### Perks (on level up)
- A neon-fantasy **hexflower** of short perk paths, each leading to a specific build.
- **Reroll:** the hexes crumble and new ones spiral out anticlockwise from the centre. Each reroll shrinks the flower: 7, 5, 3, then 1, which you must take.

### Equipment and death
- Found items are magic (blue, up to 1 prefix and 1 suffix) or rare (yellow, more; at most 2 of each). Shrines and travelling enchanters add enchantments. A very small grid stash during a run.
- **The reaper:** on death, a grim reaper stands over the body in drifting smoke, silent, its hood empty, its cloak stirring, and unfurls a purple blanket with blinking eyes and smouldering edges. It holds 3 random worn items that aren't ancestral yet. **If you wore anything bought at the smith, at least one bought item is among them** (items marked `bought`). Take **one item** (it becomes *ancestral*), or **25 to 50% of your gold**, or **nothing**.
  - No gear or no gold: that choice isn't offered. A button with the count opens a grid of the ancestral items retained; tap one for its card. It is hidden while there are none.
  - Every choice needs confirming; taking nothing needs it twice. With an empty blanket the button is lit by a trailing gold spark and needs no confirming.

### Town and lineage ("Rogue Legacy meets Darkest Dungeon meets Halls of Torment")
- **Between runs:** a large, upgradeable stash with tabs; sell gear; a **smith** sells cheap plain gear that only becomes ancestral if chosen after a run; an **enchanter's lab** disenchants gear to learn its enchantment and gain **ether**, then enchants ancestral items with free slots for gold and ether.
- **Heirs:** each character descends from the last, picked on returning to town. The first two are the tutorial: a set warrior, then a choice of ranger or mage. After that: random names, looks from genetics with rare mutations, a class from the unlocked pool, 0 to 2 drawbacks and 0 or 1 benefit. Drawbacks and traits change play in strange, dramatic ways.
- **Gold upgrades:** passive gold, fewer or milder drawbacks (or switch some off), more and better benefits, new classes, a perk pick at the start, faster experience, a higher starting threat for power (a devil's deal), random perks on heirs, more heirs to pick from, more kept on death.
- **Library:** tabs of everything met so far: enemies, items, enchantments, genealogy.

### Story: the wyrd
An endless, emergent dreamscape that looks like many forgotten lands and kingdoms at once. People keep to safehavens, where nothing changes within tight bounds; outside, the world shifts as if alive and horrors haunt the night. Each generation sends a new hero, the descendant of the last.

## 7. Inspiration

- **Source notes:** `Cairnhex-original/.dev/*.zip` (devprompts, devquestions, stage mockups). Read as reference, **not spec**.
- **Relics of the Fallen:** the turn is a small board puzzle; movement is the main verb. Take the feel; don't copy names, art or layouts.
- **Halls of Torment:** shared stash; loot matters across runs. Take: keep-one-item, stash, optional timed mode (Release).
- **Diablo 2:** prefix/suffix affixes, rarity colours.

## 8. Open questions

Tracked as `decision` issues so they show up in one filter. Don't answer them in code.
