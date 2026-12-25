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
| 2026-12-23 | Movement (#20): `line_shift`, 6 directions, pointy hexes; flat, 4 directions and `slide_all` stay as dev options | Dan's playtest picks; Dan told Claude to add the `approved` label | 2026-12-21 prototype-both row |
| 2026-12-23 | Moving onto an empty hex slides nothing. Killing an enemy or taking a pickup slides the line; bumping an enemy is an attack | Dan's rule. It answers #8 row 7 too: occupants ride their hex, so `enemies_ride_board` in #21 isn't needed | #22's "the board doesn't shift on a kill" |
| 2026-12-23 | Threat rises by 1 per hex that slides in. Hexes added by board growth don't count | Dan's rule; counting an 18-hex ring would set off the next growth at once | |
| 2026-12-23 | The board starts at radius 2 and grows at threat 12, 30 and 60, up to radius 5. At 390 px wide, radius 4 and 5 hexes are 41 and 33 px, under the 48 px touch target; swipes still work | Dan's "start 2, max 5"; the marks are first guesses | `board_radius` 3 |
| 2026-12-23 | Mountains take two bumps to break into boulders; each bump uses a turn | Dan's choice: the hero could be boxed in | |
| 2026-12-23 | When under 20% of hexes hold something, one enemy or pickup arrives at the rim each turn | Only kills and pickups bring new hexes in, so the board could otherwise empty and end the run with nothing to do | |
| 2026-12-23 | Two pickups ship in Stage 1 (healing herbs, whetstone) as rows in `data/pickups.json` | Dan's rule needs something to pick up before loot arrives in Stage 4 | |
| 2026-12-23 | Combat numbers stay as #21 lists them. Simulated runs (80 per bot) have a median end around threat 25 to 30 after about 200 turns | Measured, not yet played by people | |
| 2026-12-23 | Only `hero_first` bumps are built (no `bump_order`), and the dev panel drops walk/push | Simplest rule first; walk/push does nothing in `line_shift` | #22, #20 options |
| 2026-12-23 | Stage 1 is one stacked PR | Same as Stage 0, at Dan's request then | One issue per PR, for this stage |
| 2026-12-23 | No waiting: Hold / Attack is removed. The hero attacks only by bumping | Dan, after seeing Stage 1 | Hold in #23, `hold_mult`, the Hold button |
| 2026-12-23 | Enemies act only when the board slides; empty steps and bumps that don't kill leave them still. A bumped survivor still hits back. `enemies_act_on` can switch to every move | Claude's reading of Dan's "the board is paused" and "only activate on board update"; to confirm in play | Enemies attacking every turn |
| 2026-12-23 | Nothing appears on the board unless it slides in. If the board holds nothing, stepping onto empty ground slides the line | Dan's rule; the empty-board slide is how the player fills it again | `min_filled` rim arrivals |
| 2026-12-23 | Shooters face a fixed random direction and fire along it on every slide, hitting the first hero, enemy, item or mountain. First one: Spitter | Dan's rule: a dumb shot that flies until it hits something | |
| 2026-12-23 | Items have HP and shatter, with shards and a generated sound. Monsters never target them on purpose. Anything that harms the board goes through `Turn.damage_occupant` | Dan's rule; explosions and events can use the same path later | |
| 2026-12-23 | Enemy chance = threat row × terrain × difficulty × crowd (enemies wanted for the board size ÷ enemies present). Difficulty has data and a dev toggle, no player menu yet | Dan's rule: an emptier board spawns faster | `occupants` weights in `data/spawn.json` |
| 2026-12-23 | Growth zooms out, then the new ring flips in hex by hex around the edge, from see-through to solid | Dan's request | New ring sliding in at once |
| 2026-12-23 | A tap anywhere, on or off the board, moves towards it: six 60° wedges around the hero | Hexes are 33 px at radius 5 on a phone; the whole screen is the touch target instead | Tap reliability note on radius 5 |
| 2026-12-23 | With the new rules, simulated runs (60 per bot) have a median end around threat 25 after 80 to 100 turns | Measured, not yet played by people | 2026-12-23 run length row |
| 2026-12-23 | The page drops "Version/4.0" from the browser name in Android in-app browsers | The engine loader takes it for Safari 4 and never starts; found on Dan's phone | |
| 2026-12-23 | A turn is one hex move; a round is 10 turns; threat starts at 1 and rises by 1 each round | Dan's rule. Growth marks become threat 2, 4 and 7, and the boss threat 20 | Threat per hex; growth at 12, 30, 60; boss at 200 |
| 2026-12-23 | Every move onto a hex slides the line, empty or not. Enemies act every turn | Dan's rule. When destroyed hexes exist, a line will fill the gap instead | Empty hexes not sliding; `slide_on`, `enemies_act_on`; the empty-board slide |
| 2026-12-23 | Hero and enemies share one stat block, traits and conditions, as data rows | Dan's stat design. Perception and Arcana show on everyone, greyed out until there is a ranged weapon or a spell | `hp`, `atk`, `armor` fields |
| 2026-12-23 | Speed decides who acts before the hero's move; at least double Speed attacks twice. An enemy that has attacked this turn does not also hit back | Dan's rule; the "once per turn" limit is Claude's, so a fast enemy isn't counted twice | `hero_first`-only bumps |
| 2026-12-23 | A preview assumes every possible hit lands and shows the chance beside it | Showing the real roll would let players dodge bad luck by looking first |  |
| 2026-12-23 | Enemies gain a level every 4 threat: +1 HP (the Vitality formula), and +1 Strength and Perception | Claude's addition: with fixed enemies, runs that survived the start stopped getting harder |  |
| 2026-12-23 | Added: glowgrub (pacifist), bone archer (aggressive and ranged), armour scrap; Webbed (-25% accuracy) and Mending (heals 4 over a round) | So every trait, Armour, Accuracy and Regen can be met in play |  |
| 2026-12-23 | With a mouse, a click inspects and a double-click moves. On touch, a tap or swipe moves and a long press inspects. Icons: hover or tap for a tip, double-click or long press for the popup | Dan's convention, also added to the game template | Click to move |
| 2026-12-23 | Info panel: docked under the board on wide screens, over the bottom of the board on phones. On a phone held sideways it covers about the lower half of the board until closed | No spare room at that height |  |
| 2026-12-23 | Hub status is `wip`, version 0.2 | Dan's call: in development, reachable from its hub card, not in the carousel | `live` 1.0 |
| 2026-12-23 | Simulated careless runs (30) end around threat 10 after about 100 turns (median). Careful bots often stall instead of fighting: walking away from enemies is safe until the boss exists | Measured, not yet played by people | Run length rows above |
| 2026-12-23 | Every class has its own skills, changed or extended by perks, and its own way of earning energy | Dan's answer; settles #8 row 9 |  |
| 2026-12-23 | On death keep one worn item (it becomes ancestral), or 25 to 50% of the gold, or nothing | Dan's design; settles #8 row 3 |  |
| 2026-12-23 | Rarity by affix count: up to 1 prefix and 1 suffix is magic (blue); more is rare (yellow); at most 2 of each | Dan's design; settles #8 row 2 |  |
| 2026-12-23 | Gold pays for town upgrades, the smith and enchanting; heirs come from an unlockable class pool, after a tutorial with a set warrior then ranger or mage | Dan's design; settles #8 rows 4 and 8 |  |
| 2026-12-24 | Enemies and items ahead of the hero keep their place while the ground slides under them; behind, they ride their hex. Nothing leaves the board | Dan's rule, picked from two options. It also makes hexes a weapon: slide fire, poison or cracked stone under someone | Occupants always riding their hex |
| 2026-12-24 | Enemies can't hit the hero on the turn they come within reach, however fast (`arrival_grace`, with a dev toggle) | Dan's rule; Dan isn't sure of the balance yet |  |
| 2026-12-24 | Threat rises every 3 rounds (30 turns) | Dan: too fast. Boss threat 20 is now 570 turns away, so #57 will want a lower number | Threat +1 each round |
| 2026-12-24 | With a mouse, a click moves and a right click inspects. Shooters reach 2 (Spitter) and 3 (Bone archer), and selecting one outlines its reach | Dan's playtest | Double-click to move, click to inspect; Spitter range 4 |
| 2026-12-24 | Strength is optional. Glowgrub, Spitter, Bone archer and Emberling have none, so they never hit back | Dan's rule |  |
| 2026-12-24 | Health is lower: hero 18 (was 20), Skeleton 7 (10), Brute 11 (18), the rest 2 to 5 | Dan: a bit high. Tests pin their own numbers, so balance can change freely |  |
| 2026-12-24 | Modifier rows are `rules: [{on, effects}]` instead of `triggers` plus one `effect` | Fire does two different things at two moments, and Stage 3 only has to add `match` | Schema in #29 |
| 2026-12-24 | Poison applies 2, not 3; Burning deals 1, not 2; fire deals 1, not 2 | Claude's numbers, scaled to the lower health. Poison 3 would be 6 of the hero's 18 | Numbers in #29 and #31 |
| 2026-12-24 | Lightning seeks the nearest enemy within 2, never hurts the hero and works once. Cracked stone caves in when bumped or slid under someone | Claude's reading: two hexes help and two hurt, and stone gives holes (#81) a source | Lightning and stone rows in #29 |
| 2026-12-24 | A hole is a terrain row. The slide stops at the first hole ahead and fills it | Same rule whether the hole is next to the hero or further on |  |
| 2026-12-24 | Gold drops as a pile on the enemy's hex; whoever falls into a hole takes it along | Dan asked for gold now, ahead of #44 |  |
| 2026-12-24 | Rotling (poison where it dies) and Emberling (explodes 2 turns after you come close), as rows in `data/abilities.json` | Dan asked for enemy abilities now; hero skills (#56) can reuse the same ops |  |
| 2026-12-24 | The incoming hex is shown small on the rim, not as a full hex outside it | A full extra ring would shrink every hex on a phone | Ghost row in #32 |
| 2026-12-24 | Simulated careless runs (40) end around threat 6 after about 155 turns (median) | Measured, not yet played by people | Run length rows above |
| 2026-12-24 | Stage 2 and this feedback pass are one PR, with #81 and parts of #82 and #84 | Dan asked for them together | One issue per PR, for this stage |
| 2026-12-24 | A match is a **trio** (3 or more touching) by default; triangle, line, flower and "line or flower" are a tap away in the dev panel, as are size, terrain, what a match leaves, refill, combo length and how many modifiers appear | Dan: make it tunable; trio, but line or flower if that is too common. Settles #35 |  |
| 2026-12-24 | The `approved` label on #35 and #8 was added by Claude, on Dan's explicit instruction in chat | Dan was asked to add it and answered "You add". One time, for these two issues | Only Dan adds `approved`, for these two issues |
| 2026-12-24 | #8 rows 5, 6, 10, 11 and 12 take their suggested answers: chest rerolls yes (P2), match combos before the MVP yes, relics that last one run yes (P2), stronger gear raises the starting threat (tunable), daily seed deferred | Approved with the label on #8 |  |
| 2026-12-24 | Modifiers appear 2 to 2.25 times as often (`modifier_chance` 0.36 to 0.54) | Measured: at the old rate a bot hunting for trios got 0.2 matches per 10 turns. Now it gets 0.6 (0.4 with `either`), and random moves get 0.06, so matches come from planning | `modifier_chance` 0.16 to 0.28 |
| 2026-12-24 | Combo counts every match in a turn, two unrelated ones too, not only cascades | Simpler, and easier to read | Combo = cascade waves, in #38 |
| 2026-12-24 | `match_refill` rolls new modifiers in place; hexes don't slide in from the edge | A second slide would move the hero's surroundings after the preview | `from_incoming` in #38 |
| 2026-12-24 | Same-turn combos are very rare (about 1 match in 100). `combo_window` (dev panel, off) keeps a combo alive for some turns; at 10, 4 matches in 10 are part of one | Measured; Dan to choose after playing |  |
| 2026-12-24 | A treasure match gives gold only | Loot rolls need Stage 4 | Loot roll in #37 |
| 2026-12-24 | A new move or a tap on the hero finishes the turn being shown | #39; `tap_skips` turns it off | One queued move waited for the animation |
| 2026-12-24 | Stage 3 (#35 to #40) is one PR | Dan asked to carry on through the stage | One issue per PR, for this stage |
| 2026-12-24 | Stages 4 and 5 and levels and perks (#87 to #89) are one PR | Dan: "keep building, I want lots to test at once" | One issue per PR, for this batch |
| 2026-12-24 | Stop before #55. Skills (#56), bosses (#57) and the rest of the MVP wait for its `approved` label. #87 to #89 don't name #55, so they went ahead | Decision gate |  |
| 2026-12-24 | Breakpoints at threat 3, 6, 9, 12, then every 3, and they carry all enemy levels | Threat rises every 30 turns, so every 5 threat would be 150 turns apart | Every 5 threat in #48; `enemy_level_every` |
| 2026-12-24 | Gear and perks share one engine: a row is a `stat`, a `rule` or a `hook` | New items and perks stay data only | Separate perk effects in #88 |
| 2026-12-24 | Affix values grow with item level instead of coming in tiers | One row for each affix instead of three or four | `tier` in #41 |
| 2026-12-24 | Bonus health from gear and perks is flat; enemies gain levels faster than first planned | Measured: Vitality from gear, multiplied by level, made a bot unkillable |  |
| 2026-12-24 | Armour from gear comes back each round | Otherwise armour gear would be spent after one fight |  |
| 2026-12-24 | Percent poison damage became "your poison lasts longer"; Arcana, Perception, energy and hero ranged weapons have no items yet | They would do nothing until skills exist (#56) | Affix list in #41 |
| 2026-12-24 | A chest is an item you walk onto, not something to bump | Same rules as every other item | Burst on bump in #44 |
| 2026-12-24 | Finds open by themselves after the turn, with what they would change already shown | One tap to wear; no separate Compare step | Take, Compare, Leave in #46 |
| 2026-12-24 | Ancestral gear always returns to the stash (`ancestral_returns`) | #50 never offers ancestral items again and #53 removes them on use: together, every brought item would be lost for good. Dan to confirm; the dev panel switches it | Removal in #53 |
| 2026-12-24 | An empty stash goes from the title straight into a run | Nothing to choose yet | Title, then loadout, in #54 |
| 2026-12-24 | Affixes met are not recorded for the library yet | The library screen doesn't exist | Last bullet of #42 |
| 2026-12-24 | iOS Safari deletes a site's storage after 7 days without a visit; the dev panel can copy and paste a save | Browser rule, from #51 |  |
| 2026-12-24 | Simulated runs: about 370 turns to threat 13 for a careless bot, 410 to threat 14 for a careful one, with about 20 finds (median; 10 and 8 runs). Without gear or levels: 170 turns, threat 6 | Measured, not yet played by people | Run length rows above |
| 2026-12-24 | Ancestral gear brought on a run comes back only if it is chosen at the reaper | Dan's answer. It can now be offered again, which #50 ruled out; otherwise it could never come back | "Ancestral gear always returns", above |
| 2026-12-24 | Closing or reloading the page during a run loses the gear that was brought | Follows from the row above: it leaves the stash at the start, and runs aren't saved | |
| 2026-12-24 | No tagline on the title | Dan | |
| 2026-12-24 | Ancestral gear is never lost: what is brought is a copy, and the reaper adds to the stash | Dan: it is how gear builds up between runs | "comes back only if it is chosen at the reaper" and "loses the gear that was brought", above |
| 2026-12-24 | Bought gear isn't ancestral. If any is worn, the reaper offers at least one bought item | Dan. Read as a guaranteed place on the blanket, not an extra item kept. The reaper's side is built; the smith (#91) must mark what it sells as `bought` and keep the mark in the save | |
| 2026-12-24 | The reaper is silent: an empty black hood, a stirring cloak, no lines of its own | Dan | "the reaper thinks you're an idiot" in #50 |
| 2026-12-24 | Items lie on the blanket as they are, slightly turned, without frames; rarity shows once one is picked | Dan | Item frames on the blanket |
| 2026-12-24 | Muted palette, and modifiers as ground motifs with slow movement instead of icons | Dan: Diablo 2 colours, dark supernatural horror. Each motif has its own shape, so colour is still not the only clue. Reduced motion stops the movement | Modifier icons and glowing rims |
| 2026-12-24 | The hero is drawn in what they wear; an empty slot shows a base outfit | Dan | |
| 2026-12-24 | v0.5 | Dan asked for all of it to be merged, after being asked about v0.5 | |
| 2026-12-24 | The UI is minimalist: a design principle, in `design.md`. Hidden information must be reachable by touch | Dan | |
| 2026-12-24 | The title has no how-to line before the first run. After it, the record (deepest threat, runs) still shows | Dan: remove the line about matching. The strip under the board still says how to step and inspect; the tutorial (MVP) will teach matching | "Swipe or tap to step. Match three hexes of a kind." |
| 2026-12-24 | The reaper stands in slow, muted smoke: a shader over one small noise texture. It thins behind the words, and reduced motion holds it still | Dan: foggy, smoky | The plain black background in #50 |
| 2026-12-24 | At the reaper, an "Ancestral items retained" button opens a grid of the stash, to look at only. No button while the stash is empty | Dan asked for the button and the grid. Newest first, like the stash screen | The small list of the last three |
| 2026-12-25 | Only the line behind the hero slides. Nothing ahead moves, ground included, so enemies and items can be walked up to. Hexes off to the sides never moved and still don't | Dan's rule | "Enemies and items ahead of the hero keep their place while the ground slides under them" (2026-12-24) |
| 2026-12-25 | The hex the hero leaves is used up and the one behind takes its place; the hex stepped onto stays under the hero. A step into a hole still brings the hero's own hex along to fill it, and a hole further on waits | Claude's reading: something has to make room for the new hex, and what is ahead can't | "The slide stops at the first hole ahead and fills it" (2026-12-24) |
| 2026-12-25 | Hexes can no longer be slid under enemies, so the `under` moment is gone from poison, fire, lightning and cracked stone. Bumping an enemy still sets off poison and lightning beneath it | Follows from Dan's rule: nothing ahead slides | "Cracked stone caves in when ... slid under someone" (2026-12-24) |
| 2026-12-25 | Simulated runs (60 each, two simple bots) before and after: length 30 to 29 and 70 to 72 turns, matches per 100 turns 0.4 to 0.9 and 0.4 to 0.7, hexes with a modifier 19% to 24% | Measured, not yet played by people. Modifiers ahead no longer drop off the far edge | |
| 2026-12-25 | With nothing behind the hero, the line along the edge slides in instead (`edge_slide`, with a dev toggle). Always the same line for the same step, never at random | Dan: in Relics of the Fallen the board sometimes slides from different directions. About a third of steps on the starting board had nothing behind. A fixed line keeps it plannable | "the one behind takes its place" at the edge, above |
| 2026-12-25 | Simulated runs (60 each, two simple bots) without and with `edge_slide`: length 29 to 25 and 72 to 63 turns, matches per 100 turns 0.9 to 1.4 and 0.7 to 1.4 | Measured, not yet played by people. New hexes enter further from the hero, so more of them hold something | |
