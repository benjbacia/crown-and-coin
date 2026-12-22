# Crown & Coin

An indirect-control fantasy strategy game. You are the captain of a small, underfunded mercenary
company, hired to hold a frontier march. You can't order anyone to do anything: you build guilds,
set taxes and pin gold to problems, and a cast of self-interested heroes decides whether your
problems are worth their time.

Design doc: kept in the project's Claude Doc ("Kingdom sim game design doc").

![The fort and town in isometric 3D](docs/screenshot-town.png)

## Playing

**Goal:** the campaign, *The Debt of the First Crown*, runs over five acts, one map each. In the first, a warlord holds Blackspire Hold at the far edge of the map, and from day 10 sends warbands against your settlements. Grow your heroes, then put a bounty on the warlord's head. Heroes of level 4 and up gather at a muster point and charge together. Slay the warlord to win the act, then pick four heroes to march on with the Captain and the war chest. The rest wait on the **Veterans' Roll**, and you can rehire them from the Fort tab in a later act. Each later act has its own goal and its own rule, set out in its briefing; the last ends with a dragon you can slay, pay or hire. Lose the Fort or the Captain and it's over.

**Spirits and bonds:** a hero's morale shows: below 30 they slump under a rain cloud, hit and dodge worse and lose a point of loyalty a day; above 80 they bounce about, fight better and gain one. A drink, a win or a friend's company lifts it. When a hero falls, their friends swear a grudge against whatever killed them (they hit that kind harder), walk out to the grave to pay respects, and the Chronicle remembers. In the Tavern, rivals come to blows and friends raise a cup.

**Side missions:** each act brings three optional jobs of its own, a few days apart: a lost stores wagon to find, a toll-keeper to run off, a wager with a rival captain, a village to hold through a raid. They are listed under the top bar. Click one to read its letter and see where it is, then answer it with ordinary bounties, or leave it. Most have a time limit, and the rewards are small: some gold, a late warband, a favour remembered in a later act.

**Parties:** friends who drink together at the Tavern may band into a party of up to four. The leader picks the outing, the rest follow when they're fit to, and they split loot evenly. (Everyone near a kill splits its gold and xp equally anyway.) You can also pay a Tavern to charter one from the heroes in town.

**Trade:** once the Fort is a Stone Keep you can build up to two Trading Posts. Each sends a caravan at dawn to the village you choose, and it pays 20 gold plus 3 for every tile of road, so the far villages pay best and pass the most lairs. Switch on a post's standing escort to put a 60 gold bounty on every caravan. A lost caravan leaves a wreck with half its goods for the first hero to reach it. Waystations go out by the villages: heroes rest and buy potions there, and caravans that pass close are patched up and pay a fifth more.

**The wilds:** the map is lived in. Deer, hares and crows graze round the Commons and bolt when a hero or a monster comes near, and crows gather at fresh graves. Monsters from rival lairs (wolves and goblins, poachers and cutthroats, the undead and anyone) brawl when they meet away from a hero, and now and then one wanders well beyond its doorstep. Lairs the company ignores still grow and spread. The sky changes by half-days: rain, fog and, in winter, snow. Chimneys smoke, windows and lanterns light at dusk, birds sing by day, and wolves and owls call at night. All of it is scenery that the rules never read; **Weather and wildlife** under Settings > Display turns it off.

**The town:** the fort and every village have people in them: peasants, haulers carrying sacks between the fort and the villages, guards on patrol, and children who run after any hero they see. They never fight and cost nothing, but they read the mood of the town. A clear lair, an elite or the warlord falling rings the bells and puts bunting and banners on the buildings for a while; a company returning home together draws a cheering crowd to the gate. A hero's death, a lost building, a lost tax collector or monsters near a village leave the town uneasy: fewer folk come out, the guard doubles, and in the worst days the ground-floor windows are boarded up. Everyone goes indoors at night but the guards, who carry lanterns.

Download the latest build from the [Releases](../../releases/latest) page. Every merge to main
publishes a new release with a Windows zip and an Android APK.

- **Windows:** unzip and run `CrownAndCoin.exe`. SmartScreen may warn about an unknown publisher: choose *More info*, then *Run anyway*.
- **Android:** copy `CrownAndCoin-android.apk` to your phone or tablet and open it. Android will ask you to allow installing apps from that source the first time. The build is debug-signed, so it isn't on the Play Store yet.

macOS and Linux builds are paused for now.

### Controls

Hover anything for a tooltip. Press F1 in game for the full list.

| Action | How |
| --- | --- |
| Pan | WASD / arrow keys, right-drag, or click the minimap (it turns with the camera, so up is up) |
| Large map | F: the whole map, with the regions and landmarks you have found named |
| Rotate the view | Q / E |
| Zoom | Mouse wheel |
| Select | Left-click a hero, building, monster, lair or flag |
| Next hero / back to the fort | Tab / H |
| Ride out in person | M rides out (or the fort's Ride out button). Right-click to walk or attack; M again to ride home |
| Build | Z X C V B N (Fencing Hall, Cavalry Stable, Fighters' Guild, Market, Tavern, Guard Tower), or any building from the Build tab, then click near the fort. Hold Shift to place several |
| Post a bounty | 1 Attack, 2 Explore, 3 Defend, 4 Escort, 5 Rescue, then click the target. With a valid target already selected, the key posts it at once |
| Quick bounties | Double-click empty ground for Explore, a monster or lair for Attack, a building, hero or caravan for Defend |
| Raise or withdraw a bounty | Select the flag, then G (+50), Shift+G (+200) or Delete |
| Keep heroes out of an area | 6, then click the ground: a Keep Out sign (25 gold) that heroes steer around. Select it and press Delete to take it down |
| Raise the Fort, upgrade a guild | Select the Fort or a finished guild or Guard Tower and use the button on its card, or the Fort tab |
| Captain's orders | Fort tab: pick an order, then click the map (or a hero, for the recall) |
| Recruit | Select a finished guild, press R, or pick a class button on its card |
| Hero gear | Select a hero: the card shows their weapon and its wear, their eight-slot pack (press I), and what promotes them |
| Pause / speed | Space, [ and ] |
| Menu | Esc (with nothing selected) or the Menu button: save to one of three slots, load a campaign, start a new one, or go back to the title screen |
| Save | Automatic too: the autosave is written every in-game day, when you go back to the title screen, and when you close the game |
| Cancel / deselect | Esc |

### Touch controls (Android)

| Action | How |
| --- | --- |
| Select, place a building or a flag | Tap |
| Post a bounty | Double-tap empty ground for Explore, a monster or lair for Attack, a building or hero for Defend |
| See what something is | Long-press it |
| Command the Captain | With the Captain selected, tap the ground to walk or a monster to attack |
| Cancel placing | Long-press anywhere |
| Game menu | The Menu button, or the back button |
| Pan | Drag with one finger |
| Zoom | Pinch |

## Developing

Requires [Godot 4.8](https://godotengine.org/download).

```sh
godot --headless --path . --import          # first time: builds the class cache
godot --headless --path . -s tests/run_tests.gd               # quick tests
godot --headless --path . -s tests/run_tests.gd -- --soak     # + 5 seeds x 30 in-game days, and 2 full campaigns
godot --path . -- --seed=3 --demo           # watch a scripted captain play
```

Layout:

- `src/sim/` is the whole simulation (world, heroes, AI, monsters, flags). No rendering, so it runs headless and fast-forwards in tests.
- `src/view/` draws the world in isometric 3D (placeholder models built from primitives in `models.gd`), the HUD, and turns clicks into calls on `World`.
- `tests/` has the headless test runner.

Every push runs the tests and exports Windows, macOS and Linux builds (see `.github/workflows/build.yml`).
Pushing a tag like `v0.1.0` also publishes a GitHub release with those builds.
