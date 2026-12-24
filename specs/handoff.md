# Cairnhex: project handoff

Start here in a new project or chat. Rules live in [`design.md`](design.md), choices in [`decisions.md`](decisions.md); this page only says where things stand. Update it when a batch lands.

## Project instructions to paste

```text
Project: Cairnhex, a hex-sliding roguelite for the browser (Godot 4.6, GDScript).
Repo: DanDoesGamedev/cairnhex.io. The hub it is listed on: DanDoesGamedev/DDGD.io.
Read CLAUDE.md, specs/handoff.md and specs/design.md before starting.
Work from the GitHub issues and their milestones. Log choices in specs/decisions.md.
Never start an issue that depends on a "decision" issue without the "approved" label.
Ask before merging and before changing the version in ddgd.json.
```

## Where it stands (24 December 2026)

| Stage | State |
|---|---|
| 0 to 3: movement, combat, modifiers, matches | Live, v0.4 |
| 4 and 5: loot, threat, death, stash; and levels and perks (#87 to #89) | PR #99, waiting for Dan to merge |
| MVP: skills, bosses, tutorial | Blocked by **#55**, the playtest gate |

## Next

1. Merge PR #99, and decide the version (0.5 suggested).
2. Play it on a real phone: does the stash survive a reload (#51), and do three loops in a row work (#54)?
3. Play enough to answer #55, then add its `approved` label.

## Open questions

- Runs may be long: simulated players last about 370 to 410 turns. The aim is about 10 minutes.
- Reloading the page during a run loses the gear that was brought. Saving a run in progress would fix it.
- The reaper offers 3 random worn items, so a brought item may not be among them.

## Working on it

| To | Do |
|---|---|
| Run the tests | `GODOT=/path/to/godot scripts/check-game.sh` |
| Tune the feel | `?dev=1`, or `data/tunables.json` |
| Skip the title | `?play=1` |
| Add an item, affix, perk, enemy or threat step | A row in `data/`; its fields are in `design.md`, section 3 |

**Traps**

- `scripts/validate-art.mjs` fails on `main` too: `art/modules/.core/resolve.js` is missing.
- Anything measured while its screen is hidden gets the wrong size. Lay it out again when it is shown.
- A button must not free itself while it is being pressed: connect with `CONNECT_DEFERRED`.
