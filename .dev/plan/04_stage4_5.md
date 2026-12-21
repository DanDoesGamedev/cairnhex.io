=== S4-1 | S4 Loot: item + affix data schema and starter rows | content,P0 | S4 · Loot & gear
**Priority:** P0 · **Size:** M · **Depends on:** #{{F7}} (row 2: rarity)

## Goal
Items and affixes are data rows: 5 slots, 5 rarity tiers, prefix/suffix affixes, and **rule-changing hooks** as well as stat bonuses.

## Why
devprompt 2: *"Gear should alter systems, not just numbers."* The schema must allow `poison matches heal you` on day one, or gear will be dull +stat sticks.

## Do
- `data/items.json` (bases): `id, name, slot (weapon|helm|boots|ring|amulet), base{atk|armor|hp}, ilvl_min, art`. Start with 2 bases per slot (10).
- `data/affixes.json`: `id, kind (prefix|suffix), slots[], tier, weight, roll{min,max}`, and **either** `stat` **or** `hook`:
  - stat examples: `+atk`, `+armor`, `+max_hp`, `+energy`, `%poison_dmg`.
  - hook examples (devprompt 2 list): `on_match:poison → heal 3`, `on_blocked → thorns 6`, `on_spawn:treasure_weight +50%`, `lightning counts as wildcard in matches`, `enemies spawn with 1 poison`, `fire triggers twice`.
- `data/rarity.json`: `common, uncommon, rare, epic, legendary` → `affix_count`, `colour`, `weight`, `hook_chance` (rarer = more likely to carry a hook).
- Starter: 15 affixes (10 stat, 5 hook).

## Done when
- [ ] The data test checks every affix `slots[]` refers to real slots and every hook refers to a known hook point.
- [ ] The Viper Loop from the mockup can be expressed as data (paste the JSON here).

## Data or code?
- [x] Data only (the schema doc goes in `specs/design.md` §3)

## Example
```json
{ "id": "viper_loop_demo", "base": "ring_band", "rarity": "rare",
  "affixes": [
    { "id": "of_venom", "kind": "suffix", "stat": "%poison_dmg", "value": 15 },
    { "id": "serpents", "kind": "prefix", "hook": { "on": "match", "mod": "poison", "op": "heal", "amount": 3 } },
    { "id": "thorned",  "kind": "prefix", "hook": { "on": "blocked", "op": "damage", "target": "blocker", "amount": 6 } }
  ] }
```

## Reference
![rarity tiers]({{IMG}}ui/s4_rarity_tiers.jpg)

=== S4-2 | S4 Loot: seeded item generator (rarity, affix roll, item level from threat) | sim,P0 | S4 · Loot & gear
**Priority:** P0 · **Size:** M · **Depends on:** #{{S4-1}}

## Goal
`ItemGen.roll(source, threat, ctx) -> Dictionary` makes a random item: base → rarity → affixes (no duplicate affix, prefix/suffix limits) → rolled values, all from the `loot` RNG stream.

## Do
- Item level = `threat / 10` (tunable); bases and affixes filter by `ilvl_min`.
- Rarity weights shift with threat (`rarity.json` → `weight_per_threat`).
- Max 2 prefixes + 2 suffixes (as in Diablo 2); `affix_count` from rarity.
- A name from parts: `[prefix name] Base [suffix name]`; legendaries can have fixed names later.
- Tests: 10k rolls give a rarity distribution within ±2% of the weights; never a duplicate affix; same seed → same item.

## Done when
- [ ] Tests pass.
- [ ] Dev panel: "give random item of rarity X" (#{{F6}}).

## Data or code?
- [x] Needs code

=== S4-3 | S4 Loot: gear hooks engine (affixes listen to sim events) | sim,P0 | S4 · Loot & gear
**Priority:** P0 · **Size:** M · **Depends on:** #{{S4-2}}, #{{S2-2}}, #{{S3-3}}

## Goal
Equipped items' stat affixes change the hero's numbers; hook affixes run effects when a matching sim event happens, through the same effect engine as modifiers.

## Why
One engine for tiles and gear means *"gear changes how the board works"* needs no new code per item.

## Do
- `src/sim/gear.gd`:
  - `stats(hero, equipped) -> Dictionary` (sums stat affixes; the result is cached until equipment changes).
  - `hooks(equipped) -> Dictionary[event_type -> Array[hook]]`, rebuilt on equip.
- After the sim emits an event, run the hooks registered for that event type; hook effects emit their own events tagged `source:"gear", item_id`.
- **Loop guard:** a hook can't trigger hooks from its own events in the same beat (stops infinite heal ↔ damage loops).
- The log shows a gear source: "Viper Loop heals you for 3".

## Done when
- [ ] Tests: each of the 5 starter hooks fires on a scripted board; the loop guard holds.

## Data or code?
- [x] Needs code once; then items are data

## Reference
![gear modifies rules]({{IMG}}stages/stage4_loot.jpg)

=== S4-4 | S4 Loot: drop sources (kills, treasure tiles, chests) | sim,content,P1 | S4 · Loot & gear
**Priority:** P1 · **Size:** S · **Depends on:** #{{S4-2}}

## Goal
Loot comes from enemy kills (chance), treasure matches and treasure hexes (guaranteed), and chests (a new occupant that bursts on bump).

## Do
- `data/drops.json`: `source → {chance, rarity_bonus}` for `kill:walker`, `kill:brute`, `kill:elite`, `treasure_enter`, `treasure_match`, `chest`.
- Chest = an occupant with `hp 1` that drops loot instead of attacking; spawn weight in `spawn.json`.
- Drop → `{type:"loot", item}` event → the loot popup (#{{S4-6}}).
- **Not now:** the chest "gamba" reroll screen (original GDD); it's tracked as a #{{F7}} row 5 follow-up.

## Done when
- [ ] Tests: drop rates within ±3% over 5k seeded kills.

## Data or code?
- [x] Data mostly (one chest occupant rule)

## Reference
![drop sources]({{IMG}}ui/s4_drop_sources.jpg)

=== S4-5 | S4 UI: equipment slots + in-run inventory (bottom sheet) | ui,P0 | S4 · Loot & gear
**Priority:** P0 · **Size:** L · **Depends on:** #{{S4-3}}, #{{S0-10}}

## Goal
The player can see equipped gear (5 slots), carry up to 8 items, and equip, swap or discard them, with one thumb on a phone.

## Do
- Model: `run.equipped: Dictionary[slot -> item]`, `run.bag: Array` (cap `bag_size = 8`).
- Portrait: a "bag" button in the action bar → a bottom sheet (70% of the height): 5 equipment slots on top, an 8-cell grid below; tap an item → a detail card (affix list, hook text highlighted gold) + `Equip` / `Discard`.
- Landscape: the right panel = an always-visible stacked item cards list, as in the mockups.
- Equipping is free (no turn cost) but **not allowed during playback**.
- Item card = icon (#{{S4-7}}) + name in rarity colour + slot/rarity line + affix lines.

## Done when
- [ ] Every action reachable with one thumb at 390×844; no text under 12 px.
- [ ] Equip changes the hero's numbers immediately in the HUD.
- [ ] Checked on desktop.

## Data or code?
- [x] Needs code

## Reference
![equipment strip]({{IMG}}ui/s4_equipment_strip.jpg)
![item card]({{IMG}}ui/inventory_item_card.jpg)

=== S4-6 | S4 UI: loot popup (Take / Compare / Leave) | ui,P0 | S4 · Loot & gear
**Priority:** P0 · **Size:** M · **Depends on:** #{{S4-5}}

## Goal
When loot drops, a card pops up after the turn finishes with **Take**, **Compare** (vs. the equipped item in that slot) and **Leave**.

## Why
"Gear excitement" is the Diablo half of the pitch; the reveal moment needs a beat of its own, but must stay quick (one tap).

## Do
- Queue drops; show them **after** the turn's playback finishes, one at a time.
- Card: rarity frame + glow (#{{S4-7}}), name, affixes, flavour line (optional `flavour` in data).
- Compare: side-by-side (portrait: stacked) equipped vs new, with green/red deltas for stats and hooks listed as "+ gains / − loses".
- Take → into the bag (or prompt a swap if the bag is full); Leave → gone.
- Legendary: a 400 ms gold flare before the card (skippable).

## Done when
- [ ] Two taps max from drop to equipped.
- [ ] Checked at 390×844 and on desktop.

## Data or code?
- [x] Needs code

## Reference
![loot popup]({{IMG}}ui/s4_loot_popup.jpg)
![compare]({{IMG}}ui/s4_compare.jpg)

=== S4-7 | S4 Art: code-art item icons + rarity frames | art,P1 | S4 · Loot & gear
**Priority:** P1 · **Size:** M · **Depends on:** #{{S2-6}}

## Goal
Each item slot has a code-drawn icon (sword, helm, boots, ring, amulet) and each rarity a frame colour and glow, matching the mockups' item tiles.

## Do
- `icon_painter.gd` gains: **sword** (blade polygon + crossguard + grip), **helm** (dome arc + face slit + cheek guards), **boots** (L-shape polygon + sole line), **ring** (thick circle outline + gem polygon), **amulet** (chain arc + pendant teardrop + gem).
- Variant tint per base from data, so 2 swords don't look identical (blade colour, gem colour).
- Rarity frame: a rounded square, 2 px border in the rarity colour (common #9aa0a8, uncommon #4caf50, rare #4a8cff, epic #a85cff, legendary #e8a33a) + an inner gradient + glow for epic and legendary.
- One `ItemIcon` control is reused in the bag, the popup, the stash and the summary.

## Done when
- [ ] All 5 icons recognisable at 40 px (screenshot here).
- [ ] Rarity is distinguishable in greyscale too (legendary adds a corner star; epic a double border).

## Data or code?
- [x] Needs code (painters); colours are data

=== S5-1 | S5 Threat: breakpoints every 50 threat (data-driven) | sim,content,P0 | S5 · Death, stash & threat
**Priority:** P0 · **Size:** M · **Depends on:** #{{S0-3}}, #{{S1-1}}

## Goal
Threat (+1 per new hex) crosses breakpoints every `threat_step` (50), and each breakpoint applies rows from `data/threat.json`.

## Why
devprompt 2: *"Difficulty only changes at breakpoints… readable and controllable."* The player sees it coming on the threat bar.

## Do
- `data/threat.json`:
  - 50: enemies +20% HP and ATK
  - 100: elites appear (an `elite` flag on spawn: +50% stats, a gold ring, better drops)
  - 150: more hazards (modifier weight +30%, enemy weight +20%)
  - 200: boss/event hexes (the boss row arrives in #{{M-2}})
- Each row: `at, label, effects[{op: enemy_mult|spawn_weight|elite_chance|unlock, ...}]`.
- Effects apply to **newly spawned** content only (existing enemies keep their stats: more readable).
- Event `{type:"threat_breakpoint", at, label}` → a HUD flash + a log line + a short banner.
- HUD: the threat panel shows `Threat 127`, the next breakpoint, and the text "+1 per new hex · breakpoint every 50" (mockup).

## Done when
- [ ] Tests: crossing 50 applies the multiplier to new spawns only.
- [ ] Breakpoints visible and explained at 390×844.

## Data or code?
- [x] Data mostly (a small op set)

## Reference
![threat scaling]({{IMG}}ui/s5_threat_scaling.jpg)

=== S5-2 | S5 Death: death flow + run summary | ui,sim,P0 | S5 · Death, stash & threat
**Priority:** P0 · **Size:** M · **Depends on:** #{{S1-5}}, #{{S5-1}}

## Goal
On death the board fades, "Run finished, defeated at Threat N" appears, then a run summary with the headline numbers and stats.

## Do
- `run_stats` collected from events (no extra tracking code): threat reached, turns, time, enemies defeated, damage dealt and taken, hexes matched, best combo, items found.
- Screen: headline (threat · time · turns) + a stats list + "Items found this run" row → continues to Keep One (#{{S5-3}}).
- Portrait: one scroll column; landscape: as in the mockup.

## Done when
- [ ] All stats are correct against a scripted run (test on `run_stats` only).
- [ ] Checked at 390×844 and on desktop.

## Data or code?
- [x] Needs code

## Reference
![run summary]({{IMG}}ui/s5_run_summary.jpg)
![run finished]({{IMG}}ui/s5_run_finished.jpg)

=== S5-3 | S5 Death: keep one item | ui,sim,P0 | S5 · Death, stash & threat
**Priority:** P0 · **Size:** S · **Depends on:** #{{S5-2}}

## Goal
After the summary, choose **exactly one** item from everything you had (equipped + bag) to send to the shared stash. Everything else is lost.

## Why
The Halls of Torment hook: the end-of-run choice gives loot weight beyond the current run.

## Do
- A grid of candidate items (equipped first); tap → select (gold frame) → `Confirm`.
- If the stash is full: pick an item from the stash to replace, or skip.
- Zero items found → skip straight to the loadout.
- Writes to the save through #{{S5-4}}.

## Done when
- [ ] Can't continue without choosing or explicitly skipping.
- [ ] One-thumb usable at 390×844.

## Data or code?
- [x] Needs code

## Reference
![keep one]({{IMG}}ui/s5_keep_one.jpg)

=== S5-4 | S5 Stash: save file (versioned JSON in user://, IndexedDB on web) | sim,infra,P0 | S5 · Death, stash & threat
**Priority:** P0 · **Size:** M · **Depends on:** #{{S4-2}}

## Goal
The stash, settings and meta stats survive reloads on web and desktop, with a versioned schema so updates never wipe saves.

## Do
- `src/core/save.gd` (autoload `Save`): `user://save.json` = `{version, stash:[...], settings:{...}, meta:{best_threat, runs, ...}}`.
- Godot web maps `user://` to IndexedDB automatically (no `JavaScriptBridge` needed); write on every change. **Test on iOS Safari** (it evicts storage after 7 days without a visit; note it in `specs/decisions.md`).
- Migration: `migrations[version] = func(d) -> d` run in order on load.
- Items are saved as `{base, rarity, affixes:[{id, value}]}`, never as resolved stats, so a data rebalance applies to old items.
- Export/import a save as text (dev panel) as a backup.

## Done when
- [ ] Reload keeps the stash on desktop Chrome, Android Chrome and iOS Safari.
- [ ] Test: a v1 save loads under a v2 schema through a migration.

## Data or code?
- [x] Needs code

=== S5-5 | S5 Stash: shared stash screen | ui,P0 | S5 · Death, stash & threat
**Priority:** P0 · **Size:** M · **Depends on:** #{{S5-4}}, #{{S4-7}}

## Goal
A grid of stored items (capacity `stash_size`, 20 to start) with a filter by slot, sort, and an item detail card.

## Do
- Portrait: a full screen with a 5-column grid; a tap opens the detail card (reuses #{{S4-5}}).
- Filters: All / Weapon / Helm / Boots / Ring / Amulet (icon tabs).
- Sort: recent / rarity / slot.
- Capacity counter `18 / 20`; a `discard` (with confirm) to free space.

## Done when
- [ ] 40 items scroll smoothly on a phone.
- [ ] Checked at 390×844 and on desktop.

## Data or code?
- [x] Needs code

## Reference
![shared stash]({{IMG}}ui/s5_shared_stash.jpg)

=== S5-6 | S5 Stash: pre-run loadout (stash gear raises starting threat) | sim,ui,P0 | S5 · Death, stash & threat
**Priority:** P0 · **Size:** M · **Depends on:** #{{S5-5}}, #{{S5-1}}

## Goal
Before a run, equip up to `loadout_slots` items from the stash; the run starts at a higher threat based on their power, so strong gear gets you to meaningful depth faster instead of trivialising the early game.

## Why
devprompt: *"Starting gear should increase initial threat… Stronger starts = deeper runs."* This keeps every run challenging and fixes slow restarts.

## Do
- `item_power(item)` = rarity weight + affix tiers (formula in `tunables.item_power`).
- `start_threat = floor(sum(power) × threat_per_power)`, capped at `start_threat_max`; shown live while you equip ("Starting threat: 60 · enemies tier 2").
- `loadout_slots` starts at 2 (tunable). Unlocking more slots through meta progress is an open question for after the #{{S5-8}} playtest.
- Items taken into a run are **removed** from the stash (you risk them: they come back only if you keep them again). Decision check: confirm with Dan in #{{F7}} row 3.

## Done when
- [ ] The starting threat preview equals the actual starting threat (test).
- [ ] Checked at 390×844 and on desktop.

## Data or code?
- [x] Needs code; the formula numbers are tunables

## Reference
![next run]({{IMG}}ui/s5_next_run.jpg)

=== S5-7 | S5 Flow: screen flow shell (title → loadout → run → death → loadout) | ui,P0 | S5 · Death, stash & threat
**Priority:** P0 · **Size:** M · **Depends on:** #{{S5-3}}, #{{S5-6}}

## Goal
The full loop is playable with no reloads: Title → Loadout/Stash → Run → Summary → Keep One → Loadout…, plus a pause menu (resume, settings stub, abandon run).

## Do
- `src/ui/flow.gd` (autoload `Flow`): `goto(screen, params)`, a fade transition of 200 ms, and the **Android back button / browser back** handled (back = pause in a run, back = previous screen elsewhere).
- Abandon run = a death with no keep (confirm dialog).
- Title: a code-drawn "CAIRNHEX" wordmark (header font + gold gradient) + Play + Stash. Final title art comes at Release.
- The Quit link (HTML, #{{F3}}) stays visible on the title and pause only (hide it during a run on mobile so it isn't mis-tapped: toggle it via `JavaScriptBridge`).

## Done when
- [ ] 3 full loops in a row on a phone without a reload or error.
- [ ] Back gestures never close the tab mid-run.

## Data or code?
- [x] Needs code

=== S5-8 | PLAYTEST gate: full prototype loop → MVP go/no-go | decision,playtest,P0 | S5 · Death, stash & threat
**Priority:** P0 (**gate**) · **Size:** S dev / about 2 h of Dan's time · **Depends on:** #{{S5-7}}

## Goal
Decide, with numbers, whether the prototype is fun enough to move to MVP, and what to cut or change first.

## Do
Play 5 full runs on a phone, then answer the project_review success metrics (from Cairnhex-original):

| Question | Target | Result |
|---|---|---|
| Can a run complete in about 10 minutes? | 6–12 min | |
| Do I want to replay immediately? | yes in 4/5 | |
| Do movement, combat, loot and stash feel like one game? | yes | |
| Is difficulty readable and fair (I know why I died)? | 5/5 deaths explained | |
| Did a loot choice ever create a real trade-off? | ≥ 2 times | |
| Are matches set up on purpose, or accidental? | some on purpose | |

Also note the top 3 frustrations, which become the first MVP issues.

## Done when
- [ ] Table filled in a comment; go/no-go recorded in `specs/decisions.md`.
- [ ] MVP issues re-ordered or edited based on the results.

## Data or code?
- [x] Decision (Dan)

## Reference
![overview]({{IMG}}stages/overview_all_stages.jpg)
