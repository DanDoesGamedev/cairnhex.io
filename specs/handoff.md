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
| 0 to 5: movement, combat, modifiers, matches, loot, threat, death, stash; and levels and perks (#87 to #89) | Live, v0.5 |
| MVP: skills, bosses, tutorial | Blocked by **#55**, the playtest gate |

## Next

1. Play it on a real phone: does the stash survive a reload (#51), and do three loops in a row work (#54)?
2. Play enough to answer #55, then add its `approved` label.

## Open questions

- Runs may be long: simulated players last about 370 to 410 turns. The aim is about 10 minutes.
- Runs in progress are not saved: reloading the page ends the run. The stash is safe.
- The smith (#91) must mark what it sells as `bought`, and `Items.clean` must keep the mark. The reaper already guarantees such an item a place on the blanket.
- Are the muted modifier marks easy enough to tell apart on a small phone?

## Working on it

| To | Do |
|---|---|
| Run the tests | `GODOT=/path/to/godot scripts/check-game.sh` |
| Tune the feel | `?dev=1`, or `data/tunables.json` |
| Skip the title | `?play=1` |
| Add an item, affix, perk, enemy or threat step | A row in `data/`; its fields are in `design.md`, section 3 |

**Look:** muted, Diablo 2-like, dark supernatural horror. Colours are all in `art/art.json`; the hero is drawn in what they wear, using the items' own art.

**Traps**

- `scripts/validate-art.mjs` fails on `main` too: `art/modules/.core/resolve.js` is missing.
- Anything measured while its screen is hidden gets the wrong size. Lay it out again when it is shown.
- A button must not free itself while it is being pressed: connect with `CONNECT_DEFERRED`.
