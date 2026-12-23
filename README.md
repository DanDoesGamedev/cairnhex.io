# DDGD.io template

Template for browser games on [dandoesgamedev.github.io](https://dandoesgamedev.github.io/).
Each game gets its own repo, its own page at `https://dandoesgamedev.github.io/<repo>/`, and a card on the hub automatically.

## New game checklist

1. **Use this template** → owner **DanDoesGamedev**, name e.g. `giant-lob.io`, **Public**.
2. **Settings → Pages → Source: GitHub Actions** (one-time; the workflow can't switch this on itself).
3. Edit `ddgd.json` (title, tag, detail). Set `"status": "live"` when it's ready to show.
4. Replace `REPO` in `index.html`'s Open Graph tags; add a 1200×630 `og.jpg`.
5. Fill in `specs/design.md` (copy of the design template) and open issues from the **Epic** and **Feature** templates.
6. Push to `main`. The **Check and deploy** workflow publishes the page.
7. The hub lists the game on its next hourly **Sync games** run (or run it by hand in the hub repo's Actions tab).

## How the hub finds games

The hub scans every **public, non-archived, non-template** DanDoesGamedev repo for a `ddgd.json` at the root.

| `status` | On the hub |
|---|---|
| `live` | Card shown |
| `wip` | Card shown, tagged *in development* |
| `hidden` | Not shown |

## `ddgd.json`

| Field | Required | Meaning |
|---|---|---|
| `title` | yes | Card title |
| `tag` | yes | Short line under the card, e.g. `Walker puzzle · browser` |
| `detail` | yes | One sentence, max 140 characters |
| `status` | yes | `live`, `wip` or `hidden` |
| `version` | yes | e.g. `"1.0"` (no leading v). Shown as tiny `Title v1.0` text bottom-right while playing. Convention: `0.1` new, `0.2` in development. **`live` requires `1.0` or above** (validator fails otherwise) |
| `order` | no | Lower numbers come first (default 100) |
| `url` | no | Play link if not this repo's Pages URL (e.g. itch.io) |

## Version badge

`index.html` loads `/ddgd-version.js` from the hub. It reads `title` and `version` from this game's `ddgd.json` and shows them in very small text at the bottom right. Bump `version` when you ship a notable update.

If it covers something of yours:

- **Fixed element in the corner** (e.g. a Quit button): `:root { --ddgd-version-bottom: 40px; }`
- **Bottom bar that changes height**: add `data-ddgd-bottom-bar` to it; the badge stays above it

## Layout

| Path | What |
|---|---|
| `index.html` | Interim page with the **Quit** button back to the hub, until CI exports the Godot build |
| `project.godot` | Godot 4.6 project (GDScript only). Open this folder in Godot and press F5 |
| `scenes/`, `src/` | Godot scenes and GDScript |
| `specs/design.md` | Design plan: loop, rules, data schemas, MVP, roadmap (template to fill in) |
| `specs/decisions.md` | Append-only decisions log |
| `.github/ISSUE_TEMPLATE/` | **Epic** (one per game) and **Feature** (one thing per issue) |
| `data/` | Content as JSON (cards, units, levels) and `tunables.json` for feel constants |
| `scripts/validate-manifest.mjs` | Manifest check, run in CI |
| `stack/art/` | Optional art modules (see below). Not deployed |
| `scripts/art.mjs`, `scripts/validate-art.mjs` | Copy art modules into the game; check `art/art.json` |
| `.github/workflows/deploy.yml` | Check on PRs; check and deploy on `main` |

## Art modules (optional)

Rendering is swappable: pick a module and the game code stays the same. Modules are **copied** into the game (no build step); the game may edit its copy.

```bash
node scripts/art.mjs add sprite-static   # copies stack/art/.core + the module into art/modules/, lists it in art/art.json
node scripts/art.mjs update              # adds new files only; changed files are reported and kept
node scripts/validate-art.mjs            # modules installed, files exist, match rules resolve
```

`sprite-static`: one image per sprite, motion faked by squash/stretch/bob/tilt, plus particles. Details, layout and the module contract: [`stack/art/README.md`](stack/art/README.md). Load order is `.core`, then modules, then the game's own `art/modules/.game/` overrides.

## Gameplay screenshots

The hub carousel shows 2-3 gameplay frames per live game, crossfading while its card is focused. They are captured by the hub's **Capture gameplay shots** workflow from the deployed game, using the `shots` block in `ddgd.json`. It re-captures whenever this repo gets a new commit (about 10 minutes later, once Pages has deployed).

```json
"shots": {
  "steps":   [ { "click": "#btnPlay" }, { "text": "Level 1" }, { "wait": 3000 } ],
  "count":   3,
  "every":   2500,
  "between": [ { "down": "KeyD" } ],
  "clip":    "canvas"
}
```

| Field | Meaning |
|---|---|
| `steps` | Run once after load to get into gameplay: `click` (CSS selector), `text` (click visible text), `wait` (ms), `down` / `up` / `press` (key), `mouse` ([x, y]) |
| `count` | Frames to save (default 3) |
| `every` | Ms between frames (default 2500) |
| `between` | Steps run between frames, e.g. move the player |
| `clip` | Capture only this element (usually `canvas`) instead of the whole page |

Without a `shots` block a live game falls back to a single `assets/games/<slug>.jpg` on the hub, or a plain colour.
