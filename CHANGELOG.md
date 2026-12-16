# Changelog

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
