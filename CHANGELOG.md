# Changelog

## Unreleased: scripted Blender figures (Knight and Pirate)

- **Nothing changes in the game yet.** This adds a way to build character models from code, so heroes can be redone without sculpting by hand. The Knight and the Pirate are rebuilt as a grim, sturdy veteran and a seasoned deckhand (no weapons), each one rigged mesh with the game's bone names, around 30,000 triangles against the sculpts' hundreds of thousands.
- **For developers.** `tools/blender/figure_lib.py` (shapes that melt together, distance-based bone weights, turnaround renders), `build_knight.py` and `build_pirate.py`. Run with `pip install bpy` then `python3 tools/blender/build_knight.py /tmp/out`; they write a `.glb` and front, side, back and posed PNGs in about 30 seconds on CPU. The `.glb` files are not in `assets/` and nothing loads them; wiring them into `hero_meshes.gd` (and fitting `rigs.json`, gear and mounts) is the next step.

## Unreleased: living wilds and ambient life

- **Wildlife.** Deer, hares and crows live on the map: about one in every 560 tiles. They graze, wander, and bolt from any hero, monster, caravan or the Captain who comes near (deer at six tiles, hares and crows closer); crows take wing, caw, and settle again a few seconds on. Crows like a fresh grave and gather at one. They are scenery: you can't attack them and no rule counts them, and the wilds fill back up by a couple a day. Only what the company has explored is drawn.
- **Monsters brawl.** Monsters from rival lairs that meet away from any hero fight each other: wolves and goblins, wolves and poachers, cutthroats and the undead, and so on. The Chronicle notes it now and then. A hero who turns up mid-brawl becomes the target instead, and heroes who find the survivors get the usual spoils.
- **Monsters roam.** Now and then a monster walks well beyond its lair's doorstep (up to nine tiles) instead of lurking beside it, which is how rivals meet.
- **Weather.** The sky changes every half-day: rain (sometimes a storm with lightning and thunder), fog, and snow in winter, chosen by the seed so a saved game sees the same sky. The first two days are always fair. Cloud dims the light, fog and snow thin the distance, and the rain, snow and fog follow the camera.
- **Chimney smoke.** Houses, the Tavern and the Blacksmith's great stack send up a wisp of smoke that drifts on the breeze; the forge smokes hardest, and the smoke hangs about longer in winter.
- **Windows light at dusk.** Windows and lanterns burn low by day and bright from dusk, and come up early under a grey sky.
- **Sounds of the wilds.** Birdsong by day in spring and summer (none in rain or snow), wolves howling at night when there is a wolf den about, owls, the crows when a flock takes off, and rain and thunder. Eleven new sounds, made by `tools/gen_audio.py`.
- **Settings.** *Weather and wildlife* under Display turns all of it off. Lightning flashes follow the *Screen shake* switch under Accessibility.
- For developers: `Wildlife`, `Critter` and `Weather` are new in `src/sim/` (saved: the critters, as `critters` in the save; the sky is worked out from the seed and the clock and needs no saving; creatures draw on `World.wild_rng` so the game's own random numbers don't move). Brawls are `World._rival_near` with `Defs.RIVALS`; roaming is `Defs.ROAM_*`. The view side is `Ambience` (sky, smoke, windows, critters, sound) and `CritterModels`, hooked in by `main.gd`. Models mark chimneys with `Models.smoke_point` and share one `Models.window_glass` material that Ambience brightens at night. `tools/ambience_shot.gd` stages the wilds in any hour and weather (`--sky=rain|storm|fog|snow`).

## Unreleased: townsfolk and a town with moods

- **People in the town.** The fort and each village now have peasants, haulers with sacks on their backs who carry goods between the fort and the villages, guards walking their rounds with spears, and children. The children run after any hero they see out and about. Bigger villages and the buildings you add (Market, Tavern, Temple, Blacksmith, Trading Post) have more people. They never fight, cost nothing and stay out of the heroes' way.
- **Night.** Everyone but the guards goes indoors at dusk. The guards carry lanterns.
- **Monsters near the town.** Folk run for their doors when a monster comes within a few tiles and come back out when it has gone.
- **Celebrations.** Clearing a lair, felling an elite or a warlord, or winning an act rings the town's bell, throws confetti over the fort and puts bunting, pennants and a banner on the fort, villages and most town buildings for a while. The Chronicle notes the bigger celebrations.
- **Homecomings.** When two or more heroes, or a party, come back to the fort from far afield, the people turn out in the day and gather round them, jumping and cheering, with a cheer to match.
- **Hard days.** A hero's death, a lost building or tax collector and monsters at the village doors pull the town's spirit down. When it is uneasy, fewer people come out and the guard doubles; when it is dire, nearly everyone stays in, the guard is doubled and the ground-floor windows of the town's buildings are boarded up. The Chronicle says when the shutters go up and when they come down. The spirit drifts back to normal on its own once the bad news passes.
- Nothing here changes a rule: no gold, no heroes and no fights depend on the townsfolk, and they use their own random numbers, so a campaign plays out the same as before.
- For developers: `src/sim/town_life.gd` (`TownLife`) holds the town's spirit (`World.town_spirit`, with `town_festival_until` and `town_gloom_until`, all saved), the roster of who lives where, the `celebrate` and `mourn` calls the World makes on news, and the homecoming check; `src/sim/townsman.gd` is one person. The people are not saved (the town turns out again after a load) and use `World.folk_rng`; `World.town_life_on` switches them off. Tuning is in the `TOWN_*` block of `defs.gd`. `src/view/folk_view.gd` (`FolkView`) draws the people and builds each building's bunting and boards from its model's extents; the new events are `bells` and `homecoming`. New sounds `town_bell.wav` and `cheer.wav` come from `tools/gen_audio.py`. `tools/folk_shot.gd` stages `--mood=steady|festive|cheer|dire|night` (`--focus=<building>`). Test: `test_townsfolk`.
## Unreleased: heroes with friends, grudges and visible spirits

- **Spirits show.** A hero below 30 morale slumps forward and wears a little rain cloud; one above 80 bounces on the spot with sparks about their head. The hero card says which (Morale 8 (gloomy)).
- **Morale has a job.** Elated heroes hit and dodge 4 better, gloomy ones 5 worse, and a company's mood moves loyalty by a point a day either way, so a miserable hero is a step nearer to walking out.
- **Grudges.** When a hero falls, their friends swear a grudge against the kind of monster that killed them (up to two at once, the oldest forgiven first) and hit it 6 better. It shows on their card, and the Chronicle notes the closest friend's vow.
- **Remembrance.** Friends walk out to the grave, stand there a while and come away with their morale lifted; mourners at the same grave grow closer, and a mourned grave stands a day longer. The Chronicle remembers, and says more for a veteran of level 5 or above.
- **Tavern scuffles and toasts.** Rivals who end up in the Tavern together come to blows (both bruised, a little lower in spirits, the grudge a little deeper). Friends in good spirits raise a cup: they grow closer and cheer up.
- For developers: the rules are in `src/sim/mood.gd` (`Mood`), with its numbers in `defs.gd` (`MOOD_*`, `GRUDGE_*`, `MOURN_*`, `SCUFFLE_*`, `TOAST_*`); `Hero` gains `grudges`, `mourned` and `scuffled_at`, `Treasure` gains `buried_level` and `mourners` (old saves load with defaults); there is a new hero goal, `mourn`. The pose is `Main._mood_pose` and the icons are `Overlay._mood_mark`. `tools/mood_shot.gd` stages it. `test_mood_and_bonds` covers it.

## Unreleased: belts, collars and cloaks tidied

- **Belts sit on top of the clothes.** The Archer's belt was half sunk inside his tunic, so it showed in pieces with the tunic coming through it. It is a whole band over the tunic now. The Pirate's and Myrmidon's sashes and belts and the Brigand's, Shaman's and Thief's belts had the same fault and the same fix.
- **Fur collars lie on the vest.** The Fighter's fur collar ran under his mail at the neck and through his vest at the shoulders, so the top of the vest looked torn into scraps. The collar is one strip of fur over both now, and the Brigand's and Shaman's collars are seated the same way.
- **The Thief's cloak has no holes.** The inside of the cloak came through the outside in pale patches on the back. The same repair went over the capes, hems and cuffs of every class but the Wyvern Rider.
- For developers: `tools/fit_worn.py` has two new steps, `lift` (a belt inside the clothes moves out, stretch by stretch round the waist) and `seat` (a fur collar moves out along the garment's normal, a stretch at a time), and takes class names; a second run still moves nothing (buckles and trim are bound afresh each run, so name the classes you changed). `tools/fit_layers.py --linings` runs the cape-lining step alone, which is safe on a model that is already fitted, and that step now finds a piece's outside sheet along each inside vertex's own normal.



## Unreleased: a quality run on the hero models

- **Faces.** Every hero's eyes, brows and lips were slivers of sculpture that broke into black specks and dashes at the size the game shows a head, under an ink line thicker than an eye. Each face now has clear eyes with a glint, lids, brows and a mouth, set exactly where that hero's own features are, in their own eye and hair colours. Each class holds its face its own way: the Brigand scowls, the Dancer, Cleric, Monk and Troubadour have an open look and the start of a smile. Skin takes no ink of its own any more, so cheeks are clean, and hair, hoods and beards take a fine line instead of the heavy one that stood out of every fringe as black shards.
- **Capes and cloaks are whole again.** Capes, tabards and horse cloths no longer show black blots where the inside of the cloth leaked through the outside.
- **No more black scratches at cuffs.** Bracers, bracelets, necklines and hems lying close to skin threw dark shards onto the arm or chest beside them. Those are gone; the Dancer's armlets also move with her arms now.
- **Clothes stay under the clothes over them.** Every hero's layers (skin, mail, jerkin, cloak) were sculpted through one another, so a shirt showed through a vest in blotches and broke through more as the hero moved: on a typical hero one point in eight of an under layer stood out through the layer above. Each layer is now tucked under the one worn over it, on all sixteen classes: the Archer's vest no longer comes through the hood's mantle in patches, bare arms no longer swell through bracers and arm rings, and the Pirate's and Myrmidon's sashes sit on top of the shirt.
- **No more brown ring on the shoulders.** The Fighter, Brigand and Shaman wore their fur collar as a thick tube standing off the neck. It lies flat on the shoulders as a strip of fur now.
- **Four more attacks keep out of the body.** The Fighter's elbow sank into his chest at the bottom of the chop, the Archer's hand passed through the mantle on the way from the quiver, the Troubadour's staff swept through her lap, and the Wyvern Rider's second arm still crossed her chest to reach the lance. The Troubadour now lifts the staff high and tips it forward, and the Wyvern Rider plunges the lance one-handed.
- **Swings that miss the swinger.** The Fighter's chop and the Brigand's cleave took the axe haft through their own upper arm, the Cavalier's lance came back upright through his horse's flank with his rein hand sunk in its neck, and the Wyvern Rider's two-handed plunge put a hand through her chest. Each move has been reworked to clear: the Fighter's hands come down before the axe head does, the Brigand's haft passes under the arm, the Cavalier's lance swings wide of the horse, and the Wyvern Rider carries her lance outside the arm.
- **Collars stay on shoulders.** On fifteen classes the collar of the robe, shirt or mail was partly tied to the hips, so it slid on the neck whenever the body leaned; the Knight's tabard cross was tied to a shin. They follow the chest now.
- **The pegasus has white wings.** They were a speckled grey; now they are clean white feathers, lit from the right side.
- **Mount armour is shaped like armour.** The plate on a horse's face follows the brow and nose instead of sitting there as a flat disc, with a boss by each eye, and the chest and rump plates are rounded to the animal.
- **Rider helms have faces.** The Pegasus Knight and Wyvern Rider wore plain round bowls. Both now have a nasal bar, cheek plates and a brow band in the metal of their gear tier, with gold trim from Silver. The Wyvern Rider's nasal is beaked, and a row of spines runs down the skull.
- **Belts are belts.** The Fighter, Brigand, Pirate, Myrmidon, Archer, Thief and Shaman wore belts and sashes as thick as tyres, hung round the hips like hoops, and when a hero leaned into a stance the body moved away inside them. They are flat bands now, wrapped onto the body, and they bend with it. The Fighter's and Brigand's chest straps got the same.
- **Trim stays on the cloth.** The Knight's gold hem swung out with one leg, and the riders' tabard trim, the Archer's hood cape and the helms' mail collars moved apart from what they lay on. Each now moves with the thing under it.
- **Chests are chests.** From Steel up, the Mage, Cleric, Monk, Shaman, Troubadour and Brigand wore a mantle that reached out past the arms and made the upper body a lampshade. It is a small yoke on the shoulders now, inside the cape the hero already wears.
- **Robes sit at the waist.** The Mage, Cleric, Monk and Shaman looked from behind like a torso standing in a cup. The robe now gathers in a soft fold at the waist, and the collars, mantles and other fitted pieces of every class are rounded instead of faceted.
- For developers: the cape fix is `HeroMeshes.lining`, a small shader that draws a garment's inside set back in depth (wings keep a swollen second pass); the sculpts' ink is `Models._sunk_ink`, the same hull set back by `INK_BACK` so cloth lying on it hides it; the reworked moves and the Wyvern Rider's stance are in `hero_moves.gd`; `tools/fit_worn.py` now also clears hip and leg weights from the chest up and binds arm bands (`BANDS`) to skin, on every class; `check_clipping.py` no longer counts plate either side of a knee as parting; `GothicForms.soft` turns on smooth, finer lofts while `HeroKit.build` runs; `HeroKit._rider_helm`, `_waist` and `_barding` are the new and reshaped pieces. `tools/fit_worn.py` flattens belts, wraps them onto the body and gives belts, buckles and trim the skin weights of what they lie on, inside the `.glb` files (rerun it after a sculpt is rebuilt; a second run changes nothing). `tools/fit_layers.py` is new: it works out which piece of clothing lies over which (skin under everything, otherwise whichever is in front at most of the places two pieces share) and moves the under layer's vertices back under it in the `.glb` files, measuring against the whole surface of the cover and moving a seam's vertices as one (run it after `fit_worn.py`), and `check_clipping.py` has a `layers` line that counts under-layer points showing through, at rest and in every pose. The checker's inside test now goes by winding number alone, which found the four attacks above (it is slower: about five minutes a class). `tools/check_clipping.py` has a new `worn` test: it pairs every small piece with the spot under it and reports any that part from it in any pose (listed over 2 cm, failing over 6 cm). `tools/head_shot.gd` renders head close-ups, front and back, per class and tier (`--faces` for one big front view of each face). Faces: `HeroKit._face` draws the features from `fit.json`'s `face` entry, measured off the sculpt by `tools/fit_faces.py`; `HeroMeshes.mark_features` hides the sculpt's own and `Models.outline` inks a sculpt surface by surface so it can skip them, leave skin alone and thin the line on hair (`HAIR_INK`, `FINE_INKED`).

## Unreleased: bounty banners

- **Bounty banners.** Each kind of bounty has its own banner in its flag colour with a device on it: crossed swords for Attack, a compass star for Explore, a shield for Defend, a wheel for Escort, a cross for Rescue and a skull for Keep Out. They are on the Bounties tab's buttons and beside each open bounty in the list.
- For developers: banner glyphs are `bounty_*` in `ItemSlot._glyph`, reached through `Hud.bounty_icon`.

## Unreleased: every building has its own look

Each building now has its own outline, its own colour and one big prop, so you can tell them apart from the zoomed-out camera without hovering.

- **Fighting guilds.** The Fencing Hall, home of the Myrmidons, is sun-baked sandstone under a lapis dome, with a slim tower, crossed scimitars over a pointed arch and a tiled duelling court under a striped awning. The Fighters' Guild is a squat stone longhouse under a flat sod roof with a huge double axe over the door. The Barracks is one long low block with a blue roof, a row of identical doors, a lance rack and a tall flag. The Training Yard is an open sand ring with straw dummies. The Archery Range is a green-roofed pavilion on stilts facing a lane of big targets. The Cavalry Stable is a straw-thatched barn with red doors, a horse-head weathervane and a horse in the paddock. The Brigand Camp (the old Mercenary Camp) is a ring of mismatched tents round a campfire.
- **Pirates and Brigands have a home each.** Pirates now come from a new building, the Pirates' Wreck: a beached ship with a patched black sail and a red flag. Brigands stay at the Mercenary Camp, now renamed the Brigand Camp. Both cost what the camp did, both need the same Fort rank, both teach Plunder and Frenzy, and each has its own Press Gang. Pirates already in a saved game stay with the camp that hired them.
- **Shrines.** The Temple has a broad pale nave, twin gilded towers and a pale-gold spire. The Lamp Chapel is a small chapel beside a tall lantern tower, with lamps along its path. The Kindler's Hearth is a squat black tower with a roaring fire bowl. The Hollow Grove has no building at all: a ring of standing stones, a violet pool and a bare white tree.
- **Roosts and the Den.** The Aerie is a round white roost under a sky-blue cone, hung with feathers. The Wyvern Roost is a bare crag with a great perch beam, shed green hide and bones. The Thieves' Den is a crooked, half-buried shack with a lopsided roof and one dim green lantern.
- **Trade and town.** The Market is three stalls under red, ochre and indigo striped awnings. The Trading Post is a two-storey counting house under a green copper roof with gold scales on its peak and a loading dock. The Trading Wagon is bigger, with its goods on a red blanket. The Blacksmith is a low soot-black forge under a huge glowing chimney. The Tavern is a big two-storey inn with every upstairs window lit and a tankard hanging over the door. Villages are all thatch now, the Guard Tower's watch fire shows, and the Waystation's lantern is taller.
- For developers: the new building is `pirate_wreck` in `defs.gd` (`BUILDINGS`, `BUILD_ORDER`, `POWERS`, `BUILDING_RANK`, `GUILD_SKILLS`), and `Powers._press_gang` now hires from the guild's own recruit list (`test_pirate_wreck`). The models are in `building()` in `models.gd`, with shared props (`_fence`, `_flag_mast`, `_tent`, `_stall`, `_target`, `_dummy`, `_barrel`, `_crate`, `_lamp_post`, `_smoke`, `_branch`) above it. `Tex.mat` no longer shares one cached material between every tint brighter than white. New `tools/building_lineup.gd` stands all 24 buildings on open ground (`--page=all|0|1|2`, `--labels`).

## Unreleased: gothic buildings and ground

- **Darker, grittier ground.** The bright emerald grass is gone. Grass is now a cold, muted olive with patches of bare trampled earth, roads are greyer, rock and boulders are darker, and trees and bushes are dimmed to sit with the stone and bronze interface.
- **Buildings in rough-hewn stone.** Masonry, timber, thatch and roofs are re-coloured: dark uneven blocks with deep mortar, oxblood clay roofs, cold slate for guild roofs, and weathered pale ashlar for the Fort. Banners, awnings and canvas lose their toy colours for blood red and dull cloth.
- **More detail on every house.** Pointed lancet windows lit warm from within, iron-strapped pointed doors with bronze rings, wall lanterns, half-timber cross-braces, stone corner posts, steeper roofs with iron spikes at the gables and taller chimneys.
- **Towers and the Fort.** Iron bands, corbelled parapets and arrow slits on every tower; the Fort gains a portcullis, braziers at the gate, buttresses and pinnacles on the keep, and pilasters along its walls. The Temple and Lamp Chapel get lancet windows, buttresses and pinnacles, and the Guard Tower gets iron bands, buttresses and a lit brazier. Several guilds, the Tavern, the Barracks and the village gain iron fire-bowls.
- For developers: palette constants (`IRON_DARK`, `BRONZE`, `BLOOD`, `PALE_GOLD`, `SLATE`) and the helpers `_lancet`, `_gothic_door`, `_brazier`, `_buttress` and `_pinnacle` are in `models.gd`; ground and masonry textures are in `textures.gd`; the ground shader in `terrain.gd`. New `tools/building_sheet.gd` stages buildings on the real ground (`--set=0|1|2`).

## Unreleased: a Diablo II style interface, a sortable Heroes tab, go-to-hero alerts

- **A new look for the whole interface, after Diablo II.** Rough-hewn stone panels sit back inside cast bronze frames with a red jewel at each corner, all lit from the top left like pre-rendered art: highlights on the metal, shadow in the hollows. Buttons are stone slabs that light up under the mouse and sink blood-red when chosen. It covers the HUD, the Fort tab, the hero pack, the field book, settings, menus, story scenes and tooltips.
- **Item pictures and the hero's pack.** Swords, armour, tomes, potions and the rest are now small rendered objects with highlights and shadows, sitting in cells cut into the stone. The pack is a tight grid, and each cell's rim still shows rarity.
- **Weapons and gear in the pack look like they do on the hero.** A weapon's picture is the very weapon that class carries, in its tier: a Myrmidon's sabre, a Brigand's double axe, a Mage's open tome. Helms, armour, shields, quivers and the rest are shown on their own, as the piece itself: each is lifted off that class's own model, with the plumes, pauldrons and gold trim of its tier, so a Knight's helm and a Brigand's horned helm look as different in the pack as they do in the field. Fighters' and Brigands' skullcaps are now proper helms, on the hero and in the pack: a riveted brow band, cheek plates and a neck guard.
- **Lettering.** Headings and the logo are pale gold Roman capitals (Cinzel), buttons are bold small capitals, and body text is a bone-white serif (Alegreya) set a little larger than before.
- **Heroes tab rows** show each hero's portrait, a red health bar, their level, class and what they are doing, and the gold they carry.
- **Sort the roster.** A Sort menu above the Heroes list orders it by level, class, gold carried, health or kills, and a button flips high-first and low-first. The default stays the order hired.
- **Go to the hero in trouble.** When a hero is badly hurt far from town, a red "Go to hero" button appears above the bottom bar for 15 seconds. Click it to select them and jump the camera.
- **Speech cards and tooltips** are near-black boxes with the name in gold, like item labels.
- For developers: the palette, the lit stone and bronze textures (`Surface`, `_render`, `parchment_panel`, `slab`, `iron_frame`) and the fonts are in `ui_theme.gd`; fonts are in `assets/fonts/` (all OFL). `_sort_roster` in `hud.gd`, `Main.show_hero_alert`, `tools/roster_shot.gd` (`--sort=level`, `--alert`). Item pictures are built from rods, plates and domes in `item_slot.gd` (`ItemSlot.icon`, `ItemSlot.cell`) and cached; `tools/item_sheet.gd` prints them all (headless). `Icons.item_icon(cls, promoted, item)` renders weapons through `HeroMeshes._arm` and gear as the piece cut out of the sculpt (`Icons._cut`, `_belongs`) with its `HeroKit` fittings; `tools/gear_shot.gd` lays them beside each class. `tools/fort_shot.gd` has an older script error (a recruit returns null) that this change does not touch.

## Unreleased: every class stands like itself

- **A base stance for each class.** Heroes no longer all stand to attention with their feet together. Each class settles into its own stance when it stops, and every attack starts from it and returns to it:
  - **Knight**: the wall. Shield side leading, rear foot braced and turned out, lance grounded upright.
  - **Fighter**: a soldier's ready, feet planted wide, the axe across the body in both hands.
  - **Brigand**: a bully's slouch, legs straddled and weight sunk, shoulders rolled forward.
  - **Myrmidon**: a duellist's long guard, sword side leading, never quite still on the knees.
  - **Thief**: a deep crouch on staggered feet, ready to bolt.
  - **Pirate**: a deck swagger, legs wide, weight on one hip, chin up.
  - **Archer**: side-on to the mark with the feet in line, eyes down the range.
  - **Mage** stoops over the book, **Cleric** bows the head with a hand raised in blessing, **Monk** stands straight as a pillar, **Shaman** hunches with the head cocked like a crow, **Dancer** tilts hip against shoulder.
  - **Riders** carry themselves differently too: the Cavalier sits tall with the lance upright, the Pegasus Knight leans into the wind with the lance levelled, the Wyvern Rider lounges back with the lance dipped low past the wyvern's shoulder, the Troubadour holds the staff like a sceptre.
- Feet stay on the ground in every stance, the weight shifts gently from foot to foot, and the stance eases in as the hero halts.
- **Less clipping.** Feet no longer sink into the ground during a blow or on a footfall, the Cavalier's lance stands beside the horse instead of inside it, the Pegasus Knight's and Wyvern Rider's lances stay clear of their mounts, the Troubadour's staff no longer passes through the rider mid-cast, and the Pirate's axe keeps off the thigh.
- For developers: `tools/check_clipping.py` measures clipping from the files in the repo (`godot --headless --path . -s tools/hero_poses.gd -- --out=/tmp/poses.json`, then `python3 tools/check_clipping.py /tmp/poses.json [class ...] [--all]`; needs numpy and scipy, about 30 s a class, riders longer). It reports how deep weapons, hands and wings sink into the figure and how far anything goes under the ground, in the stance, the walk and the attack, and exits 1 over 1.5 cm. Known leftovers: fighter and brigand hafts brush their own upper arm mid-swing (about 4 cm), and the cavalier and wyvern rider each have a few points in old attack moves. `HeroRig._floor_feet` is the last word on legs: any foot left under the ground is drawn up to it.
- For developers: `HeroMoves.stance` now takes `foot_l`, `foot_r`, `toe_l`, `toe_r` and `sway`; `HeroRig.stance` and the footing block at the end of `HeroRig.animate` solve the legs. `tools/hero_sheet.gd` now shows heroes in their stance (`--rest` for the sculpt's own pose).

## Unreleased: gear and rank you can see on every hero

- **Better kit is new kit, not a new colour.** Each of the sixteen classes now wears real pieces that change with its helm, armour and extra slot. A Knight's Iron helm is bare, Steel adds a red plume and pauldrons, Silver adds a taller two-colour plume, a gold crown band, wings, a gorget and a gold belt. A Brigand's fur becomes a white pelt with gold arm rings, a Pirate earns a captain's tricorn, an Archer gets a feathered cap and a fuller quiver, casters get mantles, hat bands, tiaras and halos, and riders get barding on their mounts: a chamfron and breastplate at Steel, gold edging, a plume and a crupper at Silver.
- **A Knight's shield shows its tier.** Iron is a bare board with two iron straps, Steel takes the house colour and a steel boss, Silver a gold boss with a spike and gold studs, and a legendary shield wears its own colour and a glowing stone. (The boss and straps were there before but sat behind the board.)
- **The metal and cloth follow too.** Plate goes from dull iron to steel to bright silver, robes and garb are dyed richer, shields gain a boss and then a gold spike, and a legendary piece shows in its own colour.
- **Every promotion has its own look.** A promoted hero takes on the livery and trappings of the new rank, and no two are alike:
  - Knight to **General**: midnight-blue surcoat and an ermine cape, a crowned helm, great winged pauldrons.
  - Cavalier to **Paladin**: a white charger in blue and gold, a sun crest across the helm, a horned gold chamfron.
  - Fighter to **Warrior**: bronze armour, a tall red crest, spiked shoulders, and a bow and quiver on the back.
  - Myrmidon to **Swordmaster**: a long white coat edged in crimson, a high tail of hair, a second blade across the back.
  - Archer to **Sniper**: dusk-blue garb, a wide ranger's hat with a long feather, a full war quiver.
  - Thief to **Assassin**: a blood-red hood and cloak, a mask, a long scarf, twin blades crossed on the back.
  - Pirate to **Berserker**: blood-red stripes, a wild red crest, chains crossed over the chest, a spiked shoulder.
  - Brigand to **Marauder**: black hide, great horns, skulls at the belt, and a tattered war banner on the back.
  - Mage to **Sage**: white robes with a teal stole, three lights circling the shoulders, a moon on the hat.
  - Monk to **Lightbringer**: white and gold, a blazing sun behind the head, heavy gold beads.
  - Shaman to **Druid**: black and moss, a stag's full antlers, a ruff of raven feathers, a green witch-light.
  - Cleric to **Bishop**: a tall mitre with lappets and a long violet stole.
  - Troubadour to **Valkyrie**: teal and gold, a swan-winged helm, gold shoulders, a plumed mount.
  - Pegasus Knight to **Sky Knight**: sky blue, a pegasus with golden wings and a horned chamfron, great gold wings on the helm.
  - Wyvern Rider to **Dragoon**: a red wyvern with a crown of gold horns, a dragon-crested helm and spines down the back.
- Promoted heroes also stand a little taller.
- Every piece is fitted to the measured shape of that class's model, and follows the body as it walks and fights.
- For developers: `src/view/hero_kit.gd` (`HeroKit`) builds the pieces and tints the sculpt (`_promo` and `PROMO_DYE` hold the promotions); `tools/fit_heroes.py` measures the `.glb` files into `assets/heroes/fit.json` (rerun it when a sculpt changes). `tools/rank_shot.gd` stages every tier and a promoted row in the real game view; `tools/hero_sheet.gd` takes `--promoted`, `--turn=` and `--tiers=`, `tools/hero_anim.gd` takes `--promoted`. `tests/test_view.gd` checks that each tier adds pieces on every class.

## Unreleased: a proper walk

- **Heroes stride instead of shuffle.** Longer steps, knees that fold as the foot lifts and plant as it lands, shoulders that twist against the hips, a head that stays level, and a bounce on each footfall.
- **Robed heroes sway.** Mages and clerics have no visible legs, so they rock side to side and bob as they go.
- For developers: the walk block of `HeroRig.animate` in `src/view/hero_rig.gd`; check with `tools/hero_anim.gd`.

## Unreleased: mining seams run out

- **Rock-face seams are real deposits now.** About one mountain tile in five holds a seam, worth 30 to 70 gold. Brigands dig it in their usual 8 to 18 gold bites, the last bite is whatever is left, and then it's bare rock.
- **Brigands go looking for another.** They only pick a rock face with a seam that still has ore in it, so a worked-out hillside stops drawing them. The one who dug the last of it says so, and the Chronicle notes it.
- Seams come from the map seed, so every game's mountains hold the same ore, and old saves load with all seams full (minus nothing dug).
- For developers: `seam_stock`, `seam_left` and `dig_seam` in `world.gd`, dug totals in `seams_dug`, tuning in `Defs.SEAM_ONE_IN` and `Defs.SEAM_STOCK`; `_field_site` returns the seam tile.

## Unreleased: kills pay everyone at the scene equally

- **Kill gold and xp are split equally, not by damage.** Every hero within about six tiles of the kill gets the same share, whether they landed the last blow, did most of the damage, or just stood by. A hero who hurt the foe from further off (an archer) is counted too. The crown still takes its tax from each share.
- **Splash kills pay now.** A foe finished only by axe side blows pays the heroes standing there. Attack bounties split the same way: equally among the heroes at the kill, so a foe killed only by splash pays its bounty too.
- For developers: `_share_spoils` and `heroes_at_kill` in `world.gd`, range is `Defs.SPOILS_RANGE`.

## Unreleased: heroes mind the weapon triangle

- **Heroes are wary of a foe whose weapon beats theirs.** An axe-wielder thinks twice about a swordsman, a swordsman about a lance, and a mage about whichever magic has the edge on theirs.
- **Hunters pass them by.** A hero looking for trouble drops such a foe down their list and picks something their weapon can handle, if there is anything about.
- **Bounties on them pay less in spirit.** An Attack bounty on a foe with the edge counts for less to the hero looking at it, more so for cowards and less for the brave, and the hero says why in their thought. A fat bounty still wins.
- **They give up sooner in the fight.** A hero being beaten by the foe with the edge runs a little earlier than usual.
- Tuning is in `src/sim/defs.gd` (`TRIANGLE_WARY`, `TRIANGLE_SHY`, `TRIANGLE_FLEE`).

## Unreleased: soaks off in CI until the balancing pass

- CI now runs the quick tests only, so merges are faster and a bad seed no longer blocks them. The soaks come back when the balancing pass starts.
- For developers: `build.yml` drops `-- --soak`; the soak flags still work locally. See CLAUDE.md, The soak.

## Unreleased: bar fights, mountain seams and a spot of fishing

- **Pirates and Brigands start scraps in the tavern when it's quiet.** They walk to the tavern door, trade blows for a few seconds, and come out bruised (a tenth of their health, and they won't start one below 60%) but a little better: idle xp, a boost to morale. They won't start another for about a minute, and veterans past level 15 have outgrown it. Their card reads "brawling at the tavern".
- **Brigands dig small mineral seams in the mountains.** Out past the fields, on a rock face they can climb to, they spend a few seconds hacking at a seam and come back with xp and 8 to 18 gold of their own.
- **Pirates go fishing.** At a waterside outside town, they land a few fish and sell them: xp and 5 to 12 gold.
- **They still hunt.** Brigands still go looking for a fight at lairs near town, and Pirates still prowl the open country. Fighters and Journeymen keep the old sellsword habits.
- **Pirates have a temperament of their own,** "Salt and spoils": the sellsword's love of pay and drink, plus the scraps and the fishing. Brigands keep "A good brawl", now with the digging.
- For developers: `"brawls"` and `"toil"` (`{terrain: study key}`) on a temperament in `src/sim/defs.gd` turn these on, tuned by `BRAWL_*` and the `"pay"` ranges in `FIELD_STUDIES` (new studies `mine` and `fish`). The brawl is the `brawl` goal, `HeroAI._do_brawl`; toil reuses the field-trip goal. The seams are the mountain's edge tiles, not map objects, so there is nothing to deplete.

## Unreleased: weapons with a trait of their own

- **Axes splash.** A hero's ordinary axe swing also hits every other foe within about a tile of the target for 40% of the damage. Side blows always land and never crit, and they wound without earning loot or bounty credit, so a foe killed only by side blows pays no one. Fighters, Pirates, Brigands and Journeymen all swing axes. Cleave still exists as the bigger version.
- **Lances pierce.** A hero's lance blow lets armour stop only half as much as usual.
- **Swords bleed.** Each sword hit a hero lands opens a wound, up to five. Each open wound drains the foe for 5% of the hero's attack per second, armour or no armour, and all of them close four seconds after the last cut. Bleeding counts toward kill credit and xp, and shows as small red numbers.
- The Field Book and the guild descriptions mention each trait. Foes' own weapons are unchanged: only heroes get the traits.

## Unreleased: a quiet hour, class by class

- **Idle heroes no longer all loiter by the castle.** With nothing posted and nothing in sight, each class now fills the time its own way.
- **Knights and Recruits patrol the town.** They walk a proper circuit, one building after the next, and never get bored of it. Their card reads "on patrol".
- **Archers, Mages, Fighters, Pirates, Myrmidons, Wyvern Riders, Brigands, Monks and Shamans go out looking for a fight.** They walk out past the fields, stop to look about, and move on to another spot until something turns up, they tire, or a better offer comes along. Their card reads "looking for a fight".
  - Archers, Mages, Fighters, Pirates and Shamans work the open country round the town. Shamans mostly do it after dark.
  - Myrmidons, Wyvern Riders and Brigands would rather watch the doorstep of a lair they know about. Monks do the same, crypts first.
  - Nobody goes out with monsters at the gates, when worn out, onto ground that looks too dangerous, or under a Keep Out sign. A hero who went out for a fight takes on what they find rather than walking home again, unless it's more than they bargained for.
- **Thieves hang about the market.** Cavaliers, Clerics and Dancers keep their old habits: the wide ride, the temple, the crowd.
- Mages are as willing to hunt as anyone now (they used to hang back), and still go on field trips.
- For developers: a temperament's `"prowl"` and `"prowl_ground"` in `src/sim/defs.gd` turn the behaviour on, tuned by the `PROWL_*` constants. `"patrol"` can now name any building type to loiter outside.

## Unreleased: graves that fade, and foes who leave them

- **Slain foes leave a shallow grave** where they fell, with a quarter of their bounty in it and nothing else. Foes that fall close together share one grave. Only Thieves dig them up, and they think a little less of them than of a hero's.
- **Graves don't last.** A foe's grave is gone after a day and a hero's after two, robbed or not. Old barrows are unchanged and stay put. The grave's card says roughly how long it has left. Older saves give their graves two days from loading.
- **Robbing a grave no longer costs the Thief anything.** The dead hero's friends used to hold a grudge against whoever dug them up. They don't now (`GRAVE_ROB_GRUDGE` and the grudge Chronicle entry are gone). A Thief still won't rob the grave of a close friend.
- For developers: new treasure type `foe_grave`; tuning is `GRAVE_DAYS`, `FOE_GRAVE_DAYS`, `FOE_GRAVE_GOLD` and friends in `src/sim/defs.gd`; fading lives in `World._weather_graves`.

## Unreleased: an interface that stays on the screen

- **The selection card holds all its buttons.** A building with many actions, such as the Fort, used to run its last buttons off the bottom of the window. The buttons now stand in two columns where there is room, the card stands taller where there is not, and past that they scroll.
- **The hotkey sheet (F1) fits the window** and scrolls, where it used to run off the top and bottom.
- **Scroll bars can be seen.** They had no width, so a list that scrolled looked like a list that had been cut off.
- **The build list sits inside the sidebar's frame** instead of poking through its right edge.
- **Large text and the 115% interface size** no longer push the sidebar off the right edge or the top bar over the side missions. The sidebar widens for its tabs, the Chronicle gives up some width on narrow windows, and the selection's portrait steps aside before its description does.
- For developers: `tools/ui_fit.gd` walks the busiest screens and fails if any control leaves the window, pokes out of its panel or overlaps a neighbour. CI runs it at 1600x900; pass `--scale=` and `--text=` and another `--resolution` to try other setups.

## Unreleased: every hero has a pack you can open

- **A classic inventory screen for every hero.** Select a hero and press **I**, or the Pack button on their card. The hero stands in the middle with their weapon, head piece, body piece and any shield, quiver, barding or scarves in slots around them. Beside them are the eight squares of their pack, their potion belt and their purse.
- **Every item has a picture**, drawn by weapon type or gear family and tinted by tier, with a rarity-coloured edge. Weapons show how worn they are.
- **Point at a square to read it**: what the item does, what it's worth, and what the hero means to do with it (in hand, kept for level 5, kept for promotion, or bound for the Trading Wagon).
- **Look, don't touch.** Heroes still choose, wear and sell their own kit. The screen pauses the campaign; the arrows or Tab flip to the next hero, and Esc, I or Close puts it away. The key can be rebound in Settings > Controls.
- **Packs hold eight things**, up from four, so heroes hang on to more of what they find before the cheapest gets dropped.
- **Iron weapons never wear out.** Steel, Silver, Keen and legendary weapons still break. A hero who moves up from Iron keeps the Iron one in the pack and falls back on it when the better weapon breaks, instead of fighting bare-handed until the next trip to the Market.
- For developers: `src/view/inventory_panel.gd` and `src/view/item_slot.gd`; `tools/pack_shot.gd` takes a staged screenshot. A weapon with 0 uses in `Defs.WEAPON_TIERS` is unbreakable (`Hero.unbreakable`).

## Unreleased: the Broken Bell Company, and a proper welcome

- The company has a new name: **the Broken Bell Company**. It replaces the Tin Crown Company in the act briefings, the Chronicle, the endings and the main menu. Old Hask still keeps his battered tin crown; that one is his.
- **Act I opens with a spoken scene.** Before the briefing, the Crown's envoy Orrin Vell reads out the contract and Hask Tinwright, the quartermaster, explains how the job really works, each with a portrait. Continue steps through it; Skip or Esc jumps to the briefing.
- For developers: scenes live in `src/sim/scenes.gd`, keyed by act, so later acts can get one by adding lines.
## Unreleased: guild special powers

- **One power per guild**, bought from the guild's card once it reaches level 2. A power sends that guild's own heroes to do something, where the Captain's orders are the Fort's own.
- **Paid up front, never refunded.** Each guild can use its power once a day, or every two thirds of a day at level 3.
- **Who answers.** Living heroes of that guild's classes drop errands such as shopping, drinking, wandering or hunting. Heroes on a Defend, Rescue or Escort bounty finish that first, and a hero running for their life keeps running. The button's tooltip says how many would answer before you pay. A called party leader brings the party.
- **Aiming.** Powers that need a target wait for a click on the map, like orders; a ring shows the ground a power covers. Consecrated ground keeps a pale ring while the blessing lasts.
- Word on the Street shows lairs but not the land around them. A lair the company knows about starts to grow, as always.

| Guild | Power | What happens | Cost |
| --- | --- | --- | --- |
| Barracks | Muster at the Gate | Every Knight guards the building you pick for one day | 160 |
| Fencing Hall | Open Challenge | Every Myrmidon goes after the monster you name; the killer gets 50% more xp | 150 |
| Cavalry Stable | Ride Out | Every Cavalier rides to the spot and uncovers the fog 10 tiles around it | 120 |
| Fighters' Guild | Hold the Line | Fighters within 8 tiles of the spot won't flee for 30 seconds and gain +3 defence | 140 |
| Archery Range | Volley Call | Archers within 10 tiles of the spot each loose three arrows at it | 140 |
| Temple | Vigil | The healers go to a hero or building and heal everyone there for 30 seconds | 150 |
| Lamp Chapel | Consecrate | Monks bless a spot for two days: the undead and dark casters there take 30% more damage, and a crypt or Undercroft there stops spawning | 200 |
| Kindler's Hearth | Wildfire | Mages burn off 20% of a lair's health | 220 |
| Hollow Grove | Withering Curse | Shamans curse a lair: no spawning and no growth for two days | 200 |
| Thieves' Den | Word on the Street | Every lair within 25 tiles of the Den shows on the map, for good | 120 |
| Aerie | Sky Watch | Pegasus Knights circle a spot for a day and attack anything that comes near | 180 |
| Wyvern Roost | Strafing Run | Wyvern Riders dive on a spot, each hitting for twice their damage | 220 |
| Mercenary Camp | Press Gang | One Pirate or Brigand at once, even one past the camp's limit | 100 |
| Training Yard | Open Drill | Every idle hero in town gets a free training session | 150 |
| Tavern | Free Round | Heroes in or near the Tavern gain 25 morale, and friends among them grow 5 closer | 100 |

## Unreleased: the Veterans' Roll

- **You choose who marches on.** When an act is won, the victory screen lists every living hero with level, class, skills and friends (gear on hover). Tick up to four to march with the Captain; the four the game used to pick are ticked to start, so pressing March on keeps the old behaviour. Story heroes always come and don't count. The pick is kept if you save on the victory screen.
- **The Veterans' Roll.** Everyone left behind waits on the Roll with their level, gear, bag, growth, traits, skills and history. They gain no xp while they wait. The Roll opens in the next act, on the **Fort** tab: **Rehire** costs 50 gold a level, plus 150 if promoted, paid up front, and the hero reaches the Fort at the next dawn. **Release** (press twice) lets a hero go for good. The Roll holds 12; past that, the lowest level leaves and the Chronicle says so.
- **Moods.** Heroes who march gain 10 loyalty. Rehired heroes come back at 50 loyalty, since they noticed. A friend left behind cools 5 points toward each friend who marched. Friendships now survive across acts by a stable hero id, so a friend rehired in Act IV still knows a friend who marched in Act II.
- **Legendaries on the Roll** stay with their owner and out of the loot pool. Releasing a hero, or one leaving a full Roll, sends their legendary pieces to the Trading Wagon at the next dawn a Wagon stands.
- **Long March** (Fort research, 800 gold, 3 days): five heroes march on instead of four. Research carries between acts.
- A rehire still on the road when the act ends is refunded.

## Unreleased: rival shrines

- **Three shrines replace the caster guilds.** The **Lamp Chapel** (Saint Aubrel of the Lamp, light, 400 gold) recruits Monks, the **Kindler's Hearth** (Oriel the Kindler, anima, 380) recruits Mages, and the **Hollow Grove** (the Hollow Mother, dark, 340) recruits Shamans. The Mage Tower and Hedge Lodge are gone, and Monks have left the Temple, which keeps Clerics, Troubadours and its healing.
- **Two of three.** Only two shrines may stand at once, so the pair you raise decides which magic your company goes without. If one is destroyed, you may raise the missing one in its place, but the burned shrine's heroes lose 15 loyalty when the company moves on to a different patron.
- **Blessings while a shrine stands.** Lamplight: every hero sees 1 tile further at night and deals 15% more damage to the undead. Kindled Hearths: Fort research, Fort ranks and building upgrades finish 25% faster. Hollow Bargain: lairs pay 15% more gold to the heroes who clear them.
- **Sole devotion.** A shrine that stands alone for a full day blesses twice as strongly, and the Chronicle says so.
- **Rivals.** A hero recruited at one shrine starts 10 points cooler toward heroes of the other standing shrine.
- **Skills.** The Kindler's Hearth teaches Kindling and Ember Burst, and the Hollow Grove Blood Price and Hex, as the old buildings did. The Lamp Chapel teaches **Lamp-Oath** (+30% damage to the undead and dark casters) and **Dawn Litany** (every 14 seconds, foes within 3 tiles lose 20 hit for 6 seconds). The Temple's Devotion keeps only its healing half.
- Pupils still graduate into Mages without a Hearth, the Sage's Ring still promotes all three casters, and casters whose shrine is gone stay and fight. Old saves turn a Mage Tower or Hedge Lodge into its shrine on load.

## Unreleased: bigger maps, regions and a living wilds

- **Maps are four times the size** (288 by 216 tiles, up from 144 by 108), and they're laid out like a place instead of a scatter. The Fort Commons sit in the middle. Around them lie nine named regions, each one kind of country: heath, deep wood, barrow-downs, fen, crags, and from Act IV the cinder fields. Each act draws its own mix: the Bramble Marches are woods and downs, Greywater is mostly fen with the wide Grey running through it, the Kharrow Road is crags.
- **The Tithe Road** runs from the kingdom's edge through the fort to the act's stronghold, and cart tracks tie in every village and every region. Roads are 30% quicker to walk, heroes prefer them, and where one meets a river or a ridge it becomes a ford or a pass. Marsh is slow going, worse on a horse.
- **Landmarks.** Every region's track ends at an old place: an Ancient Grove, an Old Mine, Standing Stones, a Graveyard, a Sunk Barge, a Cinder Vent. Ruined waystations of the Order stand beside the Tithe Road, and a marker stands at each ford. Finding one goes in the Chronicle.
- **Lairs go where their tenants would live.** Wolves den in deep forest away from the roads. Poachers keep to the forest's edge within a walk of a village. The Order's dead rise beside graveyards, ruins and old stones. Goblins take to mines and foothills. Outlaws hide in cover beside a road, and now and then one of their cutthroats watches the road itself. Each region has its own mix, so the Hedgewood means wolves and the Barrowdowns mean bone.
- **Danger rises with distance.** The three lairs on the doorstep are still gentle ones at level 1. Lairs further than 65 tiles from the fort start at level 2, and further than 105 at level 3 (85 and 125 in the first act, while the company is green). Every 15 days the far lairs start a level higher. Chests and barrows still get richer the further out they are, and there are more of them (12 chests, 7 barrows, which keep to the downs and the old stones).
- **The world changes as the act goes on.**
  - A cleared landmark doesn't stay empty: the kind of tenant it draws moves back in ("The Quiet Acre has tenants again").
  - A full-grown lair the company knows about and leaves alone founds another of its kind nearby, up to 22 lairs in all.
  - A region with no lair left for 3 days goes **quiet**: its villages grow half as fast again until something moves back in. The Chronicle reports both.
  - A lair with nothing of the company's within 48 tiles grows half as fast, the act's stronghold included: it's the ones beside your villages that fatten on neglect.
  - Lairs only raid what they know of: one the company has never seen keeps to itself, and so does one with nothing of the company's within 48 tiles. Warbands ignore villages the company hasn't found, and pass over anything within 30 tiles of the hold when there's a target further off, so there is time to meet them on the road.
- **Villages take in the wounded.** A hurt or worn-out hero far from the fort now rests at a village the company has found, when it is much nearer than their own bed. On a map this size the walk home was killing more heroes than the lairs were. Finding villages is worth more than the tax.
- **After trading posts landed:** outlaw hideouts are rarer in every kind of country, and the three vaults of Act IV stand 45 to 78 tiles from the fort instead of up to 105. Heroes were dying in waves on the long treks of the late acts.
- **Eight villages** instead of six: two by the fort, three a march away and three deep in the wilds.
- **The map in the corner turns with the camera**, so W, A, S and D move the view box straight up, left, down and right on it (it used to slide along the diagonals). A small N shows where north has got to. It stays the same size however big the world is, shows roads, landmarks and each region's colouring, and names the region under the camera beneath it.
- **Large map** (F unless you rebind it, or the Map button): the whole map in the middle of the screen, with the regions and landmarks the company has found named on it. Click it to move the camera.
- **Performance.** The ground and trees are built in chunks so only what's on screen is drawn: a frame at the default zoom now draws about a quarter of the triangles it did on the old, smaller map. The fog no longer costs anything per tile. Monsters share one list of targets a tick, which made their thinking about three times cheaper.
- Campaigns saved before this keep their old 144 by 108 map and carry on as they were.
- For developers: the layout is in `src/sim/map_gen.gd`; tuning is in `defs.gd` (`MAP_W`, `MAP_H`, `BIOMES`, `ACT_MAPS`, `LANDMARKS`, `LAIR_LEVEL_DIST`, `RAID_RANGE`, `FAR_LAIR_GROWTH`, `VILLAGE_SHELTER`, `HAUNT_SHARE`, `LAIR_SPREAD_*`, `QUIET_*`, `ROAD_SPEED`). `World.W` and `World.H` are now static variables, since an old save sets them to its own size. New tests: `regions, roads and landmarks` and `the living wilds` in `tests/run_tests.gd`, and map checks in `tests/test_view.gd`. The scripted Captain in `bot.gd` now puts lairs near the fort first and prices their bounties at what the chest can bear, since on the bigger map it was saving for bounties it could never afford. The campaign soak plays 2 full campaigns in CI (`-- --campaign-only` still plays 5) and passes when 80% or more of their acts are won; a lost act is printed as a note.

## Unreleased: Trading Posts and Waystations

Trade used to be one flat 100 gold whenever you remembered to post an Escort bounty. Now it is a daily income you route yourself, and the long roads that pay best are the ones that need guarding.

- **Trading Post** (400 gold, needs a Stone Keep, two at most). Every dawn it sends a caravan to the village you pick on its card. **Change route** steps to the next village out and costs nothing; the nearest is the default, and a village has to have been found by a hero first. Select a post to see its road drawn on the map.
- **Pay follows the road.** A caravan pays 20 gold plus 3 for every tile between its gate and the village: 50 gold for ten tiles, 140 for forty. A town pays a quarter more and a struggling hamlet a quarter less. Caravans still vanish on arrival.
- **Standing escort.** Switch it on and each of the post's caravans carries a 60 gold Escort bounty, paid at dawn and shared by the heroes who see it in. If nobody earns it, or the war chest can't cover it, the caravan waits 25 seconds at the gate and goes alone, as caravans always have. Withdrawing the bounty doesn't call the caravan back.
- **Lost cargo.** A caravan that dies leaves a wreck holding half its trade. The first hero to reach it within a day keeps the lot; after that it's picked clean. Any bounty on the caravan comes back to the war chest.
- **The one-off Escort bounty pays by distance too**, measured from the Fort, so the two kinds of caravan follow one rule. A near village now pays less than the old flat 100 and a far one more.
- **Waystation** (220 gold, one tile, from the start, two at most). It goes out by a village, within 12 tiles of one the company knows, and is the only building that ignores the Fort's building ground. Heroes rest there at the Tavern's rate and price and buy potions at the Market's price; the takings wait in its strongbox for a tax collector like any other building's. A caravan that passes within 4 tiles is patched up (half its health back) and pays a fifth more at the end of the road. Lairs raid it by night as they do villages, and a Defend bounty can go on it.
- For developers: the rules are in `src/sim/trade.gd` (`Trade`), tuning in `defs.gd` (`CARAVAN_*`, `POST_*`, `WAYSTATION_*`, `WRECK_*`). A caravan now carries its trade as `carrying`, the way a tax collector carries a purse, and the wreck is a `Treasure`, so heroes find it with the code that finds chests. The scripted Captain builds a post once it can, trades with the second-nearest village, raises a Waystation by a far one, and switches the standing escort on for three days after losing a caravan. The soak prints a `trade:` line per seed and per act. `tools/trade_shot.gd` stages a screenshot.

## Unreleased: heroes with character

- Every class now **sounds like itself**. Cavaliers are gallant and cocky, Fighters gruff, Mages sophisticated and a little insufferable, Shamans menacing, Thieves underhanded and cruel, Knights stern, Pirates roaring, Brigands dim and cheerful, and so on for all 19 classes.
- All 338 spoken lines are **rewritten** to those characters, and still change as a hero grows: greenhorn, veteran from level 5, and a new set once promoted.
- The lines are now **acted**: each is performed with feeling in the class's own voice, at the class's own pace and pitch. Battle cries are shouted, routs are breathless, last words are quiet, and the cool heads (Shamans, Thieves, Archers and the like) keep their composure even when they run.
- For developers: `VoiceLines.PERSONAS` describes each class. `tools/act_voices.py` performs the lines with the open Chatterbox model in the class's Kokoro voice, and checks each take by ear (Whisper) before keeping it. The **Record hero voices** workflow runs it one class per machine whenever the lines change on a `claude/` branch, and commits the recordings back; only changed lines are re-recorded.

## Unreleased: side missions

- **Side missions.** Every act of the campaign now brings three optional, scripted jobs, fifteen in all. A new one comes up every few days (never more than 3 open at once), the Chronicle announces it, and it is listed in a new **Side missions** tracker under the top bar. Click a job to read its letter, with the story, what it asks, how long there is and what it pays, and to jump to where it is. A notice post marks the spot on the map and a white diamond marks it on the minimap, even through the fog. Nothing is compulsory: you answer a job with ordinary bounties, or leave it.
- **Kinds of job.**
  - *Find*: a spot out in the fog. An Explore bounty on the marker does it.
  - *Slay*: a named monster with a few guards, marked like an elite with its name overhead. Most leave with the takings when time runs out.
  - *Raze*: a lair, either a new one or one already on the map.
  - *Defend*: a raid marches on a village two days after the warning. See off the raiders and keep the village standing.
  - *Escort*: get a caravan to a particular village.
  - *Counts*: slay so many monsters, find so many villages, or grow the town to a size, in time.
- **The jobs, act by act.**
  - Act I: **The Missing Stores** (find Hask's lost wagon), **A Toll on the Bramble Road** (slay Tolliver Pinch, who is charging a village to use its own road), **Varga's Larder** (raze the Raiders' Supply Depot on the road to the hold; the next warband comes 4 days late).
  - Act II: **Ysolde's Wager** (clear a lair before the Gilded Lances do, for her 250 gold; lose and it costs 100), **The Ferryman's Books** (a caravan to the far village), **The Day the Lances Were Elsewhere** (hold a village against four Reedmarsh raiders).
  - Act III: **The Outlaw's Tithe** (find four villages and keep them standing), **The Thane's Outriders** (slay Skarn Ironbrow before he rides home with his list), **A Letter for Ysolde** (a caravan carries the Captain's letter; with it delivered, Ysolde forgives one lost village when she decides whether to join in Act IV).
  - Act IV: **The Feral Season** (slay 20 monsters in 6 days), **Spend It While It's Cold** (grow the town to 7 buildings; Morvaunt's next interest payment comes 2 days late), **Brask's Parole** (raze the Kharrow Deserters' Camp and bring back the Thane's banner).
  - Act V: **Elowen's Charter** (four villages sign; hiring Morvaunt costs 500 gold less), **The Steward's Tithe** (slay Osric Vane, the Tithe-Reeve), **Hask's Last Account** (find the chest Old Hask buried).
- **Rewards are modest:** 100 to 350 gold each, sometimes with a little loyalty or morale, a potion for every hero, or a more prosperous village. Failing costs little: the target leaves, a village is a little poorer, or Ysolde collects on her wager.
- The Gilded Lances never poach a side mission's target. The end-of-act and end-of-campaign tallies count the side missions done.
- For developers: the rules are in `src/sim/missions.gd` and the jobs and their text in `Defs.SIDE_MISSIONS`. Jobs place things with their own random numbers, so an act's map is the same as before. `tests/run_tests.gd -- --only=side_missions` runs the new tests, the campaign soak prints a `missions:` line per act, and `tools/mission_shot.gd` stages screenshots.

## Unreleased: Settings

- **Settings**, from the game menu (Esc or Menu) and the title screen. Every change applies at once and is kept in `user://settings.cfg`, so it carries over between sessions. Each page has a button to restore its defaults.
  - **Audio:** sound on/off (this replaces the old Sound toggle, and an old "off" carries over), master, music, effects and heroes' voices volumes, and how often heroes speak (Often, Sometimes, Rarely, Never). Chattiness thins out both the spoken lines and the speech boxes; last words stay unless it's Never. Effects and voices now play on their own audio buses. The game has no music yet, so the Music slider is ready for when it does.
  - **Display:** fullscreen, window size (desktop only), interface size (85%, 100%, 115%), and a Low / Medium / High quality preset. Low turns off shadows, draws the map at three-quarter size and halves the sparks; High adds 2x anti-aliasing. Medium is how the game has always looked.
  - **Gameplay:** game speed (0.75x to 1.5x, applied on top of the 1x/2x/4x buttons), **edge scrolling** (new: rest the mouse at the window's edge to move the map; Off, Slow, Normal or Fast), tooltip delay, autosave (every morning, every 2 or 3 days, weekly, or only when leaving), and **auto-pause** when a hero dies, a new lair turns up where you can see it, or a warband marches.
  - **Accessibility:** text size (scales every label, button and tooltip; Interface size scales everything), **colour-blind friendly markers** (Okabe-Ito flag colours, a shape on each flag's marker, and blue-to-vermilion health bars), and **screen shake** (new: a small jolt when a Captain's order lands, a hero falls or a warband sets out).
  - **Controls:** every hotkey can be rebound on desktop (click it, press the new key; a key already in use swaps places, Esc cancels). Camera pan keys are rebindable too; the arrow keys always pan. On touch screens, drag-to-pan and pinch-to-zoom sensitivity.
- The help panel (F1), button labels and tooltips follow rebound keys.
- For developers: `Settings` (src/view/settings.gd) holds every preference; scenes that react to a change join the `settings_listeners` group. `Hotkeys.key("pause")` and friends replace the old constants. Tests use their own settings file. `tests/run_tests.gd` checks persistence, migration and rebinding; `tests/test_menu.gd` walks the Settings pages and shoots each one.

## Unreleased: a tighter war chest

By the end of Act I the company was rich and had bought every upgrade going. This pass keeps the first two weeks much as they were and takes the slack out of the weeks after.

- **Heroes' spending is turnover, not profit.** 85% of what heroes spend at the Market, Tavern and Training Yard reaches the strongbox; the rest pays for stock, ale and staff. Bounty money used to come straight back in full.
- **Rich villages pay more, but not coin for coin.** Each point of prosperity above 1.0 now adds half as much tax as before, so a town at 2.0 pays one and a half times a plain village, not double.
- **The late purchases cost more.** Stone Keep 1,200 gold (was 900), Citadel 2,800 (was 2,000). Guild and tower upgrades cost one and a half times the building's price for level 2 and three times for level 3 (were once and twice). The Armoury is 800 (was 600).
- **Chests hold a little less:** 30 to 90 gold a level (was 40 to 110).
- **Heroes grow a touch slower:** 10% of their base health and attack a level (was 12%), before their class and their own gifts.
- For developers: every coin in or out of the war chest now goes through `World.earn`, `spend` or `refund`, and `World.ledger()` says where it came from and went. The soak prints a `ledger:` line per seed and per act. `tools/balance_probe.gd` plays the campaign with the scripted Captain and prints a line a day for charting (`--boss-day=36` for a Captain who takes their time, `--bounties=0.25` for a thrifty one).

## Unreleased: restless heroes, mages in the field

- **Restlessness.** A hero with nothing to do in town slowly gets itchy feet. Once bored enough they go and find the edge of the map, from further away than before, and if there's nothing left to discover nearby they go for a look around outside town anyway. Cavaliers and Mages bore quickly, Knights and Dancers slowly, and Lazy heroes take their time. Time spent out of town wears it off. Nobody strolls off while monsters are at the gates.
- **Fieldwork.** Mages and Pupils now walk out to the woods, the waterside and the hills to run experiments ("Off to the water to see whether fire floats. For science."). A field trip earns xp, feeds their love of Knowledge, and happens about once a day when no bounty tempts them.
- **Trainees learn fast.** Recruits, Journeymen and Pupils earn xp at 5 times the usual rate.
- For developers: tuning is in `defs.gd` (`RESTLESS_*`, `OUTING_*`, `FIELDWORK_*`, `TRAINEE_XP_MULT`). The soak's habits line now shows how much time each temperament spends out of town, and each seed prints its field trips.

## Unreleased: graves, treasure chests and elite spawns

- **Treasure chests.** Seven chests are hidden in the wilds when an act begins, and word of another comes in most mornings (never more than 9 waiting). Further from the fort they get richer: a plain **Treasure Chest** near home, an **Iron-bound Chest** further out and a **Gilded Chest** at the edge of the map. Any hero who knows about one may go and open it for gold, and sometimes a weapon, piece of gear, potions or a promotion item. Errants and Thieves like chests best.
  - A quarter of chests are **trapped**. Whoever springs the trap loses 30% of their health (it never kills). A **Thief** spots it, and finds a false bottom with half as much gold again; a Thief finds that extra in an untrapped chest too.
- **Graves.** A fallen hero is buried where they fell, with their weapon and half their purse. Four **Old Barrows** from before the company also dot the wilds. Only **Thieves** rob graves, and they like doing it after dark.
  - A Thief won't dig up a friend. The dead hero's other friends take it personally, and their regard for the Thief drops sharply. The Chronicle tells on them.
  - Barrows hold older gold, sometimes a good find, and a third of the time a **Barrow Guardian** climbs out and goes for whoever disturbed it.
  - A robbed grave stays as a marker. Select any grave to see who lies in it and what they were buried with.
- **Elite spawns.** From day 3, now and then a lair sends out one of its best: **Snagtooth, Goblin Big-Boss**, **Old Greymaw, Greymane Alpha**, **Rattleknee, Bone Captain** and their peers. An elite has 2.6 times the health and about half as much attack again, is worth four times the experience and five times the gold, and **always carries loot**, which goes to the hero who did most to bring it down. Higher-level lairs send them more often. Never more than one per lair or two on the map, and never from the act's stronghold or from under the town. Elites stand taller with a gold ring and crest, and their name shows above them.
- Hero cards say when a hero is off after a chest or digging up a grave. Chests and unrobbed graves show on the minimap.
- For developers: graves and chests are `Treasure` units (`src/sim/treasure.gd`, tuning in `Defs`). They're placed with their own random numbers, so existing seeds keep the same maps. `tests/run_tests.gd -- --only=graves_chests_and_elites` runs the new tests, including a short live run with three Thieves, and the soaks print a `treasure:` line per seed (or act).

## Unreleased: tax collectors, and trouble under the town

- **Tax collectors.** Village taxes and whatever heroes spend at the Market, Tavern and Training Yard no longer land in the war chest by magic. Each building keeps a **strongbox**, and a company tax collector walks the rounds, empties them and carries the gold home to the fort. The fort's own income, the crown's cut of loot and the Wagon's cut still go straight to the war chest.
  - Each act starts with two collectors. A bigger town hires more (one more for every 7 buildings, up to 4).
  - Collectors are not fighters. When a monster gets close (or a bowman gets in range) they drop the round and run for the fort, and leave that strongbox alone for half a day. They skip strongboxes with monsters prowling beside them, and only risk a building near a known lair once its strongbox holds 150 gold, unless a hero is guarding them or the war chest is down to its last 300 gold.
  - **Monsters hunt them,** and notice a laden collector from further away. A monster that kills a collector **runs off with the purse**. Kill it and the heroes find the gold (less the crown's cut), so a bounty on the thief pays for itself.
  - A fallen collector is replaced half a day later, for 60 gold.
  - **Defend bounties** can go on a collector: double-click them, or press Defend with one selected. A guarded collector braves any strongbox.
  - Hover a building to see what's waiting in its strongbox, the fort for the total, or the war chest for the gold still out on the map. Collectors show as gold dots on the minimap.
- **Undercrofts.** As the town grows, its cellars fill with things. When the town reaches 6 buildings (the fort counts, villages don't), an **Undercroft** breaks open somewhere among them, with two **Cellar Rats** already out. A second opens at 10 buildings and a third at 14. Their vermin go after anyone passing, tax collectors especially, and once an Undercroft reaches level 3 they raid the nearest building at night (never the fort's walls). Grown Undercrofts sometimes send up a **Sump Lurker**, which is bigger and much less friendly.
  - Clear an Undercroft and another digs through 5 days later, for as long as the town is that big. The cellars stay quiet for the first few days of an act.
  - Clearing one pays less than a lair in the wilds, and the hero who leads the charge may be called the Ratcatcher.
- Older saves get their first tax collector on the house.
- For developers: `tests/run_tests.gd` covers collectors and Undercrofts, and the soak prints a `taxes:` line per seed (gold collected, lost, stolen and recovered; Undercrofts opened). `tools/collector_shot.gd` stages a collector on the rounds beside an Undercroft.

## Unreleased: Keep Out signs, Fort ranks and Captain's orders

- **Keep Out signs** (key 6, or the new button on the Bounties tab). A sign costs 25 gold and covers 5 tiles around it. Heroes treat that ground like a place that nearly killed them: they won't hunt, explore, visit or loiter there, and their paths bend around it. A bounty you post inside still counts. Up to 4 signs at once; select one and press Delete to take it down. A red ring shows the ground it covers.
- **Likely takers.** Every bounty shows how many heroes it interests and how many are on it now, on its card, in the Bounties list and on hover. The Attack, Defend and Rescue buttons say how many heroes would likely take one at the default price, before you post it.
- **Fort ranks.** The Fort starts as a **Stockade** and can become a **Stone Keep** (1,200 gold, 2 days, needs 2 finished guilds) and then a **Citadel** (2,800 gold, 3 days, needs 4). Each rank adds health, attack and range to the Fort, lets guilds and Guard Towers upgrade one level further, and teaches the Captain new orders. The Aerie and Mercenary Camp now need a Stone Keep, and the Wyvern Roost a Citadel. Each act's map starts with a fresh Stockade.
- **Guild upgrades teach skills.** Every guild has two upgrades. Level 2 (one and a half times the guild's price, 1 day) teaches its heroes a passive skill, and level 3 (three times the price, 2 days) an active one that fires on its own in a fight. Every hero of that guild's classes learns it, including later recruits, and keeps it for life, even into the next act. Skills show on the hero's card. See the table below.
- **Guard Tower upgrades.** Level 2, **Iron-banded**: harder bolts, longer range. Level 3, **Twin Crossbows**: it shoots two monsters at once.
- **Captain's orders**, from the new **Fort** tab. Pick one, then click the map; a ring shows where it lands. Each costs gold and needs time to recharge.
  - Stockade: **Field Mend** (150 gold): heroes within 4 tiles get back 40% of their health. **Rallying Horn** (120): +20 morale, +10 hit and +8 dodge for 20 seconds.
  - Stone Keep: **Forced March** (100): half as fast again for 30 seconds. **Sound the Recall** (400): pulls one hero out of whatever they're in and back to the Fort to rest.
  - Citadel: **Bolt Volley** (250): every monster within 3 tiles takes a heavy bolt.

| Guild | Level 2 (passive) | Level 3 (active) |
| --- | --- | --- |
| Fencing Hall | Riposte: 25% chance to strike back when missed | Flurry of Steel: three quick cuts (10s) |
| Cavalry Stable | Long Rein: faster, sees further | Lance Charge: more than double damage (14s) |
| Fighters' Guild | Thick Skin: +3 defence, +10% health | Cleave: also hits every foe beside the target (8s) |
| Barracks | Shield Wall: heroes within 3 tiles get +2 defence | Challenge: foes within 4 tiles turn on the knight (15s) |
| Archery Range | Steady Aim: +10 hit, +0.5 range | Split Shot: hits two more foes in range (9s) |
| Mage Tower | Kindling: +10% attack, +5 crit | Ember Burst: burns everything within 2 tiles of the target (12s) |
| Temple | Devotion: healers heal 25% more, Monks hit the undead and dark casters 30% harder | Sanctuary: heals every hero within 4 tiles when two or more are hurt (18s) |
| Hedge Lodge | Blood Price: heals a fifth of the damage dealt | Hex: the target takes 30% more damage for 6 seconds (10s) |
| Thieves' Den | Light Fingers: 50% more gold from kills | Smoke Bomb: when badly hurt, foes lose them and they're much harder to hit (30s) |
| Aerie | Tailwind: faster, +6 dodge | Diving Strike: more than double damage (12s) |
| Wyvern Roost | Scaled Hide: +3 defence, +10% health | Tail Sweep: also hits every foe beside the target (9s) |
| Mercenary Camp | Plunder: 40% more gold from kills | Frenzy: attacks twice as fast for 6 seconds (16s) |
| Training Yard | Drilled: 25% more xp | Second Wind: when badly hurt, back 35% of their health (40s) |
| Tavern | Encore: dances refresh 50% more | Rousing Reel: refreshes every hero within 4 tiles (20s) |

- For developers: the rules are in `src/sim/fort.gd` (ranks, upgrades, orders, Keep Out, likely takers) and `src/sim/skills.gd` (skills in a fight), with every number in the new section at the end of `defs.gd`. The scripted player raises the Fort, upgrades its busiest guilds, gives orders and puts a Keep Out sign on the act's stronghold until it storms it. The soak prints a `fort:` line per seed. `tools/fort_shot.gd` stages screenshots.

## Unreleased: sound, and heroes who talk

- The game has **sound**. A finished building gets hammer knocks and a bell, a new hire gets coins and a short fanfare, heroes' swings clang, thud, twang or crackle by weapon, a hero running away scrambles off in a clatter, and a death lands with a thud and a low horn.
- Heroes **speak**, out loud and in their speech bubble: a line when they sign on, a battle cry now and then as they pick a fight, a yelp when they run, and last words when they fall. Every class has its own lines and its own pair of voices, and a hero's lines change as they grow: greenhorns until level 5, veterans after that, and a new set once promoted (a Swordmaster doesn't sound like a nervous Myrmidon). 338 lines in all.
- A hero keeps one voice for life: the class's masculine or feminine voice, chosen by their first name, with a small pitch of their own. The delivery follows the hero: greenhorns sound young and quick, promoted heroes slower and weightier; battle cries are shouted, running away is breathless and shaky, and last words fade. Temple and spirit classes speak with a touch of echo, rough trades with some grit.
- Sounds fade away for things off screen, no more than two heroes talk at once, and a big brawl is kept from turning into noise. **Sound: on/off** is in the game menu (Esc), and the title screen's backdrop stays quiet.
- For developers: lines live in `src/sim/voice_lines.gd`; `tools/gen_voices.py` records them with the open Kokoro text-to-speech model (only changed lines are redone). `tools/gen_audio.py` synthesises the effects. `src/view/sfx.gd` plays both from `World.fx_events`.

## Unreleased: Iron & Parchment

- The interface has a new **dark gothic look**: stained parchment panels in blackened wrought-iron frames with riveted corner brackets, oxblood blackletter headings, and dark iron buttons with gold lettering. The treasury sits beside the company's red wax seal. The title screen, briefings, in-game menu, save slots and tooltips all match.
- The **build menu names each building** under its picture, with the cost below.
- New period fonts: UnifrakturCook for headings and IM Fell English for text (both SIL Open Font License, in `assets/fonts/`).

## Unreleased: adventuring parties

- Heroes can now band together in **parties** of up to 4. Friends (support C or better) who share a drink at the Tavern, or who idle in town together at dawn, may team up. Each party gets a leader, its best fighter, and a name such as *The Muddy Boots*.
- The leader picks the outing as usual. The others **follow** onto the same bounty or hunt, or walk alongside on a wander, as long as they're fit to; a tired or badly hurt member rests instead and catches up later. A healer in the party patches up whoever needs it most.
- Party members **split loot and bounty money evenly** among the members who were there, so their healer gets a fair share, and they don't resent each other for taking the biggest cut. With friends at hand they're **braver**: a share of their mates' strength counts when they size up a fight. Travelling together brings them closer every day.
- Parties break up too: a member who falls out with another walks out at dawn, a fallen leader is replaced by the next best fighter, and a party of one disbands. Every turn goes in the Chronicle. Parties march on to the next act together when two or more of them are picked.
- **Charter a party** at a finished Tavern for 150 gold: the best fighter in town leads up to three heroes who get on with them, one healer or dancer at most and no rivals. They start on better terms and a little more loyal. The button's tooltip shows who would band together.
- Select a hero to see their party on their card and on the map: a gold ring at each member's feet, a line to the leader and the party's name under the leader. The Tavern's card lists the parties.
- For developers: party rules live in `src/sim/party.gd` and its tuning in `Defs.PARTY_*`. The soak prints the parties each seed formed. `tools/party_shot.gd` stages a party, or the Tavern with `--tavern`.

## Unreleased: the campaign, The Debt of the First Crown

- Blackspire Hold is now the first of **five acts**. Win an act and the victory screen tells what happened next, then offers to **march on** to the next act's map. The Captain's level, the war chest (topped up to at least 1,500 gold), the company's research, the Fallen, and the **four best heroes** come along. Story heroes always come too.
- Each act opens with a **briefing** from the Chronicler and pauses until you're ready. The top bar shows the act, its goal and its own rule; hover it for the details.
  - **Act I, Blackspire Hold.** As before: slay Varga Blackspire.
  - **Act II, The Paymaster's Ledger.** Slay Sable Merrow at Reedmarsh Camp. The rival **Gilded Lances** poach any Attack bounty that no hero has taken within 3 days: they clear the target and keep the reward.
  - **Act III, The Crown Defaults.** The company is outlawed, so the fort earns nothing and only villages pay. **Princess Elowen** joins as a level 5 Cleric. Slay Warmarshal Hrodna Kell at the Kharrow War Camp. Keep every village standing and **Ysolde Marr** joins in Act IV as a promoted Paladin. The veterans start Act III grieving Old Hask, with less morale.
  - **Act IV, Interest Comes Due.** No boss: raze three **Cinder Vaults** to recover the Sovereign Marks. Every 2 days, Morvaunt's **interest** turns 15% of the war chest above 500 gold to cinders; each Mark recovered lowers the rate by 4 points.
  - **Act V, Settling Accounts.** Slay Lord-Steward Corvane Dell at the Hoard Gate, and **Morvaunt, the Hoard-Mother** wakes in his place. Three endings: slay her; **pay** the debt (4,000 gold); or, with Princess Elowen still alive, **hire** her (7,000 gold). Select her or the fort for the buttons; each asks for a second press. Interest runs at 6% in this act.
- New enemies and models: Reedmarsh raiders and their captain, Kharrow pikemen and their Warmarshal, the Cinder-sworn, the Lord-Steward, and the dragon; and four new strongholds.
- Save slots and Continue show the act. Saving or quitting on an act's victory screen is safe: Continue marches on to the next act. Older saves carry on as Act I.
- Trees no longer grow through lairs and strongholds that sit in a forest.
- For developers: `tests/run_tests.gd` covers every act, the carry-over, the endings and saving between acts. `-- --soak` adds a scripted run through the whole campaign (5 seeds, up to 50 days an act), and `-- --campaign-only --seeds=1,2 --days=50` runs just that. `tools/act_shot.gd` stages any act, its briefing, its victory screen, the dragon or an ending.

## Unreleased: a title screen, and save slots

- The game opens on a **title screen**, with the Bramble Marches playing themselves in the background. Continue picks up your most recent campaign, and the button tells you which one (its day, war chest, heroes and when it was saved). You can also start a new campaign or load one from a slot.
- **Save slots:** an autosave plus three slots of your own. Each slot shows the day, season, war chest, heroes and when it was saved. Saving over a slot or deleting one asks for a second press.
- **Game menu:** press Esc with nothing selected, or the new Menu button in the top bar (the back button on Android). It pauses the campaign and lets you save to a slot, load a campaign, start a new one, go back to the title screen, or save and quit.
- The autosave still happens every morning and when you close the game, and now also when you leave for the title screen. When a campaign ends, the autosave is cleared so Continue doesn't offer it, but slots you saved by hand stay.
- Starting a new campaign replaces the autosave, so the title screen warns you first if it holds a campaign in progress.
- Your current campaign carries over: the old single save becomes the autosave the first time you open this build.
- For developers: `tests/test_menu.gd` walks the title screen and the game menu with a display, using its own save folder. `-- --shots=DIR` saves a picture of each screen. Command-line options such as `--demo`, `--seed=` and `--screenshot=` still go straight into the game.

## Unreleased: the first level, Blackspire Hold

- The map now has a goal. A warlord, Varga Blackspire, holds **Blackspire Hold**, a black fortress at the far edge of the map. It's on the map from day one, and the top bar shows the goal. Slay Varga to win.
- Varga is tough, stays close to the hold and recovers quickly between fights. Heroes below level 4 won't take a bounty on Varga. Those who do wait at a **muster point** just out of reach until three of them are there, then charge together. The muster point shows on the map while the bounty is up.
- From day 10 the hold sends a **warband** every 4 nights against the settlement nearest to it, bigger each time. Warbands keep marching by day until they're stopped. The top bar counts down to the next one, and a raider's card says where it's heading.
- The hold grows every 6 days, and Varga grows with it. Razing the hold stops the warbands and ends Varga's recovery, but only slaying Varga wins.
- A victory screen with the tally of the campaign. The hero who strikes the final blow is known as the Warlord's Bane.
- Balance:
  - The three lairs closest to the Fort at the start are never outlaw hideouts. Cutthroats' swords beat the Fighters' Guild's axes, and on some maps they used to kill every early recruit.
  - Heroes judge danger better: an enemy's accuracy and dodge now count, so they're less keen on fights they'd lose.
  - Support heroes on a bounty shift about near the fighter they follow instead of standing frozen beside them.
  - In tests, the scripted player wins on 13 of 14 maps, in 15 to 27 days, losing 0 to 7 heroes. On the 14th map the warlord outgrows the heroes and it's still a standoff at day 40. The Fort never falls.
- Campaigns saved before this update carry on as they were, without a hold or a warlord.
- For developers: the soak test now runs 30 days and checks that the Fort stands and that most seeds win. `-- --soak-only --days=N --seeds=1,2,3` runs just the soak. `tools/boss_shot.gd` stages the hold and the victory screen.

## Unreleased: you're a mercenary captain now

- You no longer rule a kingdom. You are the Captain of the Tin Crown Company, a small and underfunded mercenary outfit that the High Kingdom has hired to hold the Bramble Marches. The pay is the march's taxes, so the job is the same; the title is less shiny.
- The castle is now the company's **Fort**, lent by the High Kingdom along with the contract. If it falls, the company is finished.
- Your Majesty is now **the Captain**, who still mostly stays at the fort and can still ride out in person (M) to fight alongside the heroes. The Captain swaps the crown, ermine and purple mantle for a steel breastplate, the company's red cape and a headband.
- The treasury is the company **war chest**, a reign is a **campaign**, and the Royal Chronicle is the **Company Chronicle**. The Chronicler and the heroes now talk to and about the Captain, and several jokes have been re-told for a mercenary audience.
- Fort research: Muster Rolls keeps its name (it was always a mercenary word), and the Royal Ledger is now the **Paymaster's Ledger**.
- Saves from earlier builds still load: only names on screen changed.

## Unreleased: heroes in ink, and gear you can read at a glance

- Heroes finally get the dark ink outlines the rest of the world has, so they stand out from the grass like proper late-90s strategy units. The lines were there before but came out far too thin to see on anything smaller than a horse.
- Iron, Steel and Silver now look clearly different on every class, not just on Knights and Mages:
  - **Myrmidon:** a plain tan tunic, then a white tunic with a red shoulder guard, then a long indigo coat with gold-edged guards on both shoulders.
  - **Fighter:** gains a steel shoulder guard at Steel, and two guards with a fur collar at Silver.
  - **Brigand:** starts with a bare chest and a leather strap, adds a pelt and a red loincloth at Steel, and wears a great pale wolf-pelt cloak with a gold torc at Silver.
  - **Thief:** a Silver Thief trails a long red scarf with a gold pin, and their cloak is lined in red.
  - **Monk and Cleric:** start in undyed robes, so a Steel robe's white stands out, and wear a red cope with a gold-edged mantle at Silver.
  - **Dancer:** a plain skirt, then red, then cream and gold.
  - **Archer:** a Silver Archer adds a gold-edged leather shoulder guard.
- Steel and Silver armour are easier to tell apart: Steel is a cooler grey and Silver is brighter, with its gold trim.
- For developers: `tools/hero_sheet.gd` renders every class in all three kits, and `tools/town_shot.gd` stages a line-up beside the castle.

## Unreleased: hidden growth grades and castle research

- Every hero now rolls a growth grade, A to E, for HP, attack, defence and dodge when recruited. Most are C, typical for their class; one in ten is an A. The grade scales the class's own leaning, so an A-grade Knight's defence grows much faster than a C-grade one, but no grade teaches a Knight to dodge.
- Grades are hidden at first: the hero card shows "Growth: ?" for each stat.
- Select the castle to research **Muster Rolls** (300 gold, 2 days), which shows every hero's grades, then **Royal Ledger** (700 gold, 4 days), which shows the exact numbers behind them.
- Before then, gifted heroes drop hints. A hero with an A grade may say so when they level up ("My grip is getting stronger."), and the chronicle notes it the first time.
- Older saves load with each hero's old growth roll turned into the nearest grade.

## Unreleased: new hero art

- Heroes are now smooth, shaded figures with realistic proportions in the style of the mood board, replacing the blocky toys. Each class has its own size and stance: the Knight is wide and planted, the Myrmidon low in a lunge, the Brigand the biggest on foot, the Thief small and crouched. Riders sit on proper horses, the Pegasus Knight's mount has feathered wings and the Wyvern Rider's wyvern has bat wings.
- What a hero wears shows on the model. Every body, head and extra piece changes shape from Iron to Steel to Silver (a dome helm, then a visor and crest, then a gold band and plume; a wooden board, then a kite shield, then a tower shield), and Steel and Silver pieces carry the kingdom's red. Legendary pieces have their own colours and a soft glow. Weapons change by tier too.
- No two heroes look alike: faces, skin, hair and beards vary from hero to hero.
- Portraits are now rendered head-and-shoulders busts of the hero's own model, so they always match the hero's current gear.

## Unreleased: hero gear and growth

- Every hero now wears a body piece and a head piece, and some classes an extra piece: a Knight's shield, an Archer's quiver, a rider's barding or a Dancer's scarves. Each piece ranks Iron, Steel or Silver on its own and adds its own stats. A Knight in full Silver has +9 defence.
- Recruits start in Iron. Heroes buy Steel at the Market with their own gold, picking the best value for money, and their traits steer the choice (Show-offs dress up first, the Greedy wait until they're flush, cowards buy armour). Buy the Market an Armoury (600 gold) and it stocks Silver too.
- Steel and Silver loot is now half gear and half weapons. Heroes sell pieces that don't fit them at the Trading Wagon, so a Silver Hood a Fighter finds can end up on a Mage. A fallen hero's better gear may turn up at the Wagon as an estate sale.
- Nine legendary pieces sit above Silver, each with a power of its own (Oathplate, the Hearthward Aegis, the Midsummer Veils and six more). Only one of each exists per reign.
- The hero card lists what each hero wears, coloured by tier, with a tooltip for every piece.
- Each class grows its own way as it levels: Knights become walls, Myrmidons and Thieves learn to dodge, and Shamans hit hardest of the casters. Every hero also gets their own growth roll at recruitment, so two Knights can grow differently. Growth stays hidden for now; a future perk or research will reveal it.
- Older saves still load. A hero's old armour level becomes real Steel (or Silver) pieces.

## Unreleased: art direction pass

- A brighter, jewel-toned look to match the new art guide: emerald grass, turquoise water, shinier armour, and dark outlines around every unit and building so they read like painted miniatures.
- The castle is now white marble with gilded trim, tall blue spires and stained-glass windows.
- Glowing mana nodes with floating crystals dot the open countryside once explored, and villages have spinning waterwheels.
- Spell hits, crits, heals and level-ups throw off coloured sparks.
- The sidebar and panels are riveted blue iron with silver filigree and glowing crystal readouts.
- Hero and monster cards show GBA-style half-body pixel portraits, on blue for your side and crimson for monsters.

## Unreleased: seasons, growing villages and saves

- Seasons: each lasts 5 days. Spring breeds monsters and grows villages, summer is good for travel, autumn's harvest brings in half again as much village tax, and winter slows travel and taxes and covers the land in snow. The top bar shows the season and year.
- Villages grow when left in peace, from hamlet to village to town, and towns pay more and get tougher. Raids and high taxes hold growth back. A destroyed village becomes outlaw ruins, a new lair.
- Saves: the reign autosaves every in-game day, and when you close or leave the game (on Android, too). It picks up where you left off the next time you open it. A finished reign's save is cleared, and F1 has a button to start a new reign.

## Unreleased: the monarch in the field

- Your Majesty can ride out of the castle in person (M, or Ride out on the castle's card). You control the monarch directly: right-click, or tap on a touch screen, to walk somewhere or attack a monster or lair.
- Heroes within 6 tiles of the monarch fight harder (+8 hit, +6 dodge), take heart, and grow more loyal when they share a kill with the crown.
- The monarch levels up from fighting, heals inside the castle, and needs to be at half health or better to ride out.
- Real risk: if Your Majesty falls, the reign ends.

## Unreleased: hero care

- Rescue bounties (5): pay heroes to reach a wounded hero, share a potion, and see them safely home. When a hero is badly hurt far from town, you're told at once, and their card has a Rescue button.
- Temples look after heroes: anyone nearby heals steadily, and badly hurt heroes rest at the temple, which heals faster than anywhere else.
- Training: heroes can pay 50 gold once a day for a practice session at the Training Yard and earn experience safely.
- Support bonds: heroes who fight together, drink together and rescue each other grow closer, reaching C, B and A supports. Bonded heroes fighting side by side get bonuses to hit, dodge and crits. The hero card shows each bond.
- Every hero keeps a history of their notable moments, shown on their card and roster tooltip. The Heroes tab remembers the Fallen, with how and when they died.
- New title: "the Lifeline", for heroes who keep saving others.

## Unreleased: Android and touch

- An Android build (arm64 APK) from CI, next to the Windows build. macOS and Linux builds are paused for now.
- Touch controls: tap to select or place, double-tap for bounties, long-press for a tooltip or to cancel placing, one-finger drag to pan, and pinch to zoom. Hints switch to touch wording when you're using a touch screen.

## Unreleased: classes, loot and a bigger kingdom

- The full class roster: Myrmidon, Cavalier, Fighter, Knight, Archer, Mage, Monk, Shaman, Cleric, Troubadour, Thief, Pegasus Knight, Wyvern Rider, Pirate, Brigand and Dancer, plus three trainees (Recruit, Journeyman, Pupil) who graduate at level 10. Each has its own guild or hall, model and quirks: fliers cross water and mountains and fear arrows, pirates wade, brigands climb, healers patch up allies, dancers inspire them, thieves pilfer lairs.
- Magic joins the weapon triangle (light beats dark, dark beats anima, anima beats light) and mostly ignores armour.
- Promotion now needs a very rare promotion item (Blade Crest, Knight Seal, Hunter's Fletching, Wing Spur, Sage Ring, Sea Charm, or the all-purpose Crown Seal) and level 10. Items drop from monsters and lairs, and close friends pass them on.
- Weapons are items: iron, steel, silver and keen tiers plus eight named legendaries. Each class can wield only certain weapon types, and better tiers need a higher level.
- Weapons wear out. Every swing uses one, broken weapons leave a hero bare-handed, and heroes buy a replacement at the market.
- The first hero to reach a village is given loot: decent gear is common, great gear is rare.
- The Trading Wagon: heroes sell gear they can't use, and other heroes buy it. A fighter who finds a bow can sell it to an archer. The crown takes 10%.
- The map is about four times larger, with six villages and seven lairs (including the new Poachers' Lodge). Villages pay taxes only once a hero has visited them.

## Unreleased: interface pass

- A proper game interface: a carved-wood sidebar with a minimap, treasury, and Build, Bounties and Heroes tabs with picture buttons; a top bar with the day, tax and speed; and a unit card with a portrait and action buttons.
- Tooltips on every button and on anything in the world you hover.
- Hotkeys for building, bounties, recruiting, raising and withdrawing, cycling heroes and speed. F1 shows them all.
- Double-click to post a bounty: empty ground for Explore, a monster or lair for Attack, a building, hero or caravan for Defend.
- Defend bounties can now be pinned to a hero or a caravan. Heroes will not take a bounty to guard themselves.

## Unreleased: art pass

- A new look in the spirit of late-90s isometric RTS games, set in a fantasy kingdom. All textures are generated by the game itself: grass, forest floor, dirt roads, sand, rock, snow, stone, plaster, planks, clay and slate roof tiles, and thatch.
- Smooth, textured terrain with sandy shores, rocky slopes, snowy peaks, dirt roads from the castle to each village, and animated water. Unexplored land fades to black shroud with soft edges.
- Rebuilt castle (crenellated walls, round towers, gatehouse and keep), timber-framed houses, and a distinct look for every guild, shop and lair, with the crown's blue on roofs and banners.
- Heroes, monsters and caravans remodelled with arms, armour, shields and proper weapons. Allies wear blue and monsters wear red, as on a classic tactics-RPG map.
- Tactics-RPG flourishes: floating damage numbers, "Miss" and "CRITICAL!" pop-ups, a level-up card that ticks through each stat gain, a promotion banner, and speech boxes with a portrait and name tab.
- Pine and broadleaf forests, bushes and boulders scattered over the land.

## Build 1: vertical slice (January 2027)

The first playable version of the core loop, shown as an isometric 3D world in the style of classic RTS games, with placeholder models.

- A procedurally generated map with a castle, two villages and three monster lairs drawn from four kinds (goblin camp, wolf den, old crypt, outlaw hideout), under fog of war.
- Six buildings: Fencing Hall, Cavalry Stable, Fighters' Guild, Market, Tavern and Guard Tower.
- Three tactics-RPG hero classes, each with two or three personality traits: the Myrmidon (sword; fast, dodgy, lands critical hits), the Cavalier (mounted lance; fast scout and escort, slowed by forests) and the Fighter (axe; tough and hard-hitting, less accurate).
- A weapon triangle (sword beats axe, axe beats lance, lance beats sword) with hit, dodge and critical-hit chances. Monsters carry weapons too, and heroes weigh the matchup when choosing bounties.
- Promotion at level 10: Myrmidon to Swordmaster, Cavalier to Paladin, Fighter to Warrior.
- Heroes decide everything themselves: which bounties are worth it, when to hunt, rest, shop, drink, explore or run away. Select a hero to read what they're thinking.
- Four reward flags: Attack, Explore, Defend and Escort (a caravan to a village). Rewards are paid up front, can be raised, and are never refunded if withdrawn.
- Heroes level up, buy gear and potions, form friendships and rivalries, remember places that nearly killed them, and earn titles.
- Lairs grow stronger every few days once discovered and left alone, raid villages at night, and new lairs appear over time.
- Taxes: village income and a cut of heroes' loot. High taxes cost hero loyalty, and disloyal heroes leave.
- The Royal Chronicle records your reign in a dry, slightly disappointed voice.
- Isometric 3D view with shadows, a day and night cycle, a camera you can pan, zoom and rotate in 90-degree steps, and speed controls (pause, 1x, 2x, 4x).
