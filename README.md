# Crown & Coin

An indirect-control fantasy kingdom sim. You are the monarch of a small, underfunded kingdom.
You can't order anyone to do anything: you build guilds, set taxes and pin gold to problems,
and a cast of self-interested heroes decides whether your problems are worth their time.

Design doc: kept in the project's Claude Doc ("Kingdom sim game design doc").

![The castle and town in isometric 3D](docs/screenshot-town.png)

## Playing

Download the latest build for your system from the [Releases](../../releases) page, or from the
artifacts of the latest "Test and build" run under Actions.

- **Windows:** unzip and run `CrownAndCoin.exe`. SmartScreen may warn about an unknown publisher: choose *More info*, then *Run anyway*.
- **macOS:** unzip and open *Crown & Coin*. The build is not notarized yet, so the first time, right-click the app and choose *Open*.
- **Linux:** unzip and run `./CrownAndCoin.x86_64`.

### Controls

| Action | How |
| --- | --- |
| Pan | WASD / arrow keys, or right-drag |
| Rotate the view | Q / E |
| Zoom | Mouse wheel |
| Select | Left-click a hero, building, monster, lair or flag |
| Build | Pick a building on the bottom bar, then click near the castle (hold Shift to place several) |
| Post a bounty | Pick a flag type, then click its target |
| Raise or withdraw a bounty | Select the flag, use the buttons on the right |
| Recruit | Select a finished guild, press Recruit |
| Pause / speed | Space, or 1 / 2 / 3 |

## Developing

Requires [Godot 4.8](https://godotengine.org/download).

```sh
godot --headless --path . --import          # first time: builds the class cache
godot --headless --path . -s tests/run_tests.gd               # quick tests
godot --headless --path . -s tests/run_tests.gd -- --soak     # + 5 seeds x 20 in-game days
godot --path . -- --seed=3 --demo           # watch a scripted monarch play
```

Layout:

- `src/sim/` is the whole simulation (world, heroes, AI, monsters, flags). No rendering, so it runs headless and fast-forwards in tests.
- `src/view/` draws the world in isometric 3D (placeholder models built from primitives in `models.gd`), the HUD, and turns clicks into calls on `World`.
- `tests/` has the headless test runner.

Every push runs the tests and exports Windows, macOS and Linux builds (see `.github/workflows/build.yml`).
Pushing a tag like `v0.1.0` also publishes a GitHub release with those builds.
