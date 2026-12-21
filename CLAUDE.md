# Crown & Coin: notes for contributors

Indirect-control fantasy RTS (a Majesty successor). Godot 4.8, GDScript, isometric 3D, `gl_compatibility` renderer. The README has the player-facing rules and controls; `CHANGELOG.md` is the history of what each feature does.

## Contents: find it fast

Sections below: [Rules of the house](#rules-of-the-house) · [Setup](#setup) · [Layout](#layout) · [Tests](#tests) · [The soak](#the-soak) · [Running and screenshots](#running-and-screenshots) · [Pull requests and CI](#pull-requests-and-ci)

| If the task is about... | Start here | Then |
| --- | --- | --- |
| A tuning number (costs, damage, timers) | `src/sim/defs.gd` | soak if it shifts balance |
| A game rule, or what a hero does | `src/sim/world.gd`, `hero_ai.gd`, `skills.gd` | `--only=<test>`, then soak |
| A building, guild, Fort rank or order | `defs.gd`, `fort.gd`, `powers.gd`, `shrines.gd` | `fort_shot.gd` |
| Trade, caravans, side missions, parties | `trade.gd`, `missions.gd`, `party.gd` | matching `*_shot.gd` |
| Map layout, regions, roads | `src/sim/map_gen.gd` | soak (maps change balance) |
| Chronicle text, barks, scenes | `chronicle.gd`, `scenes.gd` (see humor style below) | quick tests |
| Hero spoken lines | `voice_lines.gd` (CI records audio; don't hand-edit `assets/audio/voices/`) | none |
| Saves and loading old saves | `save_game.gd`, `test_save_*` in `run_tests.gd` | quick tests |
| HUD, panels, tooltips, hotkeys | `hud.gd`, `*_panel.gd`, `hotkeys.gd` | view tests, screenshot |
| Camera, clicks, picking | `main.gd` | `test_view.gd` |
| Hero, monster or boss looks and animation | `hero_models.gd`, `hero_rig.gd`, `hero_moves.gd`, `hero_meshes.gd`, `gothic_*.gd` | `hero_sheet.gd`, `foe_sheet.gd`, `hand_shot.gd` |
| Gear tiers and promotion looks on heroes | `hero_kit.gd` (pieces fitted from `assets/heroes/fit.json`) | `rank_shot.gd`, `hero_sheet.gd --tiers= --promoted`, `head_shot.gd` (helms and hair, front and back; `--faces` for faces) |
| Clipping (weapons, hands, wings, feet; belts, buckles and trim coming away from the body; one layer of clothing showing through another) after a stance, attack or sculpt change | `tools/hero_poses.gd` then `tools/check_clipping.py` (numpy, scipy; runs from the repo alone) | docstring in `check_clipping.py`; `tools/fit_worn.py` fixes a `worn` failure, then `tools/fit_layers.py` a `layers` one (about 5 min a class: run them with `xargs -P4`) |
| Sculpted hero `.glb` pipeline | `tools/rig_heroes.py`, `check_heroes.py`, `fit_heroes.py`, `fit_worn.py`, `fit_layers.py`, `fit_faces.py` (rerun after a sculpt changes) | docstrings in those files |
| Sound effects | `tools/gen_audio.py`, `src/view/sfx.gd` | none |
| Balance over a whole campaign | `tools/balance_probe.gd` | [The soak](#the-soak) |
| Opening a PR | [Pull requests and CI](#pull-requests-and-ci), `CHANGELOG.md` | |
| Command won't run / `godot` missing | [Setup](#setup) | |

## Rules of the house

- Godot 4.8, GDScript. Warnings about inferred Variant types are treated as errors: type `var x: T = ...` when the right side is a Variant (dictionary lookups, `.get()`, untyped arrays).
- Keep game rules in `src/sim/` with no rendering, and keep `src/view/` free of game rules. Tuning numbers live in `src/sim/defs.gd`.
- New `class_name` scripts need `godot --headless --path . --import` before tests can see them.
- Humor style (Chronicle, barks): warm and not too dry, character-driven, no memes, no fourth-wall breaks.

## Setup

Godot 4.8 stable must be on the PATH as `godot`. If it isn't (fresh cloud container):

```sh
mkdir -p /opt/godot && cd /opt/godot
curl -sSL --fail -o godot.zip https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip
unzip -q godot.zip && mv Godot_v4.8-stable_linux.x86_64 godot && ln -sf /opt/godot/godot /usr/local/bin/godot
cd - && godot --headless --path . --import      # ~10 s, builds the class cache; rerun after adding a class_name
```

Screenshots and view tests need a display: `xvfb-run` is installed in the cloud container.

## Layout

- `src/sim/` is the whole simulation. No rendering, runs headless. `world.gd` (`World`) is the hub: state, `tick(dt)` (0.1 s steps work well), and the public API the UI and the bot call (build, recruit, post flags). Around it:
  - Data: `defs.gd` (`Defs`: classes, monsters, buildings, weapon tiers, powers, side missions, every tuning number), `names.gd`.
  - Actors: `unit.gd` base, then `hero.gd`, `monster.gd`, `building.gd`, `lair.gd`, `monarch.gd` (the Captain), `caravan.gd`, `collector.gd`, `treasure.gd`; `flag.gd` is a bounty.
  - Behaviour: `hero_ai.gd` (utility AI, colours by class and temperament), `skills.gd`, `party.gd`.
  - Systems: `fort.gd` (ranks, orders, research), `powers.gd` (guild powers), `shrines.gd`, `trade.gd`, `missions.gd`, `map_gen.gd` (regions, roads, rivers), `codex.gd` (field book, derived from the rules).
  - Story and text: `chronicle.gd` (the Chronicler and barks), `scenes.gd` (spoken scenes), `voice_lines.gd` (heroes' spoken lines; JSON-shaped, read by `tools/gen_voices.py`).
  - `bot.gd` is the scripted Captain that plays through the same public API as the UI (used by `--demo`, the soaks and the balance probe). `save_game.gd` stores the whole world by walking script variables, so a new field on a sim class is saved automatically; old saves must still load (give new fields defaults and test it).
- `src/view/` is rendering and input: `main.gd`/`main.tscn` (the game scene, camera, picking, clicks to `World` calls), `hud.gd`, panels (`fort_panel`, `inventory_panel`, `codex_panel`, `settings_panel`, `game_menu`, `story_panel`), `hotkeys.gd` (every shortcut, rebindable), `terrain.gd`, `minimap.gd`, `sfx.gd`. Models: `models.gd` (buildings, classic look), `hero_models.gd`, `hero_rig.gd` and `hero_moves.gd` (skeleton and attack key poses), `hero_meshes.gd` (the sculpted `.glb` heroes in `assets/heroes/`), `gothic_*.gd` (the gothic look for heroes, monsters, bosses and weapons).
- `tests/` has `run_tests.gd` (headless sim tests, ~4000 lines, one `test_*` function per area), `test_view.gd` and `test_menu.gd` (need a display).
- `tools/` has screenshot and sheet scripts (`*_shot.gd`, `*_sheet.gd`), `balance_probe.gd`, the asset pipelines (`rig_heroes.py`, `hero_extras.py`, `check_heroes.py`, `gen_audio.py`, `gen_voices.py`, `act_voices.py`) and `fail_on_script_error.sh`.
- `assets/`: `heroes/` (rigged models), `audio/` (about 1,400 sounds and voice lines, mostly generated), `fonts/`. Don't edit audio under `assets/audio/voices/` by hand: the `Record hero voices` workflow regenerates it when `voice_lines.gd` changes on a `claude/**` branch.

## Tests

Run from the repo root. Times are from a cloud container.

| What | Command | Time |
| --- | --- | --- |
| Quick sim tests (~2,300 checks) | `tools/fail_on_script_error.sh godot --headless --path . -s tests/run_tests.gd` | ~85 s |
| One test function (drop the `test_` prefix) | `godot --headless --path . -s tests/run_tests.gd -- --only=weapon_durability` | seconds |
| First-level soak, tunable | `... -- --soak-only --seeds=1,2 --days=30` | ~35 s per seed |
| Campaign soak, tunable | `... -- --campaign-only --seeds=1 --days=50` | ~3.5 min per seed (all five acts) |
| Everything the sim tests can do (CI runs only the quick tests for now) | `tools/fail_on_script_error.sh godot --headless --path . -s tests/run_tests.gd -- --soak` | ~10 minutes (quick ~1.5, soak ~3, two campaigns ~7) |
| View click maths, menus | `tools/fail_on_script_error.sh xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tests/test_view.gd` (and `test_menu.gd`) | ~10 s each |

Always go through `tools/fail_on_script_error.sh` for full runs: a GDScript `SCRIPT ERROR` aborts one function but lets the run exit 0, and the wrapper fails on it (CI does the same). Pass the log through `tail`, not `head`: the verdict is the last line (`N checks, M failures`).

`check(cond, msg)` is the assertion; failures print `FAIL: msg`. New rules get a `test_*` function, added to the list in `_init`, plus a `--only` run while you work.

### The soak

**Soaks are paused until the balancing pass** (Ben, Dec 17): CI and threads run only the quick tests. Don't run soaks or add them back to CI until the balancing pass starts.

The soak is the scripted `Bot` playing the real simulation at speed, to catch things unit tests can't: economy collapse, heroes stuck, balance drift, crashes deep into a campaign. Read the summary lines, not just pass/fail:

- `seed N: day D, gold, heroes (dead, deserted), kills, bounties, explored, game over, longest stuck` per seed, then `level:`, `fort:`, `taxes:`, `treasure:`, `trade:` and `ledger:` lines under it. `first level won in X of 5 seeds` is the headline: currently 4 of 5 within 30 days; the test needs more than half.
- The campaign soak prints one `seed N act A:` line per act, `note: the fort fell` for a lost act, and `campaign: X of Y seeds finished, Z acts won`. It passes at **80% of acts won** (8 of 10 for the two seeds CI plays), so one seed stalling at the dragon is expected; a company collapsing in Act II is not.
- Compare against `main` when a number moves: the same seed is deterministic, so a change in `dead`, `gold` or `won in` is yours.

**When to run it:** only when you touched `src/sim/` (rules, AI, `defs.gd`, map generation, the bot) or something the sim reads from `assets/`. For anything else (view, models, UI, tools, docs, audio), the quick tests are enough; skip the soak. While iterating on a sim change, use `--soak-only --seeds=1 --days=30` or `--only=...`, and run the full `-- --soak` once before you open the PR. `tools/balance_probe.gd` (`-- --seeds=1,2,3 --days=50 --acts=5`) prints one JSON line per day and per act when you need to chart the economy.

## Running and screenshots

- Play: `godot --path . -- --seed=3 --demo` (a scripted Captain plays; `--advance=N` fast-forwards first). Command-line options go to the game scene directly.
- Every `tools/*_shot.gd` stages one scene in the real game view and writes a PNG. Each file's header comment gives its exact command; they all take `--out=`. They need a display and the `opengl3` driver, e.g. `xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 -s tools/town_shot.gd -- --out=/tmp/town.png` (about 20 s). Use `fort_shot`, `pack_shot`, `muster_shot`, `mission_shot`, `party_shot`, `trade_shot`, `power_shot` and so on to match the area you changed; copy the nearest one when you need a new staged scene.
- Name the area and the resolution (1600x900 is the game's design size) so the next thread doesn't search: "the Fort tab at 1600x900", not "some UI".
- Screenshots and builds do not go in the repo (only the three README images in `docs/`). Save them under `/mnt/project-files/screenshots/<topic>/` and attach them to the reply. Before/after pairs help for visual changes.

## Pull requests and CI

- Work on the branch the session gives you, push, open a PR against `main`. Start the PR body with the attribution lines the session instructs, then mirror the sections of earlier PRs: what changed, why, and a **Checks** section with real numbers (`N checks, 0 failures`, soak lines if you ran it).
- Add an entry to the top of `CHANGELOG.md` as `## Unreleased: <short title>`. CI publishes the first `## ` section as the release notes, so keep the newest on top and write it for players, with a "For developers" bullet for file pointers.
- Update the README (controls table, rules paragraphs) when a player-facing rule or key changes. Rebindable keys live in `hotkeys.gd`.
- CI (`.github/workflows/build.yml`) runs the quick tests (no soak until the balancing pass), the two view checks under xvfb, then exports Windows and Android builds; every merge to `main` publishes a release. Don't edit the workflows or the default CI soak size unless asked.
- Keep one thread per theme: related asks (all the weapon types, say) belong in one PR.
