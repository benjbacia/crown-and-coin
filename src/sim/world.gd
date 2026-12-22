class_name World
extends RefCounted
## The whole simulation. Has no rendering code, so it can run headless and fast-forward in tests.
## Positions are in tiles (floats). Call tick(dt) with small steps (0.1s works well).

signal logged(text: String)

## The map's size in tiles. New campaigns use Defs.MAP_W by MAP_H; a save from before the maps
## grew keeps the size it was made at (see SaveGame), which is why these aren't constants.
static var W: int = Defs.MAP_W
static var H: int = Defs.MAP_H
const STEP := 0.1

var rng := RandomNumberGenerator.new()
var seed_value: int = 0
var time: float = 0.0
var gold: int = Defs.START_GOLD
var tax_rate: float = Defs.DEFAULT_TAX
var terrain := PackedByteArray()
var explored := PackedByteArray()
var explored_count: int = 0             # tiles explored so far, kept up by reveal()
var map_w: int = Defs.MAP_W             # this world's own size; W and H follow it
var map_h: int = Defs.MAP_H
var region := PackedByteArray()         # per tile: index into regions (see MapGen)
var regions: Array = []                 # [{id, biome, name, centre, found, quiet_days, quiet}]
var landmarks: Array = []               # [{kind, name, pos, region, found}] (Defs.LANDMARKS)
var road_pts := PackedVector2Array()    # every few road tiles, for "how far is the road"; rebuilt on demand
var _laying: bool = false               # setup only: the roads aren't down yet
var astar := AStarGrid2D.new()
var units: Dictionary = {}       # id -> Unit
var flags: Dictionary = {}       # id -> RewardFlag
var building_tiles: Dictionary = {}  # Vector2i -> building id
var next_id: int = 1
var castle_id: int = 0
var log_entries: Array = []      # [{day:int, text:String}]
var game_over: bool = false
var last_day: int = 0
var fog_timer: float = 0.0
var was_night: bool = true
var announced_pairs: Dictionary = {}
var fallen: Array = []           # heroes who died: [{name, class, type, level, day, killer, kills, history}]
var monarch_id: int = 0
var game_over_reason: String = ""
var research_done: Array[String] = []   # finished Castle research keys (Defs.RESEARCH)
var research_current: String = ""        # the research under way, "" for none
var research_left: float = 0.0           # days until it finishes
var fort_rank: int = 1                   # Defs.FORT_RANKS: 1 Stockade, 2 Stone Keep, 3 Citadel (see Fort)
var rank_left: float = 0.0               # days until the next rank is built, 0 for none under way
var order_ready: Dictionary = {}         # Captain's order key -> world time it can be given again
var takers_timer: float = 0.0
## Rival shrines (see Shrines): the shrine standing alone and since when, whether its doubled
## blessing has been announced, and shrines that burned and haven't been replaced.
var shrine_alone_type: String = ""
var shrine_alone_since: float = 0.0
var shrine_devoted: bool = false
var shrines_burned: Array[String] = []
var consecrated: Array = []              # ground blessed by the Lamp Chapel's power: [{pos, until}] (see Powers)
var hold_id: int = 0                     # the act's stronghold (Blackspire Hold in the first act)
var boss_id: int = 0                     # the boss who holds it; slay them to win the act
var victory: bool = false                # the act is won (see campaign_won for the whole campaign)
## The campaign (Defs.ACTS): which act this map is, and what carries from one act to the next.
var act: int = 1
var vault_ids: Array[int] = []           # "marks" acts: the Cinder Vaults still standing
var marks_recovered: int = 0
var marks_total: int = 0
var gate_pos: Vector2 = Vector2(-1, -1)  # where the act's boss stands guard; the dragon wakes here
var dragon_awake: bool = false
var ending: String = ""                  # how the campaign ended: "slay", "pay" or "hire" (Defs.ENDINGS)
var story: Dictionary = {}               # campaign flags carried between acts, e.g. {"ysolde": true}
var campaign: Dictionary = {}            # totals from the acts already won: days and the main stats
var last_interest_day: int = 1
var missions: Array = []                 # side missions offered this act (see Missions)
var briefed: bool = false                # the act's briefing has been read
var next_warband_day: int = Defs.WARBAND_START_DAY
var next_collector_time: float = 0.0     # when a fallen collector's replacement can be hired
var next_undercroft_day: int = Defs.UNDERCROFT_FIRST_DAY
var parties: Dictionary = {}             # adventuring parties: id -> party dict (see Party)
var next_party_id: int = 1
var muster_tile: Vector2i = Vector2i(-1, -1)  # where heroes gather before charging the warlord
## The Veterans' Roll: heroes left behind at the end of an earlier act, waiting to be rehired.
## Each entry: {uid, name, class, level, promoted, left_act, coming, bonds: {uid: relation}, data: saved hero}.
var roll: Array = []
var next_uid: int = 1                    # the next stable hero id (Hero.uid), carried from act to act
## The Captain's pick of who marches on once the act is won (hero ids). Until the Captain changes
## it, march_picked is false and the default pick (veterans_of) stands.
var march_pick: Array[int] = []
var march_picked: bool = false
## Legendary pieces from heroes released from the Roll, waiting for this act's Trading Wagon.
var wagon_pending: Array[String] = []
## Gold already dug from each mineral seam: "x,y" of the mountain tile -> gold. Whether a mountain
## tile holds a seam, and how rich it is, comes from the map seed (see `seam_stock`), so nothing else is saved.
var seams_dug: Dictionary = {}
## The living wilds (see Wildlife): scenery that moves. Saved separately from the units.
var critters: Array[Critter] = []
var critter_seq: int = 0
var wildlife_seeded: bool = false
var last_brawl_news: int = -99   # the day the Chronicle last mentioned monsters brawling
var wild_rng := RandomNumberGenerator.new()   # its own dice for roaming and brawling monsters, so the game's own rolls don't shift
var critter_rng := RandomNumberGenerator.new()   # and the creatures' own, so they can't change what the monsters do
var _wild_acc: float = 0.0
## The town's mood and people (see TownLife). The spirit and the festival and gloom timers are saved;
## the townsfolk themselves are show, not saved, and turn out again after a load.
var town_spirit: float = Defs.TOWN_SPIRIT_START
var town_festival_until: float = 0.0
var town_gloom_until: float = 0.0
var town_life_on: bool = true
var folk: Array = []                     # Townsman
var folk_rng := RandomNumberGenerator.new()   # their own dice, so they never shift the campaign's
var folk_ready: bool = false
var folk_clock: float = 0.0
var folk_next_id: int = 0
var folk_away: Dictionary = {}           # hero id -> true while out beyond the fort's neighbourhood
var folk_frightened: int = 0             # monsters at the town's doors
var folk_cheer_ready: float = 0.0
var folk_chronicle_ready: float = 0.0
var stats := {
	"monster_kills": 0, "hero_deaths": 0, "lairs_cleared": 0, "bounties_paid": 0, "gold_paid": 0,
	"recruits": 0, "desertions": 0, "buildings_lost": 0, "flags_placed": 0, "hero_spending": 0,
	"rare_finds": 0, "villages_visited": 0, "trades": 0, "promotions": 0, "heals": 0, "weapons_broken": 0,
	"gear_bought": 0, "gear_spending": 0, "gear_found": 0,
}

# ---------------------------------------------------------------- setup

func setup(p_seed: int, p_act := 1) -> void:
	seed_value = p_seed
	rng.seed = p_seed
	wild_rng.seed = hash([p_seed, "wildlife"])
	critter_rng.seed = hash([p_seed, "critters"])
	act = clampi(p_act, 1, Defs.ACTS.size())
	W = Defs.MAP_W
	H = Defs.MAP_H
	map_w = W
	map_h = H
	MapGen.build(self)
	# Until the roads are down nothing is cut off for good: they go through water and rock to
	# reach every village and the stronghold, so those can stand wherever the ground is fit.
	_laying = true
	explored.resize(W * H)
	explored.fill(0)
	explored_count = 0
	var c := Vector2i(W / 2 - 1, H / 2 - 1)
	var castle := add_building("castle", c, true)
	castle_id = castle.id
	_make_monarch()
	var names := Names.VILLAGES.duplicate()
	# Two villages close to home, three a march away, the rest deep in the wilds waiting to be found.
	for i in Defs.START_VILLAGES:
		var band := [9.0, 14.0] if i < 2 else ([26.0, 48.0] if i < 5 else [58.0, 104.0])
		var spot := find_spot(castle.pos, band[0], band[1], 2)
		for attempt in 12:
			if i < 2 or not buildings_of("village").any(func(o): return o.pos.distance_to(Vector2(spot)) < 24.0):
				break
			spot = find_spot(castle.pos, band[0], band[1], 2)
		var v := add_building("village", spot, true)
		v.display_name = names.pop_at(rng.randi() % names.size()) if not names.is_empty() else "Hamlet %d" % (i + 1)
	if act_data()["goal"] == "marks":
		_place_vaults()
	else:
		_place_hold()
	MapGen.carve_roads(self)
	_laying = false
	_build_astar()
	# Three lairs on the doorstep, each whichever of the gentler kinds suits its ground.
	var base_angle := rng.randf() * TAU
	var starters: Array = Defs.STARTER_LAIRS.duplicate()
	for i in Defs.START_LAIRS:
		var spot := find_spot(castle.pos, 18.0, 27.0, 2, base_angle + i * TAU / 3.0)
		var lt: String = starters[0]
		var best := -INF
		for k: String in starters:
			var fit := MapGen.habitat(self, k, spot) + rng.randf() * 1.5
			if fit > best:
				best = fit
				lt = k
		starters.erase(lt)
		add_lair(lt, spot)
	# Beyond the commons every region has its own trouble: one lair in each of the near regions, two in the far ones.
	for reg: Dictionary in regions:
		var rid: int = reg["id"]
		if rid == 0:
			continue
		for k in (1 if rid <= MapGen.INNER else 2):
			_settle(rid)
	# The stronghold and the vaults had to stand before the roads; list them after the ordinary lairs.
	for id: int in [hold_id] + vault_ids:
		if units.has(id):
			var goal: Unit = units[id]
			units.erase(id)
			units[id] = goal
	_place_treasures()
	reveal(castle.pos, 10.0)
	for i in Defs.COLLECTORS_START:
		_hire_collector()
	last_day = 1
	if act == 1:
		chronicle("reign_begins", {})
	else:
		chronicle("act_begins", {"act": act, "title": act_data()["title"], "place": act_data()["place"]})
	var hold := get_unit(hold_id)
	if hold != null:
		reveal(hold.pos, 5.0)
		chronicle("hold_sighted", {"lair": hold.display_name, "boss": boss().display_name if boss() != null else "the warlord"})
	for vid in vault_ids:
		reveal(get_unit(vid).pos, 5.0)
	# Whatever old place stands in plain sight of the act's goal is on the map already; no news in that.
	for l: Dictionary in landmarks:
		l["found"] = is_explored(Vector2i(l["pos"]))
	if not vault_ids.is_empty():
		chronicle("vaults_sighted", {"count": vault_ids.size()})
	for j: Dictionary in act_data().get("joins", []):
		if j.has("needs") and not bool(story.get(j["needs"], false)):
			continue
		add_story_hero(j)

# ---------------------------------------------------------------- regions, roads and landmarks

func region_at(p: Vector2) -> int:
	var x := int(p.x)
	var y := int(p.y)
	if x < 0 or y < 0 or x >= W or y >= H or region.size() != W * H:
		return 0
	return region[y * W + x]

## A region's record. Saves from before regions get the commons for everything.
func region_data(id: int) -> Dictionary:
	if id >= 0 and id < regions.size():
		return regions[id]
	return {"id": 0, "biome": "commons", "name": "the Marches", "centre": Vector2(W / 2.0, H / 2.0), "found": true, "quiet_days": 0, "quiet": false}

func region_name_at(p: Vector2) -> String:
	return String(region_data(region_at(p))["name"])

## Lairs that stand in a region (never the town's Undercrofts).
func lairs_in(rid: int) -> Array:
	return lairs().filter(func(l): return not l.is_town() and region_at(l.pos) == rid)

## The landmark nearest a spot within max_dist, or {} if there's none.
func landmark_near(p: Vector2, max_dist: float) -> Dictionary:
	var best := {}
	var best_d := max_dist
	for l: Dictionary in landmarks:
		var d: float = (l["pos"] as Vector2).distance_to(p)
		if d <= best_d:
			best_d = d
			best = l
	return best

func _road_points() -> PackedVector2Array:
	if road_pts.is_empty():
		for y in H:
			for x in W:
				if terrain[y * W + x] == Defs.TERRAIN_ROAD and (x + y) % 3 == 0:
					road_pts.append(Vector2(x + 0.5, y + 0.5))
		if road_pts.is_empty():
			road_pts.append(Vector2(-999, -999))   # a map with no roads: don't scan it again
	return road_pts

## The nearest bit of road to a spot (give or take a tile), (-999, -999) on a map with none.
func nearest_road(p: Vector2) -> Vector2:
	var best := Vector2(-999, -999)
	var best_d := INF
	for q in _road_points():
		var d := q.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = q
	return best

func road_distance(p: Vector2) -> float:
	return nearest_road(p).distance_to(p)

## A new lair for a region: the kind that lives in that sort of country, at the spot that suits
## it best, at the level its distance from the fort calls for. Null if nowhere fits.
func _settle(rid: int, type_id := "") -> Lair:
	var lt := type_id if type_id != "" else MapGen.lair_type_for(self, rid)
	if lt == "":
		return null
	var spot := MapGen.lair_spot(self, lt, rid, 30.0)
	if spot.x < 0:
		return null
	var l := add_lair(lt, spot)
	_set_lair_level(l, MapGen.lair_level(self, l.pos))
	return l

func _set_lair_level(l: Lair, level: int) -> void:
	l.level = clampi(level, 1, Defs.LAIR_MAX_LEVEL)
	l.max_hp = l.def_data()["hp"] * (1.0 + 0.4 * (l.level - 1))
	l.hp = l.max_hp
	# As old as a lair that grew to this level, so it keeps growing at the usual pace.
	l.age_days = float(l.def_data().get("growth_days", Defs.LAIR_GROWTH_DAYS)) * (l.level - 1)

func act_data() -> Dictionary:
	return Defs.act(act)

func is_final_act() -> bool:
	return act >= Defs.ACTS.size()

## The act is won and another one follows: the company is about to march on.
func act_won() -> bool:
	return victory and not is_final_act()

## The whole campaign is over, won or lost. A won act that isn't the last one doesn't count.
func campaign_over() -> bool:
	return game_over and not act_won()

## The stronghold's name, for goal text: "Blackspire Hold" in the first act.
func hold_name() -> String:
	var key: String = act_data().get("boss_lair", "")
	return String(Defs.LAIRS[key]["name"]) if key != "" else ""

## A spot as far from the castle as the map allows, still reachable on foot, and at least
## min_apart tiles from every spot in avoid.
func _far_spot(min_d: float, avoid: Array = [], min_apart := 0.0, max_d := 0.0) -> Vector2i:
	var c := castle().pos
	var best := Vector2i(-1, -1)
	var best_d := 0.0
	for attempt in 300:
		var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(min_d, max_d if max_d > 0.0 else maxf(W, H) * 0.5)
		var t := Vector2i(p) - Vector2i(1, 1)
		if t.x < 6 or t.y < 6 or t.x > W - 8 or t.y > H - 8:
			continue
		if avoid.any(func(a): return Vector2(a).distance_to(Vector2(t)) < min_apart):
			continue
		if not _footprint_free(t, 2, 2) or not _reachable(Vector2i(c), t):
			continue
		var d := Vector2(t).distance_to(c)
		if d > best_d:
			best_d = d
			best = t
		if attempt > 60 and best_d >= min_d:
			break
	return best

## "marks" acts: the Cinder Vaults go far from the fort and from each other, and start on the map.
func _place_vaults() -> void:
	var spots: Array = []
	var n: int = act_data().get("vaults", 3)
	for i in n:
		var t := _far_spot(Defs.VAULT_DIST[0], spots, 40.0, Defs.VAULT_DIST[1])
		if t.x < 0:
			t = _far_spot(40.0, spots, 22.0, 105.0)
		if t.x < 0:
			t = find_spot(castle().pos, 24.0, 56.0, 2)
		spots.append(t)
		var v := add_lair(String(act_data()["vault"]), t)
		vault_ids.append(v.id)
		for k in 2:
			spawn_monster(v)
	marks_total = vault_ids.size()

## The boss's stronghold goes as far from the castle as the map allows, still reachable on foot,
## and its surroundings start revealed so the goal is on the map from day one.
func _place_hold() -> void:
	var c := castle().pos
	var best := Vector2i(-1, -1)
	# The stronghold stands in its own sort of country when the map has some far enough out.
	var want: String = Defs.ACT_MAPS[act - 1]["hold"]
	var homes := regions.filter(func(r): return r["biome"] == want and (r["centre"] as Vector2).distance_to(c) >= Defs.BOSS_MIN_DIST)
	homes.sort_custom(func(a, b): return (a["centre"] as Vector2).distance_to(c) > (b["centre"] as Vector2).distance_to(c))
	for home: Dictionary in homes:
		for attempt in 40:
			var p: Vector2 = home["centre"] + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 16.0)
			var t := Vector2i(p) - Vector2i(1, 1)
			if p.distance_to(c) >= Defs.BOSS_MIN_DIST and t.x >= 8 and t.y >= 8 and t.x < W - 9 and t.y < H - 9 and _footprint_free(t, 2, 2):
				best = t
				break
		if best.x >= 0:
			break
	if best.x < 0:
		best = _far_spot(Defs.BOSS_MIN_DIST, [], 0.0, Defs.BOSS_MIN_DIST + 30.0)
	if best.x < 0:
		best = find_spot(c, 50.0, 80.0, 2)
	var hold := add_lair(String(act_data()["boss_lair"]), best)
	hold_id = hold.id
	var lord := spawn_monster(hold, String(act_data()["boss"]))
	boss_id = lord.id
	lord.pos = hold.pos + Vector2(0.0, 2.6)   # before the gate, clear of the walls
	lord.pos = Vector2(nearest_passable(Vector2i(lord.pos))) + Vector2(0.5, 0.5)
	lord.wander_to = lord.pos
	lord.home = lord.pos
	lord.radius = 0.5
	gate_pos = lord.pos
	for i in 2:
		spawn_monster(hold)

func hold() -> Lair:
	var u := get_unit(hold_id)
	return u if u is Lair and u.alive else null

func boss() -> Monster:
	var u := get_unit(boss_id)
	return u if u is Monster and u.alive else null

## Where heroes gather before they charge the warlord: on the road from the castle, just out of reach.
## Picked along the walking path so it's always reachable on foot.
func muster_point() -> Vector2:
	if muster_tile.x < 0:
		var lord := get_unit(boss_id)
		if not (lord is Monster) or castle() == null:
			return Vector2(W / 2.0, H / 2.0)
		var post: Vector2 = (lord as Monster).home
		var path := astar.get_id_path(nearest_passable(Vector2i(castle().pos)), nearest_passable(Vector2i(post)))
		muster_tile = Vector2i(castle().pos)
		for i in range(path.size() - 1, -1, -1):
			if Vector2(path[i]).distance_to(post) >= Defs.BOSS_LEASH + Defs.BOSS_MUSTER_DIST:
				muster_tile = path[i]
				break
	return Vector2(muster_tile) + Vector2(0.5, 0.5)

func is_boss(u: Unit) -> bool:
	return u != null and u.id == boss_id and boss_id != 0

func _build_astar() -> void:
	astar.region = Rect2i(0, 0, W, H)
	astar.cell_size = Vector2(1, 1)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for y in H:
		for x in W:
			var t := terrain_at(Vector2i(x, y))
			if t == Defs.TERRAIN_WATER or t == Defs.TERRAIN_MOUNTAIN:
				astar.set_point_solid(Vector2i(x, y), true)
			elif t != Defs.TERRAIN_GRASS and t != Defs.TERRAIN_SCORCH:
				astar.set_point_weight_scale(Vector2i(x, y), _path_cost(t))

## What a tile costs to path through on the ground: roads draw travellers, forest and marsh put them off.
func _path_cost(t: int) -> float:
	match t:
		Defs.TERRAIN_FOREST: return 1.6
		Defs.TERRAIN_MARSH: return 1.5
		Defs.TERRAIN_ROAD: return 0.7
	return 1.0

## The path grid for a way of moving: foot (default), fly, wade or climb.
func grid_for(move_type: String) -> AStarGrid2D:
	if move_type == "foot" or move_type == "":
		return astar
	if move_grids.has(move_type):
		return move_grids[move_type]
	var g := _make_grid(move_type)
	move_grids[move_type] = g
	return g

## The path grid heroes use: the usual one, or with Keep Out ground made costly while any flag is up.
func hero_grid(move_type: String) -> AStarGrid2D:
	var signs := Fort.keep_out_flags(self)
	if signs.is_empty():
		return grid_for(move_type)
	var key := "keep:" + (move_type if move_type != "" else "foot")
	if move_grids.has(key):
		return move_grids[key]
	var g := _make_grid(move_type)
	var r := int(ceil(Defs.KEEP_OUT_RADIUS))
	for f in signs:
		var centre := Vector2i(f.tile)
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var c := centre + Vector2i(x, y)
				if c.x < 0 or c.y < 0 or c.x >= W or c.y >= H or g.is_point_solid(c):
					continue
				if Vector2(c).distance_to(f.tile) <= Defs.KEEP_OUT_RADIUS:
					g.set_point_weight_scale(c, g.get_point_weight_scale(c) * Defs.KEEP_OUT_PATH)
	move_grids[key] = g
	return g

func _make_grid(move_type: String) -> AStarGrid2D:
	var g := AStarGrid2D.new()
	g.region = Rect2i(0, 0, W, H)
	g.cell_size = Vector2(1, 1)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for y in H:
		for x in W:
			var c := Vector2i(x, y)
			if not passable_for(c, move_type):
				g.set_point_solid(c, true)
			else:
				var t := terrain_at(c)
				if move_type == "wade" and t == Defs.TERRAIN_WATER:
					g.set_point_weight_scale(c, 1.4)
				elif move_type == "climb" and t == Defs.TERRAIN_MOUNTAIN:
					g.set_point_weight_scale(c, 1.8)
				elif move_type != "fly" and _path_cost(t) != 1.0:
					g.set_point_weight_scale(c, _path_cost(t))
	return g

func passable_for(t: Vector2i, move_type: String) -> bool:
	if t.x < 0 or t.y < 0 or t.x >= W or t.y >= H:
		return false
	var k := terrain_at(t)
	match move_type:
		"fly":
			return true
		"wade":
			return k != Defs.TERRAIN_MOUNTAIN
		"climb":
			return k != Defs.TERRAIN_WATER
	return k != Defs.TERRAIN_WATER and k != Defs.TERRAIN_MOUNTAIN

# ---------------------------------------------------------------- queries

func terrain_at(t: Vector2i) -> int:
	if t.x < 0 or t.y < 0 or t.x >= W or t.y >= H:
		return Defs.TERRAIN_MOUNTAIN
	return terrain[t.y * W + t.x]

## Gold a mountain tile's mineral seam held to begin with: 0 if it has none. About one rock tile in
## `Defs.SEAM_ONE_IN` holds a seam, worth `Defs.SEAM_STOCK` gold. Deterministic in the map seed.
func seam_stock(t: Vector2i) -> int:
	if terrain_at(t) != Defs.TERRAIN_MOUNTAIN or t.x < 0 or t.y < 0 or t.x >= W or t.y >= H:
		return 0
	var hsh: int = absi((t.x * 73856093) ^ (t.y * 19349663) ^ (seed_value * 83492791)) % 1000003
	if hsh % Defs.SEAM_ONE_IN != 0:
		return 0
	var span: int = int(Defs.SEAM_STOCK[1]) - int(Defs.SEAM_STOCK[0]) + 1
	return int(Defs.SEAM_STOCK[0]) + (hsh / Defs.SEAM_ONE_IN) % span

## Gold still in the seam at this mountain tile (0 if none, or worked out).
func seam_left(t: Vector2i) -> int:
	return maxi(0, seam_stock(t) - int(seams_dug.get("%d,%d" % [t.x, t.y], 0)))

## Dig up to `want` gold from a seam. Returns what came out, which is less (down to 0) as it runs dry.
func dig_seam(t: Vector2i, want: int) -> int:
	var got := mini(want, seam_left(t))
	if got > 0:
		var key := "%d,%d" % [t.x, t.y]
		seams_dug[key] = int(seams_dug.get(key, 0)) + got
	return got

func passable(t: Vector2i) -> bool:
	var k := terrain_at(t)
	return k != Defs.TERRAIN_WATER and k != Defs.TERRAIN_MOUNTAIN

func is_explored(t: Vector2i) -> bool:
	if t.x < 0 or t.y < 0 or t.x >= W or t.y >= H:
		return false
	return explored[t.y * W + t.x] == 1

func explored_fraction() -> float:
	return float(explored_count) / float(W * H)

func day() -> float:
	return time / Defs.DAY_LENGTH + 1.0

func day_number() -> int:
	return int(floor(day()))

## 0 spring, 1 summer, 2 autumn, 3 winter.
func season() -> int:
	return int((day_number() - 1) / Defs.SEASON_DAYS) % 4

func season_data() -> Dictionary:
	return Defs.SEASONS[season()]

func year() -> int:
	return int((day_number() - 1) / (Defs.SEASON_DAYS * 4)) + 1

## Hamlet, village or town, by prosperity.
static func settlement_tier(b: Building) -> String:
	if b.prosperity >= Defs.TOWN_PROSPERITY:
		return "town"
	if b.prosperity < Defs.HAMLET_PROSPERITY:
		return "hamlet"
	return "village"

func time_of_day() -> float:
	return fmod(time / Defs.DAY_LENGTH, 1.0)

func is_night() -> bool:
	var t := time_of_day()
	return t > 0.75 or t < 0.12

func get_unit(id: int) -> Unit:
	return units.get(id)

func castle() -> Building:
	return units.get(castle_id)

func heroes() -> Array:
	return units.values().filter(func(u): return u is Hero and u.alive)

func monsters() -> Array:
	return units.values().filter(func(u): return u is Monster and u.alive)

func lairs() -> Array:
	return units.values().filter(func(u): return u is Lair and u.alive)

func treasures() -> Array:
	return units.values().filter(func(u): return u is Treasure and u.alive)

## Chests still shut and graves still undisturbed.
func unopened(type_id := "") -> Array:
	return treasures().filter(func(t): return not t.opened and (type_id == "" or t.type_id == type_id))

func buildings(only_built := true) -> Array:
	return units.values().filter(func(u): return u is Building and u.alive and (u.built or not only_built))

func buildings_of(type_id: String) -> Array:
	return buildings().filter(func(b): return b.type_id == type_id)

## Active flags that pay out: everything but Keep Out signs.
func bounty_flags() -> Array:
	return active_flags().filter(func(f): return f.type != "keepout")

func active_flags() -> Array:
	return flags.values().filter(func(f): return f.active)

func nearest(from: Vector2, list: Array, max_dist := INF) -> Unit:
	var best: Unit = null
	var best_d := max_dist
	for u in list:
		var d: float = from.distance_to(u.pos)
		if d < best_d:
			best_d = d
			best = u
	return best

func unit_at(p: Vector2, max_dist := 1.0) -> Unit:
	var best: Unit = null
	var best_d := max_dist
	for u in units.values():
		if not u.alive:
			continue
		if u is Hero and u.inside_id != 0:
			continue
		var d: float = p.distance_to(u.pos) - u.radius
		if d < best_d:
			best_d = d
			best = u
	return best

## Rough threat around a position, relative to a hero's own strength. 1.0 = an even fight.
## Ground under a Keep Out flag counts as dangerous too, unless keep_out is false (bounties).
func estimate_danger(p: Vector2, hero: Hero, keep_out := true) -> float:
	var threat := 0.0
	var sign_dread := Defs.KEEP_OUT_DANGER if keep_out and Fort.in_keep_out(self, p) else 0.0
	for m in monsters():
		if not is_explored(Vector2i(m.pos)):
			continue
		var d: float = m.pos.distance_to(p)
		if d < 7.0:
			var t: float = (m.atk / m.cooldown) * m.max_hp / 100.0 * Defs.triangle_threat(hero.weapon, m.weapon) \
				* (m.acc / 80.0) * (1.0 + m.dodge / 100.0)
			threat += t * (Defs.BOSS_DREAD if m.id == boss_id else 1.0)
	for l in lairs():
		if l.pos.distance_to(p) < 6.0:
			threat += 3.0 * l.level * (Defs.BOSS_DREAD if l.id == hold_id else 1.0)
	var pw := hero.power() if hero.can_fight() else 8.0   # support heroes count on their friends
	pw += Party.nerve(self, hero)
	return threat / maxf(pw, 1.0) + sign_dread

func find_spot(near: Vector2, min_d: float, max_d: float, size: int, angle := -1.0) -> Vector2i:
	for attempt in 400:
		var a := angle + rng.randf_range(-0.5, 0.5) if angle >= 0.0 else rng.randf() * TAU
		var d := rng.randf_range(min_d, max_d + attempt * 0.02)
		var p := near + Vector2.from_angle(a) * d
		var t := Vector2i(p) - Vector2i(size / 2, size / 2)
		if _footprint_free(t, size, 1) and _reachable(Vector2i(near), t):
			return t
	push_warning("find_spot fell back to centre")
	return Vector2i(near)

func _footprint_free(t: Vector2i, size: int, margin: int) -> bool:
	for y in range(t.y - margin, t.y + size + margin):
		for x in range(t.x - margin, t.x + size + margin):
			var c := Vector2i(x, y)
			if x < 2 or y < 2 or x >= W - 2 or y >= H - 2:
				return false
			if not passable(c) or building_tiles.has(c):
				return false
	return true

func _reachable(a: Vector2i, b: Vector2i) -> bool:
	if _laying:
		return true
	var from := nearest_passable(a)
	var to := nearest_passable(b)
	return not astar.get_id_path(from, to).is_empty()

func nearest_passable(t: Vector2i, move_type := "foot") -> Vector2i:
	t = Vector2i(clampi(t.x, 0, W - 1), clampi(t.y, 0, H - 1))
	if passable_for(t, move_type):
		return t
	for r in range(1, 8):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var c := t + Vector2i(x, y)
				if passable_for(c, move_type):
					return c
	return t

## A random explored-but-near-the-fog tile, for heroes who like to wander.
func random_frontier(from: Vector2, radius := 22.0) -> Vector2:
	for i in 60:
		var p := from + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(5.0, radius)
		var t := Vector2i(p)
		if not passable(t) or is_explored(t):
			continue
		# want an unexplored tile next to explored land
		for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
			if is_explored(t + n):
				return Vector2(t) + Vector2(0.5, 0.5)
	return Vector2(-1, -1)

# ---------------------------------------------------------------- creation

func _new_id() -> int:
	next_id += 1
	return next_id

func add_building(type_id: String, tile: Vector2i, built: bool) -> Building:
	var d: Dictionary = Defs.BUILDINGS[type_id]
	var b := Building.new()
	b.id = _new_id()
	b.kind = "building"
	b.type_id = type_id
	b.display_name = d["name"]
	b.size = d["size"]
	b.tile = tile
	b.pos = Vector2(tile) + Vector2(b.size, b.size) / 2.0
	b.radius = b.size * 0.5
	b.max_hp = d["hp"]
	b.built = built
	b.build_progress = 1.0 if built else 0.0
	b.hp = b.max_hp if built else b.max_hp * 0.1
	b.atk = d.get("atk", 0)
	b.attack_range = d.get("range", 0.0)
	b.cooldown = d.get("cooldown", 1.0)
	b.def = 3
	b.weapon = d.get("weapon", "")
	b.acc = d.get("acc", 80)
	units[b.id] = b
	for y in b.size:
		for x in b.size:
			building_tiles[tile + Vector2i(x, y)] = b.id
	return b

func add_lair(type_id: String, tile: Vector2i) -> Lair:
	var d: Dictionary = Defs.LAIRS[type_id]
	var l := Lair.new()
	l.id = _new_id()
	l.kind = "lair"
	l.type_id = type_id
	l.display_name = d["name"]
	l.pos = Vector2(tile) + Vector2(1, 1)
	l.radius = 1.0
	l.max_hp = d["hp"]
	l.hp = l.max_hp
	l.def = d["def"]
	l.spawn_timer = d["spawn_every"] * 0.5
	if d.get("haunt", "") == "road" and not _laying:
		var road := nearest_road(l.pos)
		if road.distance_to(l.pos) <= Defs.HAUNT_RANGE:
			l.haunt = road
	units[l.id] = l
	for y in 2:
		for x in 2:
			building_tiles[tile + Vector2i(x, y)] = l.id
	return l

func spawn_monster(lair: Lair, type_id := "") -> Monster:
	var rolled := type_id == ""
	if rolled:
		var ld := lair.def_data()
		type_id = ld["monster"]
		if ld.has("big") and lair.level >= int(ld.get("big_from", 1)) and rng.randf() < float(ld.get("big_chance", 0.0)):
			type_id = ld["big"]
	var at := Vector2(nearest_passable(Vector2i(lair.pos + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2))))) + Vector2(0.5, 0.5)
	var m := make_monster(type_id, lair.level, at, lair.id)
	if not Defs.MONSTERS[type_id].get("boss", false):
		lair.spawned.append(m.id)   # the warlord doesn't take up a guard's bunk
	if rolled and _elite_roll(lair):
		make_elite(m)
	return m

## A monster of a type and level standing at `at`. lair_id 0 for one with no lair to go home to.
func make_monster(type_id: String, level: int, at: Vector2, lair_id := 0) -> Monster:
	var d: Dictionary = Defs.MONSTERS[type_id]
	var m := Monster.new()
	m.id = _new_id()
	m.kind = "monster"
	m.type_id = type_id
	m.display_name = d["name"]
	m.lair_id = lair_id
	m.level = level
	var mult := 1.0 + (Defs.BOSS_LEVEL_UP if d.get("boss", false) else 0.15) * (level - 1)
	m.max_hp = d["hp"] * mult
	m.hp = m.max_hp
	m.atk = d["atk"] * mult
	m.def = d["def"]
	m.speed = d["speed"]
	m.attack_range = d["range"]
	m.cooldown = d["cooldown"]
	m.weapon = d["weapon"]
	m.acc = d["acc"]
	m.dodge = d["dodge"]
	m.crit = d["crit"]
	m.xp_value = int(d["xp"] * mult)
	m.gold_value = int(d["gold"] * mult)
	m.radius = 0.35
	m.pos = at
	m.wander_to = m.pos
	units[m.id] = m
	return m

# ---------------------------------------------------------------- elite spawns

func elites() -> Array:
	return monsters().filter(func(m): return m.elite)

## Does this lair send out one of its best this time? Never from the act's stronghold or from
## under the town, one per lair at a time, and not in the first few days.
func _elite_roll(lair: Lair) -> bool:
	var ld := lair.def_data()
	if ld.get("boss", false) or ld.get("town", false) or day_number() < Defs.ELITE_FIRST_DAY:
		return false
	var mine := elites()
	if mine.size() >= Defs.ELITE_MAX or mine.any(func(e): return e.lair_id == lair.id):
		return false
	return rng.randf() < Defs.ELITE_CHANCE + Defs.ELITE_CHANCE_LEVEL * (lair.level - 1)

## Turns an ordinary spawn into an elite: a name, a title, and a good deal more of everything.
func make_elite(m: Monster) -> void:
	m.elite = true
	m.max_hp *= Defs.ELITE_HP
	m.hp = m.max_hp
	m.atk *= Defs.ELITE_ATK
	m.def += Defs.ELITE_DEF
	m.acc += Defs.ELITE_ACC
	m.crit += Defs.ELITE_CRIT
	m.xp_value = int(m.xp_value * Defs.ELITE_XP)
	m.gold_value = int(m.gold_value * Defs.ELITE_GOLD)
	m.radius = 0.45
	var title: String = Defs.ELITES.get(m.type_id, "%s Champion" % m.display_name)
	m.display_name = "%s, %s" % [Names.elite_name(rng, m.type_id), title]
	stats["elites"] = int(stats.get("elites", 0)) + 1
	var lair := get_unit(m.lair_id)
	chronicle("elite_sighted", {"elite": m.display_name, "lair": lair.display_name if lair != null else "the wilds"})
	fx("elite", m, {"name": m.display_name})

## Returns "" on success or a reason the building can't go there.
func can_place_building(type_id: String, tile: Vector2i) -> String:
	var d: Dictionary = Defs.BUILDINGS[type_id]
	if fort_rank < Fort.building_rank(type_id):
		return "Needs the Fort to be a %s first." % Fort.rank_name(self, Fort.building_rank(type_id))
	var rival := Shrines.can_place(self, type_id)
	if rival != "":
		return rival
	if gold < d["cost"]:
		return "Not enough gold."
	var size: int = d["size"]
	for y in size:
		for x in size:
			var c := tile + Vector2i(x, y)
			if not is_explored(c):
				return "Can't build in unexplored land."
	if not _footprint_free(tile, size, 0):
		return "Something is in the way."
	var foot := Rect2(Vector2(tile), Vector2(size, size))
	if treasures().any(func(t): return foot.has_point(t.pos)):
		return "Something is in the way."
	var centre := Vector2(tile) + Vector2(size, size) / 2.0
	if centre.distance_to(castle().pos) > 15.0 and not Trade.far_from_fort_ok(type_id):
		return "Too far from the fort."
	return Trade.can_place(self, type_id, centre)

func place_building(type_id: String, tile: Vector2i) -> Building:
	if can_place_building(type_id, tile) != "":
		return null
	spend("buildings", Defs.BUILDINGS[type_id]["cost"])
	var b := add_building(type_id, tile, false)
	Shrines.on_placed(self, b)
	return b

func can_recruit(guild: Building, cls := "") -> String:
	if not guild.alive or not guild.built or not guild.is_guild():
		return "Not a finished guild."
	if cls == "":
		cls = guild.recruit_classes()[0]
	if not guild.recruit_classes().has(cls):
		return "That class doesn't train here."
	if gold < Defs.HERO_CLASSES[cls]["cost"]:
		return "Not enough gold."
	var living := guild.recruits.filter(func(id): return units.has(id) and units[id].alive)
	if living.size() >= Defs.MAX_HEROES_PER_GUILD:
		return "This guild is full."
	return ""

func recruit(guild: Building, cls := "") -> Hero:
	if cls == "":
		cls = guild.recruit_classes()[0]
	if can_recruit(guild, cls) != "":
		return null
	spend("hiring", Defs.HERO_CLASSES[cls]["cost"])
	var h := Hero.new()
	h.id = _new_id()
	h.kind = "hero"
	h.type_id = cls
	h.display_name = Names.hero_name(rng, cls, heroes().map(func(o): return o.display_name))
	h.guild_id = guild.id
	h.recruited_day = day()
	h.radius = 0.35
	h.traits = _roll_traits(cls)
	h.roll_growth(rng)
	h.max_hp = 1.0
	h.hp = 1.0
	var allowed: Array = Defs.HERO_CLASSES[cls].get("weapons", [])
	h.weapon_item = "iron_" + str(allowed[0]) if not allowed.is_empty() else ""
	h.weapon_uses = Hero.max_uses(h.weapon_item)
	h.give_iron_kit()
	h.recompute_stats()
	h.hp = h.max_hp
	h.pos = guild.pos + Vector2(0, guild.size * 0.5 + 0.3)
	h.last_pos = h.pos
	h.loyalty = 70.0 if h.has_trait("loyal") else 60.0
	h.think_timer = rng.randf() * 0.5
	units[h.id] = h
	Shrines.on_recruit(self, h, guild)
	guild.recruits.append(h.id)
	stats["recruits"] += 1
	chronicle("recruit", {"hero": h.display_name, "class": h.class_data()["name"]})
	note(h, "Signed on as a %s." % h.class_data()["name"])
	Fort.teach(self, h, Fort.guild_levels(self))
	var line := VoiceLines.pick(h, "hired", rng)
	if not line.is_empty():
		h.say(line["text"], 3.0)
	fx("recruited", h, {"line": line.get("key", ""), "name": h.display_name})
	if guild.type_id == "tavern":
		h.guild_id = guild.id
	return h

func _roll_traits(cls: String) -> Array[String]:
	var out: Array[String] = []
	var bias: Array = Defs.HERO_CLASSES[cls]["trait_bias"]
	var pool: Array = Defs.TRAITS.keys()
	var count := 2 if rng.randf() < 0.7 else 3
	while out.size() < count:
		var t: String = bias[rng.randi() % bias.size()] if rng.randf() < 0.45 else pool[rng.randi() % pool.size()]
		if out.has(t):
			continue
		var clash := false
		for pair in Defs.OPPOSED_TRAITS:
			if pair.has(t) and (out.has(pair[0]) or out.has(pair[1])):
				clash = true
		if not clash:
			out.append(t)
	return out

# ---------------------------------------------------------------- flags

## Returns "" if a flag of this type can go on this target.
func can_place_flag(type: String, target: Unit, at: Vector2, reward: int) -> String:
	if gold < reward:
		return "Not enough gold."
	match type:
		"attack":
			if target == null or not (target is Monster or target is Lair):
				return "Attack flags go on monsters or lairs."
		"defend":
			if target == null or not (target is Building or target is Hero or target is Caravan or target is TaxCollector):
				return "Defend flags go on your buildings, heroes, caravans or tax collectors."
		"escort":
			if target == null or not (target is Building) or target.type_id != "village":
				return "Escort flags go on a village (the caravan's destination)."
		"rescue":
			if target == null or not (target is Hero):
				return "Rescue flags go on one of your heroes."
			if rescue_flag_for(target) != null:
				return "Someone is already being paid to rescue them."
		"explore":
			if is_explored(Vector2i(at)) and explored_around(at, 3) > 0.9:
				return "That area is already explored."
		"keepout":
			if Fort.keep_out_flags(self).size() >= Defs.MAX_KEEP_OUT:
				return "The company only has %d Keep Out signs." % Defs.MAX_KEEP_OUT
			if at.x < 0.0 or at.y < 0.0 or at.x >= W or at.y >= H:
				return "Off the edge of the map."
	return ""

func explored_around(p: Vector2, r: int) -> float:
	var n := 0
	var total := 0
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			total += 1
			if is_explored(Vector2i(p) + Vector2i(x, y)):
				n += 1
	return float(n) / total

## `post`: the Trading Post an Escort's caravan leaves from (the Fort's gate if null).
func place_flag(type: String, target: Unit, at: Vector2, reward: int = -1, post: Building = null) -> RewardFlag:
	if reward < 0:
		reward = Defs.FLAG_TYPES[type]["default_reward"]
	if can_place_flag(type, target, at, reward) != "":
		return null
	spend("bounties", reward)
	var f := RewardFlag.new()
	f.id = _new_id()
	f.type = type
	f.reward = reward
	f.created_day = day()
	if target != null:
		f.target_id = target.id
		f.tile = target.pos
	else:
		f.tile = at
	if type == "defend" or type == "rescue":
		f.expires_day = day() + Defs.FLAG_TYPES[type]["days"]
	if type == "escort":
		var gate := castle().pos + Vector2(0, 2.2) if post == null else post.pos + Vector2(0, post.radius + 0.6)
		Trade.send(self, gate, target as Building, f, post)
	flags[f.id] = f
	stats["flags_placed"] += 1
	if type == "keepout":
		stats["keep_out_signs"] = int(stats.get("keep_out_signs", 0)) + 1
		Fort.keep_out_changed(self)
	return f

func raise_flag(f: RewardFlag, amount: int) -> bool:
	if not f.active or gold < amount or not f.is_bounty():
		return false
	spend("bounties", amount)
	f.reward += amount
	return true

## Cancelling never refunds: the crown's word is its bond.
func cancel_flag(f: RewardFlag) -> void:
	_close_flag(f)
	var c := units.get(f.caravan_id) as Caravan
	if c != null and c.post_id == 0:
		units.erase(f.caravan_id)   # a post's caravan rolls on without the bounty

func _close_flag(f: RewardFlag) -> void:
	f.active = false
	if f.type == "keepout":
		Fort.keep_out_changed(self)
	for hid in f.assigned:
		var h: Hero = units.get(hid)
		if h != null and h.flag_id == f.id:
			h.flag_id = 0
			h.goal = "idle"
			h.think_timer = 0.0
	f.assigned.clear()

## Pays a flag's reward split by weight (hero id -> weight). Refunds if nobody earned it.
func _pay_flag(f: RewardFlag, raw_weights: Dictionary) -> void:
	var t0 := get_unit(f.target_id)
	var weights := Party.pool_weights(self, raw_weights, t0.pos if t0 != null else Vector2(f.tile))
	var total := 0.0
	var payees := {}
	for hid in weights:
		var h: Hero = units.get(hid)
		if h != null and h.alive and weights[hid] > 0.0:
			payees[hid] = weights[hid]
			total += weights[hid]
	if total <= 0.0:
		refund("bounties", f.reward)
		_close_flag(f)
		return
	var names: Array[String] = []
	for hid in payees:
		var h: Hero = units[hid]
		var share := int(round(f.reward * payees[hid] / total))
		h.gold += share
		h.gold_earned += share
		h.bounties_won += 1
		h.loyalty = minf(100.0, h.loyalty + 3.0)
		h.morale = minf(100.0, h.morale + 6.0)
		HeroAI.feel(self, h, "paid")
		if f.type == "defend":
			HeroAI.feel(self, h, "guard")
		names.append(h.display_name)
		_check_titles(h)
	# Assigned heroes who got next to nothing resent whoever took the most.
	if f.type == "attack" and payees.size() >= 1:
		var top_id: int = payees.keys()[0]
		for hid in payees:
			if payees[hid] > payees[top_id]:
				top_id = hid
		for hid in f.assigned:
			if hid != top_id and units.has(hid) and units[hid].alive and payees.get(hid, 0.0) < total * 0.2 \
					and not Party.same_party(units[hid], units[top_id]):
				_change_relation(hid, top_id, -18.0)
	stats["bounties_paid"] += 1
	stats["gold_paid"] += f.reward
	if f.type == "attack":
		chronicle("bounty_paid", {"heroes": _join(names), "reward": f.reward, "flag": f.label(self)})
	_close_flag(f)

# ---------------------------------------------------------------- main loop

func tick(dt: float) -> void:
	if game_over:
		return
	time += dt
	var dn := day_number()
	if dn != last_day:
		last_day = dn
		_new_day()
	var night := is_night()
	if night and not was_night:
		_start_raids()
	elif not night and was_night:
		for m in monsters():
			if not m.warband:
				m.raiding = false
	was_night = night

	for u in units.values():
		if not u.alive:
			continue
		u.cd_timer -= dt
		if u.bleed_stacks > 0:
			_bleed(u, dt)
			if not u.alive:
				continue
		if u is Hero:
			HeroAI.update(self, u, dt)
		elif u is Monster:
			_update_monster(u, dt)
		elif u is Building:
			_update_building(u, dt)
		elif u is Lair:
			_update_lair(u, dt)
		elif u is Caravan:
			Trade.update_caravan(self, u, dt)
		elif u is TaxCollector:
			_update_collector(u, dt)
		elif u is Monarch:
			_update_monarch(u, dt)
	_update_flags(dt)
	_update_research(dt)
	Fort.update(self, dt)
	Shrines.update(self)
	Powers.update(self)
	Trade.update(self)
	Wildlife.update(self, dt)
	TownLife.update(self, dt)
	_weather_graves()
	fog_timer -= dt
	if fog_timer <= 0.0:
		fog_timer = 0.5
		_update_fog()
		_staff_collectors()
		Missions.update(self)
	_cleanup()

func run_for(seconds: float) -> void:
	var t := 0.0
	while t < seconds and not game_over:
		tick(STEP)
		t += STEP

func _new_day() -> void:
	# Outlawed, the company gets nothing from the High Kingdom: only villages pay.
	var income := 0 if act_data().get("outlawed", false) else Defs.CASTLE_INCOME
	var sd := season_data()
	if (day_number() - 1) % Defs.SEASON_DAYS == 0 and day_number() > 1:
		chronicle("season_" + String(sd["name"]).to_lower(), {"year": year()})
	for v in buildings_of("village"):
		var b: Building = v
		if not b.visited:
			continue   # villages only pay tax once a hero has found them
		var tier := settlement_tier(b)
		# Villages grow when left in peace, and high taxes slow them down.
		if not b.has_meta("raided_day"):
			var peace := Defs.QUIET_GROWTH if region_data(region_at(b.pos))["quiet"] else 1.0
			b.prosperity = minf(Defs.PROSPERITY_MAX, b.prosperity + float(sd["growth"]) * (1.25 - tax_rate) * peace)
		b.remove_meta("raided_day")
		var new_tier := settlement_tier(b)
		if new_tier == "town" and tier != "town":
			b.max_hp += Defs.TOWN_HP_BONUS
			b.hp += Defs.TOWN_HP_BONUS
			chronicle("became_town", {"village": b.display_name})
		pay_in(b, int(Defs.VILLAGE_INCOME * Defs.village_wealth(b.prosperity) * (tax_rate / 0.25) * float(sd["tax"])), "taxes")
	earn("stipend", income)
	Trade.dawn(self)
	Wildlife.new_day(self)
	for h in heroes():
		var hero: Hero = h
		var tax_pain := maxf(0.0, tax_rate - 0.2) * 15.0
		if hero.has_trait("loyal"):
			tax_pain *= 0.5
		hero.loyalty -= tax_pain
		if bounty_flags().is_empty():
			hero.loyalty -= float(hero.temperament().get("idle_pain", 1.0))
		# A hero who got what they came for yesterday thinks better of the company.
		if hero.motive_fed_day >= day_number() - 1:
			hero.loyalty += Defs.MOTIVE_LOYALTY
		hero.loyalty += Mood.dawn_loyalty(hero)
		hero.loyalty = clampf(hero.loyalty, 0.0, 100.0)
		if hero.loyalty < 10.0 and rng.randf() < 0.5:
			_desert(hero)
	for l in lairs():
		var lair: Lair = l
		# Lairs only grow once the kingdom knows about them: it's ignoring them that's the sin.
		# One with nothing of the company's in reach has less to grow fat on.
		if is_explored(Vector2i(lair.pos)) and not Powers.withered(self, lair):
			lair.age_days += 1.0 if lair.is_town() or nearest(lair.pos, buildings(false), Defs.RAID_RANGE) != null else Defs.FAR_LAIR_GROWTH
		var growth: float = lair.def_data().get("growth_days", Defs.LAIR_GROWTH_DAYS)
		if lair.level < Defs.LAIR_MAX_LEVEL and lair.age_days >= growth * lair.level:
			lair.level += 1
			lair.max_hp = lair.def_data()["hp"] * (1.0 + 0.4 * (lair.level - 1))
			lair.hp = minf(lair.max_hp, lair.hp + lair.max_hp * 0.3)
			if lair.id == hold_id:
				_level_boss(lair.level)
				chronicle("hold_grew", {"lair": lair.display_name, "boss": boss().display_name if boss() != null else "the warlord"})
			elif is_explored(Vector2i(lair.pos)):
				chronicle("lair_grew", {"lair": lair.display_name})
	if day_number() % 28 == 1:
		chronicle("new_year", {})
	# The wilds refill: a cleared region doesn't stay empty for long.
	if lairs().filter(func(l): return not l.is_town()).size() < Defs.MIN_LAIRS and day_number() % 3 == 0:
		_spawn_new_lair()
	_spread_lairs()
	_update_regions()
	_open_undercroft()
	if unopened("chest").size() < Defs.CHEST_MAX and rng.randf() < Defs.CHEST_DAILY:
		_hide_chest(true)
	_share_items()
	_roll_dawn()
	Party.daily(self)
	Missions.daily(self)
	if act_data().get("rule", "") == "lances":
		_lances_poach()
	_charge_interest()

## The Gilded Lances take any Attack bounty that has sat untaken for a few days: they clear the
## target themselves and keep the reward. Never the act's boss, its stronghold, a warband or a
## side mission's target.
func _lances_poach() -> void:
	for f in active_flags():
		if f.type != "attack" or not f.assigned.is_empty() or day() - f.created_day < Defs.LANCES_POACH_DAYS:
			continue
		var t := get_unit(f.target_id)
		if t == null or not t.alive or t.id == boss_id or t.id == hold_id or Missions.is_target(self, t.id):
			continue
		if not (t is Lair or (t is Monster and not t.warband)):
			continue
		if rng.randf() >= Defs.LANCES_POACH_CHANCE:
			continue
		stats["poached"] = int(stats.get("poached", 0)) + 1
		chronicle("lances_poach", {"target": t.display_name, "reward": f.reward})
		_close_flag(f)   # the reward is theirs now; the company sees none of it back
		if t is Lair:
			for mid in (t as Lair).spawned:
				var m: Monster = units.get(mid)
				if m != null and m.alive:
					m.alive = false
		t.damage_by.clear()
		t.set_meta("poached", true)
		_kill(t, null)

## The share of the war chest Morvaunt takes at each interest payment, 0 when she isn't collecting.
func interest_rate() -> float:
	var base: float = act_data().get("interest", 0.0)
	if base <= 0.0:
		return 0.0
	return maxf(0.02, base - Defs.INTEREST_PER_MARK * marks_recovered)

## Days until the next interest payment.
func interest_due_in() -> int:
	return maxi(0, last_interest_day + Defs.INTEREST_EVERY - day_number())

## Every few days part of the war chest above a small floor turns to cinders.
func _charge_interest() -> void:
	var rate := interest_rate()
	if rate <= 0.0 or day_number() - last_interest_day < Defs.INTEREST_EVERY:
		return
	last_interest_day = day_number()
	var taken := int(maxi(0, gold - Defs.INTEREST_FLOOR) * rate)
	if taken <= 0:
		return
	spend("interest", taken)
	stats["interest_paid"] = int(stats.get("interest_paid", 0)) + taken
	chronicle("interest", {"gold": taken})
	fx("alert", castle(), {"text": "%d gold in the war chest has turned to cinders." % taken})

## The wilds refill, but not at random. An empty landmark draws the tenant it always draws;
## failing that, the region with the least trouble for its size gets the kind that lives there.
func _spawn_new_lair() -> void:
	var c := castle().pos
	var empty := landmarks.filter(func(l): return MapGen.landmark_tenant(self, l) == null and (l["pos"] as Vector2).distance_to(c) > 30.0)
	if not empty.is_empty() and rng.randf() < 0.6:
		var lm: Dictionary = empty[rng.randi() % empty.size()]
		var kinds: Array = Defs.LANDMARKS[lm["kind"]]["lairs"]
		var lt: String = kinds[rng.randi() % kinds.size()]
		var spot := MapGen.lair_spot(self, lt, -1, 30.0, lm["pos"], 8.5, 3.0)
		if spot.x >= 0:
			var l := add_lair(lt, spot)
			_set_lair_level(l, MapGen.lair_level(self, l.pos))
			_lair_news(l, "lair_moved_in", {"lair": l.display_name, "landmark": lm["name"]})
			return
	var outer := regions.filter(func(r): return int(r["id"]) != 0)
	if outer.is_empty():
		# A campaign from before the maps had regions: anywhere in the wilds will do, as it did then.
		var types := Defs.common_lairs()
		var spot := find_spot(c, 16.0, 50.0, 2)
		if Vector2(spot).distance_to(c) >= 12.0:
			var old := add_lair(types[rng.randi() % types.size()], spot)
			if is_explored(spot):
				chronicle("lair_appeared", {"lair": old.display_name})
		return
	outer.sort_custom(func(a, b): return lairs_in(a["id"]).size() < lairs_in(b["id"]).size())
	var few: int = lairs_in(outer[0]["id"]).size()
	outer = outer.filter(func(r): return lairs_in(r["id"]).size() == few)
	var reg: Dictionary = outer[rng.randi() % outer.size()]
	var l := _settle(reg["id"])
	if l != null:
		_lair_news(l, "lair_settled", {"lair": l.display_name, "region": reg["name"]})

## Tells the Chronicle about a new lair if the company can see it, and wakes a quiet region.
func _lair_news(l: Lair, key: String, data: Dictionary, known := false) -> void:
	var reg := region_data(region_at(l.pos))
	if reg["quiet"]:
		reg["quiet"] = false
		reg["quiet_days"] = 0
		chronicle("region_stirs", {"region": reg["name"], "lair": l.display_name})
	elif known or is_explored(Vector2i(l.pos)):
		chronicle(key, data)

## A lair nobody has dealt with outgrows itself: once it's full-grown and known to the company,
## it may found another of its kind a short way off. A goblin camp ignored becomes a goblin town.
func _spread_lairs() -> void:
	var wild := lairs().filter(func(l): return not l.is_town())
	if wild.size() >= Defs.MAX_LAIRS:
		return
	for u in wild:
		var l: Lair = u
		var d := l.def_data()
		if l.level < Defs.LAIR_MAX_LEVEL or d.get("boss", false) or d.get("mark", false) or l.has_meta("mission") or not is_explored(Vector2i(l.pos)):
			continue
		if rng.randf() >= Defs.LAIR_SPREAD_CHANCE:
			continue
		var spot := MapGen.lair_spot(self, l.type_id, -1, 26.0, l.pos, Defs.LAIR_SPREAD_DIST[1], Defs.LAIR_SPREAD_DIST[0])
		if spot.x < 0:
			continue
		var young := add_lair(l.type_id, spot)
		stats["lairs_spread"] = int(stats.get("lairs_spread", 0)) + 1
		# The company knows the parent, so it hears of the offspring even out in the fog.
		_lair_news(young, "lair_spread", {"lair": l.display_name, "region": region_name_at(young.pos)}, true)
		return   # one a day is plenty

## A region with no lairs left settles down after a few days: the Chronicle says so, and its
## villages grow faster for as long as it lasts.
func _update_regions() -> void:
	for reg: Dictionary in regions:
		var rid: int = reg["id"]
		if rid == 0 or not reg["found"]:
			continue
		if not lairs_in(rid).is_empty() or hold_id != 0 and hold() != null and region_at(hold().pos) == rid:
			reg["quiet_days"] = 0
			reg["quiet"] = false
			continue
		reg["quiet_days"] = int(reg["quiet_days"]) + 1
		if not reg["quiet"] and int(reg["quiet_days"]) >= Defs.QUIET_DAYS:
			reg["quiet"] = true
			stats["regions_quieted"] = int(stats.get("regions_quieted", 0)) + 1
			chronicle("region_quiet", {"region": reg["name"]})

func _desert(h: Hero) -> void:
	chronicle("deserted", {"hero": h.full_name()})
	stats["desertions"] += 1
	_remove_hero_from_flags(h)
	h.alive = false
	Party.leave(self, h, "deserted")

## The warlord grows with the hold, keeping the same share of health.
func _level_boss(level: int) -> void:
	var b := boss()
	if b == null:
		return
	var d: Dictionary = Defs.MONSTERS[b.type_id]
	var mult := 1.0 + Defs.BOSS_LEVEL_UP * (level - 1)
	var ratio := b.hp_ratio()
	b.level = level
	b.max_hp = d["hp"] * mult
	b.hp = b.max_hp * ratio
	b.atk = d["atk"] * mult

## How many raiders the next warband brings.
func warband_size() -> int:
	var extra := maxi(0, day_number() - Defs.WARBAND_START_DAY) / Defs.WARBAND_GROWTH_DAYS
	return mini(Defs.WARBAND_MAX, Defs.WARBAND_BASE + extra)

## Blackspire Hold musters a warband at nightfall and sends it at the settlement nearest the hold.
func _send_warband() -> void:
	var h := hold()
	if h == null:
		return
	var target := _warband_target(h.pos)
	if target == null:
		return
	var n := warband_size()
	var sent := int(stats.get("warbands", 0))
	var lvl := mini(3, 1 + sent / Defs.WARBAND_LEVEL_EVERY)
	var hold_level := h.level
	h.level = lvl   # raiders spawn at the warband's level, not the hold's
	for i in n:
		var m := spawn_monster(h)
		h.spawned.erase(m.id)   # warbands don't count against the hold's garrison
		m.lair_id = 0
		m.warband = true
		m.raiding = true
		m.march_id = target.id
		m.wander_to = m.pos
	h.level = hold_level
	stats["warbands"] = int(stats.get("warbands", 0)) + 1
	chronicle("warband", {"lair": h.display_name, "count": n, "target": target.display_name})
	fx("alert", target, {"text": "A warband of %d marches from %s on %s!" % [n, h.display_name, target.display_name], "tag": "warband"})

## Warbands go for the village or building nearest to where they stand, the castle last of all.
## Villages the company has never found are left alone, and when a warband musters at the hold
## it passes over anything closer than WARBAND_MIN_MARCH: those pay the warlord already, and a
## raid the company has no time to answer is no fun for anyone.
func _warband_target(from: Vector2) -> Building:
	var mustering := hold() != null and from.distance_to(hold().pos) < 3.0
	var best: Building = null
	var best_d := INF
	var near: Building = null
	var near_d := INF
	for b in buildings(false):
		if b.id == castle_id or (b.type_id == "village" and not b.visited):
			continue
		var d := from.distance_to(b.pos)
		if mustering and d < Defs.WARBAND_MIN_MARCH:
			if d < near_d:
				near_d = d
				near = b
			continue
		if d < best_d:
			best_d = d
			best = b
	if best == null:
		best = near
	return best if best != null else castle()

func _start_raids() -> void:
	if hold() != null and day_number() >= next_warband_day:
		next_warband_day = day_number() + Defs.WARBAND_EVERY
		_send_warband()
	for l in lairs():
		var lair: Lair = l
		# Undercrofts only raid once they've grown: until then their vermin keep to the cellars' mouth.
		if lair.level < (Defs.UNDERCROFT_RAID_LEVEL if lair.is_town() else 2) or rng.randf() > 0.15 + 0.1 * lair.level:
			continue
		# Nobody marches half a map for a raid, and a lair the company has never laid eyes on
		# hasn't noticed the company either: both keep to themselves.
		if not lair.is_town() and (not is_explored(Vector2i(lair.pos)) or nearest(lair.pos, buildings(false), Defs.RAID_RANGE) == null):
			continue
		var raiders := 0
		for mid in lair.spawned:
			var m: Monster = units.get(mid)
			if m != null and m.alive and raiders < lair.level - 1:
				m.raiding = true
				raiders += 1

# ---------------------------------------------------------------- movement & combat

## Moves a unit toward dest along an A* path. Returns true when it has arrived.
func move_unit(u: Unit, dest: Vector2, dt: float, arrive_dist := 0.35) -> bool:
	if u.pos.distance_to(dest) <= arrive_dist:
		u.path.clear()
		return true
	var goal_tile := Vector2i(dest)
	u.repath_timer -= dt
	if goal_tile != u.path_goal and (u.repath_timer <= 0.0 or u.path.is_empty()):
		var mt := u.move_type()
		var from := nearest_passable(Vector2i(u.pos), mt)
		var to := nearest_passable(goal_tile, mt)
		u.path = (hero_grid(mt) if u is Hero else grid_for(mt)).get_id_path(from, to)
		if not u.path.is_empty():
			u.path.remove_at(0)
		u.path_goal = goal_tile
		u.repath_timer = 0.6
	var step := u.speed * dt * float(season_data()["speed"])
	if u.has_buff("march", time):
		step *= Defs.MARCH_SPEED
	if not u.is_flying():
		match terrain_at(Vector2i(u.pos)):
			Defs.TERRAIN_FOREST:
				step *= Defs.FOREST_SLOW_MOUNTED if (u is Hero and u.is_mounted()) else Defs.FOREST_SLOW
			Defs.TERRAIN_MARSH:
				step *= Defs.MARSH_SLOW_MOUNTED if (u is Hero and u.is_mounted()) else Defs.MARSH_SLOW
			Defs.TERRAIN_ROAD:
				step *= Defs.ROAD_SPEED
	var next := dest
	if u.path.size() > 1:
		next = Vector2(u.path[0]) + Vector2(0.5, 0.5)
		if u.pos.distance_to(next) < 0.2:
			u.path.remove_at(0)
			next = Vector2(u.path[0]) + Vector2(0.5, 0.5) if u.path.size() > 1 else dest
	elif u.path.size() == 1:
		u.path.clear()
	u.pos = u.pos.move_toward(next, step)
	return u.pos.distance_to(dest) <= arrive_dist

func in_range(a: Unit, b: Unit) -> bool:
	return a.pos.distance_to(b.pos) <= a.attack_range + b.radius

## Moves toward a target and attacks it when in range.
func engage(a: Unit, target: Unit, dt: float) -> void:
	if in_range(a, target):
		a.path.clear()
		if a.cd_timer <= 0.0:
			a.cd_timer = a.cooldown * Skills.haste(self, a)
			if a is Hero and Skills.on_swing(self, a, target):
				return
			var at := target.pos
			strike(a, target, a.atk)
			if a is Hero and a.weapon == "axe":
				_axe_splash(a, target, at)
	else:
		var stand := target.pos + (a.pos - target.pos).normalized() * (target.radius + a.attack_range * 0.8)
		move_unit(a, stand, dt, 0.2)

## An axe is a wide swing: every ordinary blow also catches the other foes standing beside the
## target, for a share of the damage. Each of them gets its own hit roll.
func _axe_splash(h: Hero, target: Unit, at: Vector2) -> void:
	for m in monsters():
		if m != target and m.alive and m.pos.distance_to(at) <= Defs.AXE_SPLASH_RADIUS:
			strike(h, m, h.atk * Defs.AXE_SPLASH_MULT, true)

## Sword wounds bleed: damage over time that armour doesn't stop, credited to whoever cut.
func _bleed(u: Unit, dt: float) -> void:
	if time >= u.bleed_until:
		if u.bleed_shown >= 0.5:
			fx("bleed", u, {"amount": int(round(u.bleed_shown))})
		u.bleed_stacks = 0
		u.bleed_shown = 0.0
		return
	var dmg := u.bleed_stacks * u.bleed_rate * dt
	var dealt := minf(dmg, maxf(u.hp, 0.0))
	u.hp -= dmg
	u.bleed_shown += dmg
	var by := get_unit(u.bleed_by)
	if by is Hero:
		u.damage_by[by.id] = u.damage_by.get(by.id, 0.0) + dmg
		if u is Monster:
			HeroAI.gain_partial_xp(self, by, (u as Monster).xp_value * Defs.HIT_XP_SHARE * dealt / u.max_hp)
	if u.bleed_shown >= 3.0 or u.hp <= 0.0:
		fx("bleed", u, {"amount": maxi(1, int(round(u.bleed_shown)))})
		u.bleed_shown = 0.0
	if u.hp <= 0.0:
		_kill(u, by)

## `glancing` marks the side blows of an axe swing: they cost the weapon no wear and don't draw
## the foe's attention, so a swing doesn't pull a whole pack onto the swinger.
func strike(a: Unit, target: Unit, amount: float, glancing := false) -> void:
	if not target.alive or amount <= 0.0:
		return
	var tri := Defs.triangle(a.weapon, target.weapon)
	if not glancing:
		target.last_attacker_id = a.id
	if a is Hero and not glancing:
		_wear(a)
		_battle_cry(a, target)
	# Hit roll: accuracy minus dodge, nudged by the weapon triangle. Buildings and lairs can't dodge.
	# Side blows of an axe swing always land: they are a share of a blow that already hit.
	if not glancing and not (target is Building or target is Lair):
		var bond := support_rank_near(a) * Defs.SUPPORT_HIT - support_rank_near(target) * Defs.SUPPORT_DODGE
		if in_royal_presence(a):
			bond += Defs.MONARCH_HIT
		if in_royal_presence(target):
			bond -= Defs.MONARCH_DODGE
		bond += lionmane_aura(a)
		bond += Skills.hit_bonus(self, a) - Skills.dodge_bonus(self, target)
		bond += Mood.fight_bonus(a, target)
		var hit := clampf(a.acc - target.dodge + tri * Defs.TRIANGLE_HIT + bond, 5.0, 99.0)
		if rng.randf() * 100.0 >= hit:
			fx("miss", target, {"by": a.id, "weapon": a.weapon})
			if target is Hero and rng.randf() < 0.1:
				target.say(Chronicle.bark("dodge", {}, rng), 1.5)
			Skills.on_miss(self, a, target)
			return
	var armour := Defs.MAGIC_DEF_FACTOR if Defs.is_magic(a.weapon) else 0.5
	if a is Hero and a.weapon == "lance":
		armour = Defs.LANCE_ARMOUR_FACTOR
	var tdef := target.def + Skills.ward(self, target) + Powers.hold_def(self, target)
	var dmg := maxf(1.0, amount * (1.0 + tri * Defs.TRIANGLE_DAMAGE) - tdef * armour) * (1.0 if glancing else rng.randf_range(0.85, 1.15))
	dmg *= Skills.damage_mult(self, a, target)
	# Effective damage: bows against fliers, light against the undead.
	var eff := 1.0
	if a.weapon == "bow" and target.is_flying():
		eff = Defs.BOW_VS_FLYING
	elif a.weapon == "light" and target is Monster and Defs.is_undead(target.type_id):
		eff = Defs.LIGHT_VS_UNDEAD
	dmg *= eff
	var is_crit := false
	var crit_proof := target is Hero and (target as Hero).has_gear_power("no_crit")
	if a.crit > 0.0 and not glancing and not crit_proof and rng.randf() * 100.0 < a.crit + support_rank_near(a) * Defs.SUPPORT_CRIT:
		dmg *= Defs.CRIT_MULT
		is_crit = true
		if a is Hero:
			a.say(Chronicle.bark("crit", {}, rng), 1.5)
	var dealt := minf(dmg, maxf(target.hp, 0.0))
	target.hp -= dmg
	Skills.after_hit(a, dealt)
	fx("crit" if is_crit else "hit", target, {"amount": int(round(dmg)), "ally": target is Hero or target is Building or target is Caravan or target is Monarch or target is TaxCollector, "effective": eff > 1.0, "weapon": a.weapon, "by": a.id})
	if not glancing:
		target.last_attacker_id = a.id
		target.last_hit_time = time
	if a is Hero:
		# Side blows of an axe swing wound but earn no bounty credit (loot goes to everyone at the kill).
		if not glancing:
			target.damage_by[a.id] = target.damage_by.get(a.id, 0.0) + dmg
		# Every hit on a monster teaches something, not only the killing blow.
		if target is Monster:
			HeroAI.gain_partial_xp(self, a, (target as Monster).xp_value * Defs.HIT_XP_SHARE * dealt / target.max_hp)
	if target is Hero:
		HeroAI.on_hurt(self, target)
	if a is Hero and a.weapon == "sword" and not (target is Building or target is Lair):
		target.bleed_stacks = mini(target.bleed_stacks + 1, Defs.BLEED_MAX_STACKS)
		target.bleed_rate = a.atk * Defs.BLEED_ATK_SHARE
		target.bleed_until = time + Defs.BLEED_SECONDS
		target.bleed_by = a.id
	if target.hp <= 0.0:
		_kill(target, a)

func _kill(target: Unit, killer: Unit) -> void:
	target.alive = false
	target.hp = 0.0
	if target is Monster:
		_bond_over(target)
		_on_monster_killed(target, killer)
	elif target is Lair:
		_on_lair_destroyed(target)
	elif target is Hero:
		_on_hero_killed(target, killer)
	elif target is Monarch:
		_on_monarch_killed(target, killer)
	elif target is Building:
		_on_building_destroyed(target, killer)
	elif target is TaxCollector:
		_on_collector_killed(target, killer)
	elif target is Caravan:
		Trade.on_lost(self, target, killer)
	for f in active_flags():
		if f.target_id == target.id and f.type == "attack":
			var scene := {}
			for h in heroes_at_kill(target):
				scene[h.id] = 1.0
			_pay_flag(f, scene)
		elif f.target_id == target.id and f.type == "defend":
			_finish_defend(f)

## Heroes who share a kill: everyone alive outside a building within SPOILS_RANGE of the target,
## plus anyone who hurt it directly.
func heroes_at_kill(target: Unit) -> Array[Hero]:
	var out: Array[Hero] = []
	for h: Hero in heroes():
		if h.inside_id == 0 and h.pos.distance_to(target.pos) <= Defs.SPOILS_RANGE or target.damage_by.get(h.id, 0.0) > 0.0:
			out.append(h)
	return out

## Splits loot and xp equally among the heroes at the kill: everyone alive within SPOILS_RANGE of
## the target, plus anyone who hurt it directly (an archer shooting from afar). Damage doesn't
## matter and neither does the killing blow. The crown taxes the loot.
func _share_spoils(target: Unit, gold_amount: int, xp_amount: int) -> Array[Hero]:
	var out := heroes_at_kill(target)
	if out.is_empty():
		return out
	var w := 1.0 / out.size()
	for h in out:
		var g := int(round(gold_amount * w * (1.0 + h.skill_bonus("gold_pct"))))
		var crown := int(round(g * tax_rate))
		earn("loot_cut", crown)
		h.gold += g - crown
		h.gold_earned += g - crown
		HeroAI.gain_xp(self, h, int(ceil(xp_amount * (0.5 + 0.5 * w))))
	for i in out.size():
		for j in range(i + 1, out.size()):
			_change_relation(out[i].id, out[j].id, 7.0)
	return out

func _on_monster_killed(m: Monster, killer: Unit) -> void:
	stats["monster_kills"] += 1
	Missions.on_monster_killed(self, m)
	if is_boss(m):
		_on_boss_slain(m, killer)
	var lair: Lair = units.get(m.lair_id)
	if lair != null:
		lair.spawned.erase(m.id)
	var takers := _share_spoils(m, m.gold_value, int(round(m.xp_value * Defs.KILL_XP_SHARE)))
	_bury_foe(m)
	Powers.on_monster_killed(self, m, killer)
	var purse: int = m.get_meta("purse", 0)
	if purse > 0:
		var names: Array[String] = []
		for h in takers:
			names.append(h.display_name)
		stats["purses_recovered"] = int(stats.get("purses_recovered", 0)) + purse
		if not names.is_empty():
			chronicle("purse_recovered", {"heroes": _join(names), "gold": purse, "monster": m.display_name})
	var mon := monarch()
	if mon != null and not mon.inside and (killer == mon or m.last_attacker_id == mon.id or m.damage_by.size() > 0 and mon.pos.distance_to(m.pos) < Defs.MONARCH_AURA):
		monarch_gain_xp(m.xp_value if killer == mon else m.xp_value / 3)
		if killer == mon:
			mon.kills += 1
		for hid in m.damage_by:
			var h: Hero = units.get(hid)
			if h != null and h.alive:
				h.loyalty = minf(100.0, h.loyalty + Defs.MONARCH_LOYALTY)
	if m.elite:
		_on_elite_slain(m, killer, takers)
	if killer is Hero and rng.randf() < Defs.PROMO_DROP_MONSTER * m.level:
		give_item(killer, _roll_promo_item(), "dropped by a %s" % m.display_name)
	if killer is Hero:
		killer.kills += 1
		killer.morale = minf(100.0, killer.morale + 3.0)
		if rng.randf() < 0.3:
			killer.say(Chronicle.bark("kill", {}, rng))
		HeroAI.on_kill(self, killer, m)
		_check_titles(killer)

## Slaying the warlord wins the level. Spoils and bounties are paid first, so the heroes get their due.
func _on_boss_slain(m: Monster, killer: Unit) -> void:
	TownLife.celebrate(self, "boss", "the fall of %s" % m.display_name)
	var names: Array[String] = []
	var is_dragon := dragon_awake and m.type_id == String(act_data().get("dragon", ""))
	for hid in m.damage_by:
		var h: Hero = units.get(hid)
		if h != null and h.alive:
			names.append(h.display_name)
			note(h, "Stood against %s at %s, and won." % [m.display_name, hold_name() if hold_name() != "" else act_data()["place"]])
			h.morale = 100.0
			HeroAI.feel(self, h, "boss")
	if killer is Hero:
		_give_title(killer, "the Dragonslayer" if is_dragon else String(act_data().get("bane", "the Warlord's Bane")))
	var heroes_text := _join(names) if not names.is_empty() else "the defenders"
	var killer_text := killer.display_name if killer != null else "fate"
	if is_dragon:
		chronicle("dragon_slain", {"boss": m.display_name, "heroes": heroes_text, "killer": killer_text})
		end_campaign("slay")
		return
	chronicle("boss_slain", {"boss": m.display_name, "heroes": heroes_text, "killer": killer_text})
	if act_data().has("dragon"):
		_wake_dragon()
		return
	_win_act("Victory on day %d! %s has fallen." % [day_number(), m.display_name])

func _win_act(reason: String) -> void:
	TownLife.celebrate(self, "victory", "the victory")
	victory = true
	game_over_reason = reason
	game_over = true
	if is_final_act() and ending == "":
		ending = "slay"

## Morvaunt wakes at the gate once the Steward falls. She becomes the act's boss: she holds the
## gate like the warlords did, and the company can slay, pay or hire her.
func _wake_dragon() -> void:
	var den := Lair.new()   # she has no lair of her own; this only places and levels her
	den.pos = gate_pos if gate_pos.x >= 0.0 else castle().pos + Vector2(40, 0)
	den.level = 1
	var d := spawn_monster(den, String(act_data()["dragon"]))
	d.lair_id = 0
	d.pos = Vector2(nearest_passable(Vector2i(den.pos))) + Vector2(0.5, 0.5)
	d.home = d.pos
	d.wander_to = d.pos
	d.radius = 0.7
	boss_id = d.id
	dragon_awake = true
	stats["dragon_day"] = day_number()
	chronicle("dragon_wakes", {"boss": d.display_name})
	fx("alert", d, {"text": "%s wakes, and asks who is paying." % d.display_name})

## Whether the company can end the campaign this way now: "" if so, or why not.
func can_settle(kind: String) -> String:
	if not dragon_awake or game_over or boss() == null:
		return "Morvaunt isn't awake."
	match kind:
		"pay":
			if gold < Defs.DEBT_PAY:
				return "Paying the debt takes %d gold." % Defs.DEBT_PAY
		"hire":
			if story_hero("elowen") == null:
				return "Only Princess Elowen can tear up the old contract, and she isn't with the company."
			if gold < hire_cost():
				return "Hiring the Hoard-Mother takes %d gold." % hire_cost()
		_:
			return "Unknown terms."
	return ""

## What hiring Morvaunt costs: less with Elowen's charter in hand (the side mission "Elowen's Charter").
func hire_cost() -> int:
	return Defs.DEBT_HIRE - (Defs.CHARTER_DISCOUNT if bool(story.get("charter", false)) else 0)

## Pays or hires the dragon, ending the campaign. Returns true if it worked.
func settle(kind: String) -> bool:
	if can_settle(kind) != "":
		return false
	spend("debt", Defs.DEBT_PAY if kind == "pay" else hire_cost())
	var d := boss()
	for f in active_flags():
		if f.target_id == d.id:
			refund("bounties", f.reward)   # no need for a bounty on someone you've hired
			_close_flag(f)
	chronicle("debt_" + kind, {"boss": d.display_name})
	if kind == "hire":
		d.alive = false   # she leaves the gate to take up her post at the fort
	end_campaign(kind)
	return true

func end_campaign(kind: String) -> void:
	ending = kind
	victory = true
	game_over = true
	game_over_reason = "%s, day %d." % [Defs.ENDINGS[kind]["title"], day_number()]

## A story hero (Defs.ACTS "joins") who is with the company and alive, or null.
func story_hero(key: String) -> Hero:
	for h in heroes():
		if String(h.get_meta("story", "")) == key:
			return h
	return null

## Signs on a story hero for free, at the fort.
func add_story_hero(j: Dictionary) -> Hero:
	var cls: String = j["class"]
	var h := Hero.new()
	h.id = _new_id()
	h.kind = "hero"
	h.type_id = cls
	h.display_name = String(j["name"])
	h.recruited_day = day()
	h.radius = 0.35
	h.traits = _roll_traits(cls)
	if not h.traits.has("loyal"):
		h.traits.append("loyal")
	h.roll_growth(rng)
	h.level = int(j.get("level", 1))
	h.promoted = bool(j.get("promoted", false))
	h.max_hp = 1.0
	h.hp = 1.0
	var allowed: Array = Defs.HERO_CLASSES[cls].get("weapons", [])
	h.weapon_item = "steel_" + str(allowed[0]) if not allowed.is_empty() else ""
	if h.weapon_item != "" and not Defs.WEAPONS.has(h.weapon_item):
		h.weapon_item = "iron_" + str(allowed[0])
	h.weapon_uses = Hero.max_uses(h.weapon_item)
	h.give_iron_kit()
	h.recompute_stats()
	h.hp = h.max_hp
	h.pos = castle().pos + Vector2(rng.randf_range(-1.5, 1.5), 2.4)
	h.last_pos = h.pos
	h.loyalty = 90.0
	h.morale = 80.0
	h.think_timer = rng.randf() * 0.5
	h.set_meta("story", String(j["key"]))
	units[h.id] = h
	var joined := "joins_" + String(j["key"])
	if j["key"] == "ysolde" and bool(story.get("ysolde_by_letter", false)):
		joined += "_letter"   # she came over for the letter, not for a clean record
	chronicle(joined, {"hero": h.display_name})
	note(h, "Joined the company in %s." % act_data()["place"])
	return h

## The next act of the campaign: a new map, with the Captain, the best heroes, the war chest,
## the company's research and its memories carried over from the act just won.
static func next_act(prev: World) -> World:
	var w := World.new()
	w.story = prev.story.duplicate(true)
	if prev.act == 3:
		# Ysolde joins if every village was kept standing. With the letter delivered (the side
		# mission "A Letter for Ysolde") she forgives one.
		var lost := int(prev.stats.get("villages_lost", 0))
		var letter := bool(prev.story.get("ysolde_letter", false))
		w.story["ysolde"] = lost == 0 or (letter and lost <= Defs.YSOLDE_LETTER_VILLAGES)
		w.story["ysolde_by_letter"] = lost > 0 and bool(w.story["ysolde"])
	var totals := prev.campaign.duplicate()
	totals["days"] = int(totals.get("days", 0)) + prev.day_number()
	for k in ["monster_kills", "lairs_cleared", "hero_deaths", "bounties_paid", "recruits", "missions_done"]:
		totals[k] = int(totals.get(k, 0)) + int(prev.stats.get(k, 0))
	w.campaign = totals
	w.setup(prev.seed_value + 7919 * (prev.act + 1), prev.act + 1)
	# A rehire still on the road when the act ended is called off, and the fee comes back.
	var refund := 0
	for e: Dictionary in prev.roll:
		if bool(e.get("coming", false)):
			refund += World.rehire_cost(e)
	w.gold = maxi(prev.gold + refund, Defs.ACT_START_GOLD)
	w.tax_rate = prev.tax_rate
	w.research_done.assign(prev.research_done)
	w.fallen = prev.fallen.duplicate(true)
	var pm := prev.get_unit(prev.monarch_id)
	var mon := w.monarch()
	if pm is Monarch and mon != null:
		mon.level = (pm as Monarch).level
		mon.xp = (pm as Monarch).xp
		mon.kills = (pm as Monarch).kills
		mon.recompute_stats()
		mon.hp = mon.max_hp
	prev.ensure_uids()
	w.next_uid = prev.next_uid
	w.wagon_pending.assign(prev.wagon_pending)
	w._carry_heroes(prev)
	w._fill_roll(prev)
	return w

## Which heroes march on by default: every story hero, and the best of the rest, as many as
## march_limit() allows.
static func veterans_of(prev: World) -> Array:
	return prev.story_heroes() + prev.muster_candidates().slice(0, prev.march_limit())

## Which heroes march on: the default pick, or the Captain's own from the muster screen.
static func marchers_of(prev: World) -> Array:
	if not prev.march_picked:
		return World.veterans_of(prev)
	var picked: Array = prev.muster_candidates().filter(func(h): return prev.march_pick.has(h.id))
	return prev.story_heroes() + picked.slice(0, prev.march_limit())

## Story heroes always march on, and don't count toward the limit.
func story_heroes() -> Array:
	return heroes().filter(func(h): return h.has_meta("story"))

## Everyone else who could march on, best first: level, with promotion worth ten.
func muster_candidates() -> Array:
	var rest: Array = heroes().filter(func(h): return not h.has_meta("story"))
	rest.sort_custom(func(a, b): return (a.level + (10 if a.promoted else 0)) > (b.level + (10 if b.promoted else 0)))
	return rest

## How many heroes, story heroes aside, may march on at the end of an act.
func march_limit() -> int:
	return Defs.VETERANS + (1 if has_research("long_march") else 0)

## The ids the muster screen shows as ticked.
func march_pick_ids() -> Array[int]:
	var out: Array[int] = []
	for h in (World.marchers_of(self) if act_won() else World.veterans_of(self)):
		if not h.has_meta("story"):
			out.append(h.id)
	return out

## Ticks or unticks a hero on the muster screen. Returns false if the limit is reached.
func toggle_march(hero_id: int) -> bool:
	var ids := march_pick_ids()
	if ids.has(hero_id):
		ids.erase(hero_id)
	else:
		var h := get_unit(hero_id)
		if not (h is Hero) or not h.alive or h.has_meta("story") or ids.size() >= march_limit():
			return false
		ids.append(hero_id)
	march_pick = ids
	march_picked = true
	return true

## Gives every hero a stable id, so the Roll can remember who is friends with whom.
func ensure_uids() -> void:
	for h: Hero in heroes():
		if h.uid == 0:
			h.uid = next_uid
			next_uid += 1

func _carry_heroes(prev: World) -> void:
	var picked := World.marchers_of(prev)
	var new_ids := {}
	var made: Array[Hero] = []
	for old: Hero in picked:
		var h := SaveGame._make_unit(SaveGame._unit_data(old)) as Hero
		h.id = _new_id()
		new_ids[old.id] = h.id
		made.append(h)
	for i in made.size():
		var h := made[i]
		var rel := {}
		for oid in h.relations:
			if new_ids.has(oid):
				rel[new_ids[oid]] = h.relations[oid]
		_far_bonds_from(prev, h, new_ids)
		h.relations = rel
		_arrive(h, i, made.size())
		h.loyalty = minf(100.0, h.loyalty + Defs.MARCH_LOYALTY)
		h.thought = "Marched on to %s." % act_data()["place"]
		units[h.id] = h
		note(h, "Marched on to %s." % act_data()["place"])
	Party.carry(prev, self, new_ids)
	if prev.act == 2:
		# Old Hask's death weighs on the heroes who knew him.
		for h in made:
			h.morale = maxf(0.0, h.morale - 20.0)
	if not made.is_empty():
		chronicle("veterans", {"heroes": _join(made.map(func(h): return h.display_name))})

## A hero joining this act from elsewhere (marching on, or off the Roll) starts fresh at the fort:
## no guild, party, bounty or errand, full health, and a spot in a ring around the Fort.
func _arrive(h: Hero, i: int, n: int) -> void:
	var c := castle().pos
	h.guild_id = 0
	h.party_id = 0
	h.flag_id = 0
	h.goal = "idle"
	h.goal_target = 0
	h.goal_score = 0.0
	h.inside_id = 0
	h.busy_timer = 0.0
	h.think_timer = rng.randf() * 0.5
	h.path.clear()
	h.path_goal = Vector2i(-999, -999)
	h.fears = {}
	h.damage_by = {}
	h.last_attacker_id = 0
	h.last_hit_time = -100.0
	h.fatigue = 0.0
	h.trouble_day = -1
	h.trained_day = -1
	h.recruited_day = 0.0
	h.cd_timer = 0.0
	h.buffs = {}
	h.skill_ready = {}
	h.remove_meta("stuck_for")
	h.recompute_stats()
	h.hp = h.max_hp
	h.pos = Vector2(nearest_passable(Vector2i(c + Vector2.from_angle(TAU * i / maxf(1.0, n)) * 2.6))) + Vector2(0.5, 0.5)
	h.last_pos = h.pos

# ---------------------------------------------------------------- the Veterans' Roll

## Bonds a hero has with heroes who aren't in this act (stable id -> relation), kept so that a
## friend rehired later still knows them. Adds the hero's bonds with anyone in prev who didn't
## come along.
func _far_bonds_from(prev: World, h: Hero, new_ids: Dictionary) -> void:
	var far: Dictionary = (h.get_meta("far_bonds", {}) as Dictionary).duplicate()
	for oid in h.relations:
		if new_ids.has(oid):
			continue
		var other := prev.get_unit(int(oid))
		if other is Hero and (other as Hero).uid != 0:
			far[(other as Hero).uid] = h.relations[oid]
	if far.is_empty():
		h.remove_meta("far_bonds")
	else:
		h.set_meta("far_bonds", far)

## After the march: the heroes left behind join the Roll, which keeps its cap.
func _fill_roll(prev: World) -> void:
	for e: Dictionary in prev.roll:
		var ne := e.duplicate(true)
		ne["coming"] = false
		roll.append(ne)
	var marched := {}
	for h in World.marchers_of(prev):
		marched[(h as Hero).uid] = true
	var left: Array[String] = []
	for h: Hero in prev.muster_candidates():
		if marched.has(h.uid):
			continue
		roll.append(World.roll_entry(prev, h, marched))
		left.append(h.display_name)
	if not left.is_empty():
		chronicle("roll_left", {"heroes": _join(left), "count": left.size()})
	while roll.size() > Defs.ROLL_MAX:
		var low := 0
		for i in roll.size():
			if int(roll[i]["level"]) < int(roll[low]["level"]):
				low = i
		var gone: Dictionary = roll[low]
		roll.remove_at(low)
		_send_legendaries(gone)
		chronicle("roll_full", {"hero": gone["name"]})

## A Roll entry for a hero left behind. marched: the stable ids of the heroes who march on.
static func roll_entry(prev: World, h: Hero, marched: Dictionary) -> Dictionary:
	var bonds: Dictionary = (h.get_meta("far_bonds", {}) as Dictionary).duplicate()
	for oid in h.relations:
		var other := prev.get_unit(int(oid))
		if other is Hero and (other as Hero).uid != 0:
			bonds[(other as Hero).uid] = h.relations[oid]
	for ouid in bonds:
		# A friend left behind thinks a little less of each friend who marched without them.
		if marched.has(ouid) and Defs.support_rank(float(bonds[ouid])) >= 1:
			bonds[ouid] = float(bonds[ouid]) - Defs.LEFT_BEHIND_COOL
	var data := SaveGame._unit_data(h).duplicate(true)
	return {"uid": h.uid, "name": h.display_name, "class": h.type_id, "level": h.level, "promoted": h.promoted,
		"left_act": prev.act, "coming": false, "bonds": bonds, "data": data}

static func rehire_cost(e: Dictionary) -> int:
	return int(e["level"]) * Defs.ROLL_FEE_PER_LEVEL + (Defs.ROLL_FEE_PROMOTED if bool(e["promoted"]) else 0)

func roll_find(uid: int) -> Dictionary:
	for e: Dictionary in roll:
		if int(e["uid"]) == uid:
			return e
	return {}

## Why this veteran can't be rehired right now, or "" if they can.
func can_rehire(uid: int) -> String:
	var e := roll_find(uid)
	if e.is_empty():
		return "Nobody by that name is on the Roll."
	if game_over:
		return "The act is over."
	if bool(e["coming"]):
		return "%s is already on the road and arrives at dawn." % e["name"]
	var cost := World.rehire_cost(e)
	if gold < cost:
		return "Needs %d gold." % cost
	return ""

## Pays a veteran's fee. They set out at once and reach the Fort at the next dawn.
func rehire(uid: int) -> bool:
	if can_rehire(uid) != "":
		return false
	var e := roll_find(uid)
	gold -= World.rehire_cost(e)
	e["coming"] = true
	return true

## Lets a veteran go for good. Their legendary pieces go to the Trading Wagon.
func release(uid: int) -> bool:
	var e := roll_find(uid)
	if e.is_empty() or bool(e["coming"]):
		return false
	roll.erase(e)
	_send_legendaries(e)
	chronicle("roll_released", {"hero": e["name"]})
	return true

## The legendary pieces a Roll entry holds, worn or carried.
static func roll_legendaries(e: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var props: Dictionary = e["data"]["props"]
	var gear: Dictionary = props.get("gear_slots", {})
	var items: Array = gear.values() + Array(props.get("bag", []))
	var wpn: String = props.get("weapon_item", "")
	if wpn != "":
		items.append(wpn)
	for it: String in items:
		if World.item_rarity(it) == "legendary":
			out.append(it)
	return out

func _send_legendaries(e: Dictionary) -> void:
	wagon_pending.append_array(World.roll_legendaries(e))

## Dawn: rehired veterans reach the Fort, and released legendaries reach the Wagon.
func _roll_dawn() -> void:
	var arriving: Array = roll.filter(func(e): return bool(e["coming"]))
	for i in arriving.size():
		var e: Dictionary = arriving[i]
		roll.erase(e)
		var h := SaveGame._make_unit(e["data"]) as Hero
		h.id = _new_id()
		h.relations = {}
		var far := {}
		var bonds: Dictionary = e["bonds"]
		for ouid in bonds:
			var other := _hero_by_uid(int(ouid))
			if other == null:
				far[ouid] = bonds[ouid]
				continue
			h.relations[other.id] = bonds[ouid]
			other.relations[h.id] = bonds[ouid]
			if other.has_meta("far_bonds"):
				(other.get_meta("far_bonds") as Dictionary).erase(e["uid"])
		if far.is_empty():
			h.remove_meta("far_bonds")
		else:
			h.set_meta("far_bonds", far)
		_arrive(h, i, arriving.size())
		h.loyalty = Defs.REHIRE_LOYALTY
		h.thought = "Back from the Veterans' Roll."
		units[h.id] = h
		note(h, "Rejoined the company in %s, off the Veterans' Roll." % act_data()["place"])
		chronicle("roll_rejoins", {"hero": h.display_name})
	if has_wagon():
		for it in wagon_pending:
			wagon.append({"item": it, "seller_id": -1, "price": int(Hero.item_value(it) * 0.8), "uses": -1})
		wagon_pending.clear()

func _hero_by_uid(uid: int) -> Hero:
	for h: Hero in heroes():
		if h.uid == uid:
			return h
	return null


func _on_lair_destroyed(l: Lair) -> void:
	TownLife.celebrate(self, "lair", "the fall of the %s" % l.display_name)
	stats["lairs_cleared"] += 1
	if l.is_town():
		next_undercroft_day = maxi(next_undercroft_day, day_number() + Defs.UNDERCROFT_REOPEN_DAYS)
	if l.id == hold_id:
		chronicle("hold_razed", {"lair": l.display_name, "boss": boss().display_name if boss() != null else "the warlord"})
	if vault_ids.has(l.id):
		vault_ids.erase(l.id)
		marks_recovered += 1
		chronicle("mark_recovered", {"lair": l.display_name, "found": marks_recovered, "total": marks_total})
		for hid in l.damage_by:
			var h: Hero = units.get(hid)
			if h != null and h.alive:
				note(h, "Recovered a Sovereign Mark from a %s." % l.display_name)
		if vault_ids.is_empty():
			_win_act("Victory on day %d! All %d Sovereign Marks are recovered." % [day_number(), marks_total])
	var spoils: int = l.def_data().get("spoils", 120)
	var heroes_in := _share_spoils(l, int(round(spoils * l.level * Shrines.lair_gold_mult(self))), 60 * l.level)
	var names: Array[String] = []
	for h in heroes_in:
		h.lairs_cleared += 1
		note(h, "Helped clear the %s." % l.display_name)
		if h.title == "":
			match l.type_id:
				"goblin_camp": _give_title(h, "Goblinbane")
				"wolf_den": _give_title(h, "Wolfsbane")
				"old_crypt": _give_title(h, "the Gravekeeper")
				"outlaw_hideout": _give_title(h, "the Sheriff")
				"undercroft": _give_title(h, "the Ratcatcher")
		names.append(h.display_name)
	if not l.has_meta("poached"):
		chronicle("lair_cleared", {"lair": l.display_name, "heroes": _join(names) if names.size() > 0 else "the fort's guard"})
	if not heroes_in.is_empty():
		var best: Hero = heroes_in[0]
		for h in heroes_in:
			if l.damage_by.get(h.id, 0.0) > l.damage_by.get(best.id, 0.0):
				best = h
		var thief: Hero = null
		for h in heroes_in:
			if h.type_id == "thief":
				thief = h
		if thief != null:
			var extra := int(spoils * l.level * Defs.THIEF_PILFER)
			thief.gold += extra
			thief.gold_earned += extra
			chronicle("thief_pilfer", {"hero": thief.display_name, "gold": extra, "lair": l.display_name})
		var promo_chance := (Defs.PROMO_DROP_LAIR + Defs.PROMO_DROP_LAIR_LEVEL * l.level) * (Defs.PROMO_DROP_THIEF_MULT if thief != null else 1.0)
		if rng.randf() < promo_chance:
			give_item(thief if thief != null else best, _roll_promo_item(), "found in the %s" % l.display_name)
		elif rng.randf() < Defs.LAIR_LOOT_CHANCE:
			var it := _roll_loot(Defs.LAIR_LOOT, best)
			if it != "":
				give_item(best, it, "found in the %s" % l.display_name)
	for mid in l.spawned:
		var m: Monster = units.get(mid)
		if m != null:
			m.lair_id = 0
	for t in building_tiles.keys():
		if building_tiles[t] == l.id:
			building_tiles.erase(t)

## A hero squaring up to something new shouts about it, now and then.
func _battle_cry(h: Hero, target: Unit) -> void:
	if h.fight_target_id == target.id:
		return
	h.fight_target_id = target.id
	if time - h.battle_cry_time < Defs.BATTLE_CRY_COOLDOWN or rng.randf() >= Defs.BATTLE_CRY_CHANCE:
		return
	h.battle_cry_time = time
	var line := VoiceLines.pick(h, "fight", rng)
	if not line.is_empty():
		h.say(line["text"], 2.0)
	fx("engage", h, {"line": line.get("key", ""), "name": h.display_name})

## Heroes who brought something down together like each other a little more.
func _bond_over(target: Unit) -> void:
	var ids: Array = target.damage_by.keys().filter(func(id): return units.has(id) and units[id].alive)
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			_change_relation(ids[i], ids[j], Defs.SHARED_FIGHT_BOND)

func _on_hero_killed(h: Hero, killer: Unit) -> void:
	TownLife.mourn(self, "hero")
	stats["hero_deaths"] += 1
	note(h, "Fell to %s." % (("a " + killer.display_name) if killer is Monster else "misfortune"))
	fallen.append({"name": h.full_name(), "class": h.class_title(), "type": h.type_id, "level": h.level,
		"day": day_number(), "killer": killer.display_name if killer else "misfortune",
		"kills": h.kills, "history": h.history.duplicate()})
	chronicle("hero_died", {"hero": h.full_name(), "killer": killer.display_name if killer else "misfortune"})
	fx("died", h, {"name": h.display_name, "type": h.type_id, "line": VoiceLines.pick(h, "die", rng).get("key", "")})
	_estate_sale(h)
	_bury(h)
	Mood.on_hero_death(self, h, killer)
	_remove_hero_from_flags(h)
	Party.leave(self, h, "died")
	for o in heroes():
		var other: Hero = o
		if other.relation(h.id) > 30.0:
			other.morale = maxf(0.0, other.morale - 30.0)
			other.say(Chronicle.bark("grieve", {}, rng), 4.0)
			other.loyalty -= 5.0

func _on_building_destroyed(b: Building, killer: Unit) -> void:
	TownLife.mourn(self, "building")
	stats["buildings_lost"] += 1
	stats["coffers_lost"] = int(stats.get("coffers_lost", 0)) + b.coffer
	b.coffer = 0
	for t in building_tiles.keys():
		if building_tiles[t] == b.id:
			building_tiles.erase(t)
	if b.id == castle_id:
		chronicle("castle_lost", {})
		game_over_reason = "The fort has fallen on day %d." % day_number()
		game_over = true
		return
	if b.type_id == "village":
		stats["villages_lost"] = int(stats.get("villages_lost", 0)) + 1
		# A ruined village doesn't stay empty for long.
		chronicle("village_ruined", {"village": b.display_name})
		var l := add_lair("outlaw_hideout", b.tile)
		l.display_name = "Ruins of %s" % b.display_name
		return
	Shrines.on_destroyed(self, b)
	chronicle("building_lost", {"building": b.display_name})
	for hid in units:
		var u: Unit = units[hid]
		if u is Hero and u.inside_id == b.id:
			u.inside_id = 0

## A fallen hero's better gear: legendary pieces always reach the Wagon (or go back into the
## loot pool with no Wagon); each Steel or Silver piece has an even chance. The crown keeps the price.
func _estate_sale(h: Hero) -> void:
	var pieces: Array[String] = []
	for slot in h.gear_slots:
		pieces.append(h.gear_slots[slot])
	for it in h.bag:
		if Defs.GEAR.has(it):
			pieces.append(it)
	h.gear_slots.clear()
	for it in pieces:
		h.bag.erase(it)
		var tier: String = Defs.GEAR[it]["tier"]
		if tier == "iron" or not has_wagon():
			continue
		if tier == "legendary" or rng.randf() < Defs.ESTATE_GEAR_CHANCE:
			wagon.append({"item": it, "seller_id": -1, "price": int(Hero.item_value(it) * 0.8), "uses": -1})

func _remove_hero_from_flags(h: Hero) -> void:
	for f in active_flags():
		f.assigned.erase(h.id)
	h.flag_id = 0

func _change_relation(a_id: int, b_id: int, amount: float) -> void:
	var a: Hero = units.get(a_id)
	var b: Hero = units.get(b_id)
	if a == null or b == null:
		return
	var before := a.relation(b_id)
	a.change_relation(b_id, amount)
	b.change_relation(a_id, amount)
	var key := "%d-%d" % [mini(a_id, b_id), maxi(a_id, b_id)]
	var after := a.relation(b_id)
	var rank_before := Defs.support_rank(before)
	var rank_after := Defs.support_rank(after)
	if rank_after > rank_before:
		var letter: String = Defs.SUPPORT_LETTERS[rank_after]
		note(a, "Support %s with %s." % [letter, b.display_name])
		note(b, "Support %s with %s." % [letter, a.display_name])
		if rank_after >= 2 and not announced_pairs.has(key + letter):
			announced_pairs[key + letter] = true
			chronicle("support_" + letter.to_lower(), {"a": a.display_name, "b": b.display_name})
	if before < 50.0 and after >= 50.0 and not announced_pairs.has(key + "f"):
		announced_pairs[key + "f"] = true
		chronicle("friendship", {"a": a.display_name, "b": b.display_name})
	elif before > -40.0 and after <= -40.0 and not announced_pairs.has(key + "r"):
		announced_pairs[key + "r"] = true
		chronicle("rivalry", {"a": a.display_name, "b": b.display_name})

func _check_titles(h: Hero) -> void:
	if h.title != "":
		return
	if h.near_deaths >= 3:
		_give_title(h, "the Twice-Buried")
	elif h.kills >= 25:
		_give_title(h, "the Butcher")
	elif h.gold_earned >= 1000:
		_give_title(h, "the Well-Paid")
	elif h.rescues >= 3:
		_give_title(h, "the Lifeline")

func _give_title(h: Hero, title: String) -> void:
	h.title = title
	note(h, "Became known as %s %s." % [h.display_name, title])
	chronicle("title", {"hero": h.display_name, "name": h.display_name, "title": title})

# ---------------------------------------------------------------- per-unit updates

func _update_building(b: Building, dt: float) -> void:
	if b.type_id == "village" and not b.visited:
		var visitor := nearest(b.pos, heroes().filter(func(h): return h.inside_id == 0), b.radius + 1.6)
		if visitor != null:
			visit_village(visitor, b)
	if not b.built:
		b.build_progress += dt / float(b.def_data()["build_time"])
		b.hp = minf(b.max_hp, b.hp + b.max_hp * dt / float(b.def_data()["build_time"]))
		if b.build_progress >= 1.0:
			b.build_progress = 1.0
			b.built = true
			chronicle("built", {"building": b.display_name})
			fx("built", b)
		return
	if time - b.last_hit_time > 10.0:
		b.hp = minf(b.max_hp, b.hp + dt * 2.0)
	if b.atk > 0 and b.cd_timer <= 0.0:
		var target := nearest(b.pos, monsters(), b.attack_range + 0.5)
		if target != null:
			b.cd_timer = b.cooldown
			strike(b, target, b.atk)
			# Twin Crossbows: a second bolt at the next monster in range.
			if Fort.tower_shots(b) > 1:
				var second := nearest(b.pos, monsters().filter(func(m): return m != target and m.alive), b.attack_range + 0.5)
				if second != null:
					strike(b, second, b.atk)

func _update_lair(l: Lair, dt: float) -> void:
	l.spawned = l.spawned.filter(func(id): return units.has(id) and units[id].alive)
	l.spawn_timer += dt * float(season_data()["spawn"])
	var every: float = l.def_data()["spawn_every"] / (1.0 + 0.15 * (l.level - 1))
	if l.spawn_timer >= every:
		l.spawn_timer = 0.0
		if l.spawned.size() < l.max_monsters() and not Powers.lair_stilled(self, l):
			spawn_monster(l)
	if time - l.last_hit_time > 15.0:
		l.hp = minf(l.max_hp, l.hp + dt * 1.0)

func _kingdom_targets() -> Array:
	return units.values().filter(func(u): return u.alive and (
		(u is Hero and u.inside_id == 0) or u is Caravan or (u is TaxCollector and not u.inside) or (u is Building and u.type_id != "")))

## Everyone a monster might go for, worked out once a tick however many monsters are looking.
## On a big map with a lair in every region, each monster sifting every unit for itself was
## most of what the simulation did.
var _prey: Array = []
var _purses: Array = []
var _prey_time: float = -1.0

func _prey_now() -> Array:
	if _prey_time != time:
		_prey_time = time
		_prey = units.values().filter(func(u): return u.alive and not u.has_buff("vanish", time) and (
			(u is Hero and u.inside_id == 0) or u is Caravan or (u is Monarch and not u.inside) or (u is TaxCollector and not u.inside)))
		_purses = _prey.filter(func(u): return u is TaxCollector and u.carrying > 0)
	return _prey

func _update_monster(m: Monster, dt: float) -> void:
	var home := get_unit(m.lair_id)
	# A monster with no lair keeps to its post if it has one (side-mission bands), else to where it stands.
	var home_pos: Vector2 = home.pos if home != null else (m.home if m.home.x >= 0.0 else m.wander_to)
	var lord := is_boss(m)
	if lord:
		home_pos = m.home
		# The warlord catches their breath between fights, as long as the hold still stands.
		if hold() != null and time - m.last_hit_time > 10.0:
			m.hp = minf(m.max_hp, m.hp + m.max_hp * Defs.BOSS_REGEN * dt)
	m.think_timer -= dt
	if m.think_timer <= 0.0:
		m.think_timer = 0.5
		var aggro := 7.0 if is_night() else 5.0
		if lord:
			aggro = Defs.BOSS_AGGRO
		var target: Unit = null
		# Fight back against whoever hit us recently.
		var attacker := get_unit(m.last_attacker_id)
		if attacker != null and attacker.alive and time - m.last_hit_time < 4.0 and not (attacker is Hero and attacker.inside_id != 0) and not (attacker is Monarch and attacker.inside):
			target = attacker
		if target == null:
			target = nearest(m.pos, _prey_now(), aggro)
			if target == null and not lord:
				# A heavy purse carries: monsters notice a laden collector from further off.
				target = nearest(m.pos, _purses, aggro + Defs.COLLECTOR_LURE)
		# Monsters from rival lairs that meet away from any hero settle it between themselves.
		if target == null and not lord and not m.warband and not m.raiding:
			target = _rival_near(m)
		if target == null and m.warband:
			var goal := get_unit(m.march_id)
			if goal == null or not goal.alive:
				goal = _warband_target(m.pos)
				m.march_id = goal.id if goal != null else 0
			target = goal
		elif target == null and m.raiding:
			var bs := buildings(false)
			var villages := bs.filter(func(b): return b.type_id == "village" or b.type_id == "waystation")
			# Things from under the town go for whatever is upstairs; the rest go for the villages.
			var town := home is Lair and (home as Lair).is_town()
			if town:
				bs = bs.filter(func(b): return b.id != castle_id)   # vermin raid the town, not the fort's walls
			target = nearest(home_pos, villages if not villages.is_empty() and not town else bs)
		if target == null and home != null and m.pos.distance_to(home_pos) < 3.0:
			target = null
		# Cellar vermin scatter from the fort's bolts rather than chew on its walls.
		if target != null and target.id == castle_id and home is Lair and (home as Lair).is_town():
			target = null
		# Leash: don't chase forever unless raiding.
		if target != null and not m.raiding and home != null and target.pos.distance_to(home_pos) > 14.0:
			target = null
		if lord and target != null and target.pos.distance_to(home_pos) > Defs.BOSS_LEASH:
			target = null
		m.target_id = target.id if target != null else 0
		if lord and target == null:
			m.wander_to = home_pos   # the warlord holds the gate
		elif target == null and m.pos.distance_to(m.wander_to) < 0.5 and rng.randf() < 0.3:
			# Some lairs have somewhere better to lurk than their own doorstep (outlaws watch the road).
			var lurk := home_pos
			if home is Lair and (home as Lair).haunt.x >= 0.0 and rng.randf() < Defs.HAUNT_SHARE:
				lurk = (home as Lair).haunt
			var reach := 2.5 if lurk != home_pos else 5.0
			# Now and then one wanders well beyond its doorstep, and meets whatever lives out there.
			if home != null and not lord and not m.warband and wild_rng.randf() < Defs.ROAM_CHANCE:
				lurk = home_pos
				reach = Defs.ROAM_RANGE
			m.wander_to = Vector2(nearest_passable(Vector2i(lurk + Vector2(rng.randf_range(-reach, reach), rng.randf_range(-reach, reach))))) + Vector2(0.5, 0.5)
	var t := get_unit(m.target_id)
	if t != null and t.alive and not (t is Hero and t.inside_id != 0) and not (t is Monarch and t.inside) and not (t is TaxCollector and t.inside):
		var was_hp := t.hp
		engage(m, t, dt)
		if t is Building and t.type_id == "village" and t.hp < was_hp and t.hp < t.max_hp * 0.5 and not t.has_meta("raided_day"):
			t.set_meta("raided_day", day_number())
			t.prosperity = maxf(0.3, t.prosperity - 0.3)
			chronicle("village_raided", {"village": t.display_name, "monster": m.display_name})
	else:
		var sp := m.speed
		m.speed = sp * 0.5
		move_unit(m, m.wander_to, dt)
		m.speed = sp

## A monster of a rival kind from another lair, close enough to pick a fight with. Only those with
## a lair to go home to brawl, and never the warlords or a band on a mission.
func _rival_near(m: Monster) -> Unit:
	var rivals: Array = Defs.RIVALS.get(m.type_id, [])
	if rivals.is_empty() or m.lair_id == 0:
		return null
	var best: Unit = null
	var best_d := Defs.RIVAL_RANGE
	for o in monsters():
		if o == m or o.lair_id == 0 or o.lair_id == m.lair_id or o.warband or is_boss(o) or not rivals.has(o.type_id):
			continue
		var d: float = o.pos.distance_to(m.pos)
		if d < best_d:
			best_d = d
			best = o
	if best == null or wild_rng.randf() > Defs.RIVAL_CHANCE:
		return null
	if m.target_id != best.id:
		stats["monster_brawls"] = int(stats.get("monster_brawls", 0)) + 1
		if is_explored(Vector2i(m.pos)) and day_number() - last_brawl_news >= Defs.BRAWL_NEWS_GAP:
			last_brawl_news = day_number()
			chronicle("monsters_brawl", {"a": m.display_name, "b": best.display_name})
	return best

func _update_flags(dt: float) -> void:
	for f in active_flags():
		var t := get_unit(f.target_id)
		if t != null and t.alive:
			f.tile = t.pos
		f.assigned = f.assigned.filter(func(id): return units.has(id) and units[id].alive and units[id].flag_id == f.id)
		if f.type == "defend":
			if t == null or not t.alive or day() >= f.expires_day:
				_finish_defend(f)
		elif f.type == "attack" and (t == null or not t.alive):
			_close_flag(f)
			refund("bounties", f.reward)
		elif f.type == "rescue":
			_update_rescue(f, t)

# ---------------------------------------------------------------- tax collectors

## Money a building takes in waits in its strongbox for a tax collector. The fort's own takings
## (heroes resting there, say) go straight into the war chest.
## `why` names the source for the ledger: "taxes" from villages, "trade" for what heroes spend.
func pay_in(b: Unit, amount: int, why: String = "trade") -> void:
	if why == "trade":
		amount = int(round(amount * Defs.TRADE_CROWN_SHARE))   # the rest pays for the stock, the ale and the staff
	if amount <= 0:
		return
	if b is Building and b.id != castle_id and b.alive:
		(b as Building).coffer += amount
		stats["coffers_in"] = int(stats.get("coffers_in", 0)) + amount
		stats["paid_in:" + why] = int(stats.get("paid_in:" + why, 0)) + amount
	else:
		earn("fort_takings", amount)

## The war chest's ledger. Every coin in or out of `gold` goes through one of these three, so the
## soak can say where the money came from and where it went (stats "in:<source>", "out:<sink>").
func earn(source: String, amount: int) -> void:
	gold += amount
	stats["in:" + source] = int(stats.get("in:" + source, 0)) + amount

func spend(sink: String, amount: int) -> void:
	gold -= amount
	stats["out:" + sink] = int(stats.get("out:" + sink, 0)) + amount

## Money that comes back unspent (a bounty nobody could claim) is taken off what was spent.
func refund(sink: String, amount: int) -> void:
	gold += amount
	stats["out:" + sink] = int(stats.get("out:" + sink, 0)) - amount

## The ledger as two dictionaries, {"in": {source: gold}, "out": {sink: gold}}.
func ledger() -> Dictionary:
	var out := {"in": {}, "out": {}}
	for k: String in stats:
		if k.begins_with("in:"):
			out["in"][k.substr(3)] = int(stats[k])
		elif k.begins_with("out:"):
			out["out"][k.substr(4)] = int(stats[k])
	return out

func collectors() -> Array:
	return units.values().filter(func(u): return u is TaxCollector and u.alive)

## Gold sitting in strongboxes around the map, waiting to be collected.
func uncollected() -> int:
	var n := 0
	for b in buildings(false):
		n += (b as Building).coffer
	return n

## Built buildings in town, the fort included and villages not: what makes the cellars stir.
func town_size() -> int:
	return buildings().filter(func(b): return b.type_id != "village" and b.type_id != "waystation").size()

func collectors_wanted() -> int:
	return mini(Defs.COLLECTORS_MAX, Defs.COLLECTORS_START + town_size() / Defs.COLLECTOR_PER_BUILDINGS)

func _door() -> Vector2:
	return castle().pos + Vector2(0, 2.2)

func _hire_collector() -> TaxCollector:
	var d: Dictionary = Defs.COLLECTOR
	var c := TaxCollector.new()
	c.id = _new_id()
	c.kind = "collector"
	# Named from the id rather than the dice, so hiring one doesn't shift the world's random rolls.
	c.display_name = "%s %s" % [Names.FIRST[(c.id * 7) % Names.FIRST.size()], Names.LAST[(c.id * 11) % Names.LAST.size()]]
	c.max_hp = d["hp"]
	c.hp = c.max_hp
	c.def = d["def"]
	c.dodge = d["dodge"]
	c.acc = d["acc"]
	c.speed = d["speed"]
	c.radius = 0.35
	c.pos = _door()
	c.wait = Defs.COLLECTOR_REST
	units[c.id] = c
	return c

## Replaces fallen collectors (after a day, for a fee) and hires more as the town grows.
func _staff_collectors() -> void:
	if time < next_collector_time or gold < Defs.COLLECTOR_HIRE_COST or castle() == null:
		return
	if collectors().size() >= collectors_wanted():
		return
	spend("collectors", Defs.COLLECTOR_HIRE_COST)
	var c := _hire_collector()
	chronicle("collector_hired", {"collector": c.display_name})

## The best strongbox to empty next: full ones first, near ones preferred, and none that another
## collector is already walking to or that has a monster prowling beside it.
func _next_stop(c: TaxCollector, from: Vector2) -> Building:
	var claimed := {}
	for o in collectors():
		if o != c and o.stop_id != 0:
			claimed[o.stop_id] = true
	var guarded := active_flags().any(func(f): return f.type == "defend" and f.target_id == c.id and not f.assigned.is_empty())
	# With the war chest nearly empty, the company can't afford to be careful.
	var desperate := gold < Defs.COLLECTOR_DESPERATE
	var best: Building = null
	var best_score := 0.0
	for x in buildings():
		var b: Building = x
		if b.coffer < Defs.COLLECTOR_MIN_PICKUP or claimed.has(b.id) or b.id == castle_id:
			continue
		if not guarded and float(b.get_meta("spooked_until", -1.0)) > time:
			continue
		if nearest(b.pos, monsters(), Defs.COLLECTOR_SAFE) != null:
			continue
		# Near a known lair, only for a strongbox worth the risk, unless someone is paid to watch them.
		if b.coffer < Defs.COLLECTOR_RISK_MIN and not guarded and not desperate:
			if nearest(b.pos, lairs().filter(func(l): return is_explored(Vector2i(l.pos))), Defs.COLLECTOR_LAIR_BERTH) != null:
				continue
		var score := float(b.coffer) / (1.0 + from.distance_to(b.pos) / 15.0)
		if score > best_score:
			best_score = score
			best = b
	return best

func _update_collector(c: TaxCollector, dt: float) -> void:
	var home := castle()
	if home == null:
		return
	if c.inside:
		c.hp = minf(c.max_hp, c.hp + c.max_hp * 0.05 * dt)
		c.wait -= dt
		if c.wait > 0.0:
			return
		var first := _next_stop(c, home.pos)
		if first == null:
			c.wait = 2.0
			return
		c.inside = false
		c.pos = _door()
		c.path.clear()
		c.stop_id = first.id
		c.state = "rounds"
		c.wait = 0.0
		return
	# Out on the rounds: run for the fort if anything comes close.
	var threat: Unit = null
	for x in monsters():
		var m: Monster = x
		# Bows and spells reach further: keep out of range, not just out of reach.
		var reach := maxf(Defs.COLLECTOR_SAFE if c.state == "fleeing" else Defs.COLLECTOR_FLEE, m.attack_range + 1.5)
		if is_explored(Vector2i(m.pos)) and m.pos.distance_to(c.pos) < reach:
			threat = m
			break
	if threat != null:
		if c.state != "fleeing":
			# Scared off: that strongbox can wait half a day, and the round is over.
			var spooked := get_unit(c.stop_id)
			if spooked != null:
				spooked.set_meta("spooked_until", time + Defs.DAY_LENGTH * 0.5)
			c.stop_id = 0
		c.state = "fleeing"
	elif c.state == "fleeing":
		c.state = "returning"
	match c.state:
		"fleeing", "returning":
			if move_unit(c, home.pos, dt, home.radius + 0.6):
				_bank(c)
		"rounds":
			var stop := get_unit(c.stop_id) as Building
			if stop == null or not stop.alive or stop.coffer <= 0:
				_after_stop(c)
				return
			if move_unit(c, stop.pos, dt, stop.radius + 0.7):
				c.wait += dt
				if c.wait >= Defs.COLLECTOR_STOP_TIME:
					c.wait = 0.0
					c.carrying += stop.coffer
					stop.coffer = 0
					_after_stop(c)

func _after_stop(c: TaxCollector) -> void:
	var next: Building = null
	if c.carrying < Defs.COLLECTOR_CARRY:
		next = _next_stop(c, c.pos)
	if next != null:
		c.stop_id = next.id
	else:
		c.stop_id = 0
		c.state = "returning"

func _bank(c: TaxCollector) -> void:
	if c.carrying > 0:
		earn("collected", c.carrying)
		stats["taxes_collected"] = int(stats.get("taxes_collected", 0)) + c.carrying
		fx("coins", castle(), {"amount": c.carrying})
	c.collected += c.carrying
	c.carrying = 0
	c.stop_id = 0
	c.inside = true
	c.state = "home"
	c.wait = Defs.COLLECTOR_REST
	c.path.clear()

func _on_collector_killed(c: TaxCollector, killer: Unit) -> void:
	TownLife.mourn(self, "collector")
	stats["collectors_lost"] = int(stats.get("collectors_lost", 0)) + 1
	next_collector_time = time + Defs.COLLECTOR_HIRE_DAYS * Defs.DAY_LENGTH
	var by := ("a " + killer.display_name) if killer != null else "misfortune"
	if c.carrying > 0 and killer is Monster:
		# The purse goes with whatever took it. Kill that, and the heroes find it.
		var m: Monster = killer
		m.gold_value += c.carrying
		m.set_meta("purse", int(m.get_meta("purse", 0)) + c.carrying)
		stats["purses_stolen"] = int(stats.get("purses_stolen", 0)) + c.carrying
		chronicle("collector_robbed", {"collector": c.display_name, "monster": by, "gold": c.carrying})
		fx("alert", m, {"text": "A %s has the tax collector's purse: %d gold. Put a bounty on it." % [m.display_name, c.carrying]})
	else:
		chronicle("collector_killed", {"collector": c.display_name, "monster": by})
		fx("alert", c, {"text": "Tax collector %s has fallen. A replacement will be hired by evening." % c.display_name})

# ---------------------------------------------------------------- undercrofts

func undercrofts() -> Array:
	return lairs().filter(func(l): return l.is_town())

## How many Undercrofts a town this size can have open at once.
func undercrofts_allowed() -> int:
	var n := 0
	var size := town_size()
	for at in Defs.UNDERCROFT_AT:
		if size >= int(at):
			n += 1
	return n

## Each morning, if the town has outgrown its cellars, one more opens somewhere in town.
func _open_undercroft() -> void:
	if day_number() < next_undercroft_day or undercrofts().size() >= undercrofts_allowed():
		return
	var spot := _town_spot()
	if spot.x < 0:
		return
	var l := add_lair("undercroft", spot)
	var near := nearest(l.pos, buildings().filter(func(b): return b.type_id != "village" and b.type_id != "waystation" and b.id != castle_id))
	if near != null:
		l.display_name = "Undercroft by the %s" % near.display_name
	next_undercroft_day = day_number() + 1
	for i in 2:
		spawn_monster(l)   # it doesn't open quietly
	stats["undercrofts"] = int(stats.get("undercrofts", 0)) + 1
	chronicle("undercroft_opened" if int(stats.get("undercrofts", 0)) == 1 else "undercroft_reopened", {"lair": l.display_name})
	fx("alert", l, {"text": "Something has dug up through the cellars: the %s." % l.display_name})

## A free, explored 2x2 spot among the town's buildings, or (-1, -1).
func _town_spot() -> Vector2i:
	var c := castle().pos
	var reach := 5.0
	for b in buildings():
		if b.type_id != "village" and b.type_id != "waystation":
			reach = maxf(reach, c.distance_to(b.pos) + 1.5)
	for attempt in 200:
		var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(4.0, reach)
		var t := Vector2i(p) - Vector2i(1, 1)
		if is_explored(t) and _footprint_free(t, 2, 1) and _reachable(Vector2i(c), t):
			return t
	return Vector2i(-1, -1)

# ---------------------------------------------------------------- the monarch

func monarch() -> Monarch:
	var m = units.get(monarch_id)
	return m if m != null and m.alive else null

func _make_monarch() -> void:
	var m := Monarch.new()
	m.id = _new_id()
	m.kind = "monarch"
	m.type_id = "monarch"
	m.display_name = "The Captain"
	m.weapon = Defs.MONARCH["weapon"]
	m.radius = 0.4
	m.recompute_stats()
	m.hp = m.max_hp
	m.pos = castle().pos
	units[m.id] = m
	monarch_id = m.id

## Sends the monarch out of the castle gate. Returns "" or why not.
func ride_out() -> String:
	var m := monarch()
	if m == null:
		return "There is no captain."
	if not m.inside:
		return "The Captain is already in the field."
	if m.hp < m.max_hp * 0.5:
		return "The Captain is still recovering."
	m.inside = false
	m.clear_orders()
	var c := castle()
	m.pos = Vector2(nearest_passable(Vector2i(c.pos + Vector2(0, c.radius + 1.0)))) + Vector2(0.5, 0.5)
	m.path.clear()
	chronicle("monarch_rides", {})
	return ""

func recall_monarch() -> void:
	var m := monarch()
	if m == null or m.inside:
		return
	m.clear_orders()
	m.returning = true

func order_monarch_move(p: Vector2) -> void:
	var m := monarch()
	if m == null or m.inside:
		return
	m.clear_orders()
	m.order_pos = p

func order_monarch_attack(t: Unit) -> void:
	var m := monarch()
	if m == null or m.inside or t == null or not t.alive or not (t is Monster or t is Lair):
		return
	m.clear_orders()
	m.order_target_id = t.id

func in_royal_presence(u: Unit) -> bool:
	if not (u is Hero):
		return false
	var m := monarch()
	return m != null and not m.inside and m.pos.distance_to(u.pos) <= Defs.MONARCH_AURA

func monarch_gain_xp(amount: int) -> void:
	var m := monarch()
	if m == null or amount <= 0:
		return
	m.xp += amount
	while m.xp >= Defs.xp_for_level(m.level):
		m.xp -= Defs.xp_for_level(m.level)
		m.level += 1
		m.recompute_stats()
		fx("level_up", m, {"level": m.level, "gains": {"HP": int(Defs.MONARCH["hp_up"]), "Atk": 1}})

func _update_monarch(m: Monarch, dt: float) -> void:
	var c := castle()
	if m.inside:
		if c != null:
			m.pos = c.pos
		m.hp = minf(m.max_hp, m.hp + m.max_hp * Defs.MONARCH_HEAL * dt)
		return
	if time - m.last_hit_time > 5.0:
		m.hp = minf(m.max_hp, m.hp + dt * 0.3)
	# Heroes nearby take heart.
	for h in heroes():
		if h.inside_id == 0 and h.pos.distance_to(m.pos) <= Defs.MONARCH_AURA:
			h.morale = minf(100.0, h.morale + Defs.MONARCH_MORALE * dt)
	var t := get_unit(m.order_target_id)
	if t != null and t.alive:
		engage(m, t, dt)
		return
	m.order_target_id = 0
	if m.returning:
		if c == null or move_unit(m, c.pos, dt, c.radius + 0.6):
			m.inside = true
			m.returning = false
			m.path.clear()
		return
	if m.order_pos.x >= 0.0:
		if move_unit(m, m.order_pos, dt, 0.4):
			m.order_pos = Vector2(-1, -1)
		return
	# Idle: stand up for yourself.
	var foe: Unit = null
	var attacker := get_unit(m.last_attacker_id)
	if attacker != null and attacker.alive and time - m.last_hit_time < 4.0:
		foe = attacker
	else:
		foe = nearest(m.pos, monsters(), Defs.MONARCH_AUTO_RANGE)
	if foe != null:
		engage(m, foe, dt)

func _on_monarch_killed(m: Monarch, killer: Unit) -> void:
	chronicle("monarch_fell", {"killer": killer.display_name if killer else "misfortune"})
	game_over_reason = "The Captain has fallen on day %d." % day_number()
	game_over = true

func rescue_flag_for(h: Unit) -> RewardFlag:
	for f in active_flags():
		if f.type == "rescue" and f.target_id == h.id:
			return f
	return null

func _update_rescue(f: RewardFlag, t: Unit) -> void:
	if t == null or not t.alive:
		refund("bounties", f.reward)
		_close_flag(f)
		return
	var h: Hero = t
	var home := h.inside_id != 0 or h.pos.distance_to(castle().pos) < Defs.RESCUE_HOME
	if not f.presence.is_empty() and home:
		_finish_rescue(f, h)
	elif f.presence.is_empty() and home and h.hp_ratio() > 0.6:
		# Made it back on their own before anyone arrived.
		refund("bounties", f.reward)
		_close_flag(f)
	elif day() >= f.expires_day:
		if f.presence.is_empty():
			refund("bounties", f.reward)
			_close_flag(f)
		else:
			_finish_rescue(f, h)

## A rescuer has reached the wounded hero: patch them up and turn them for home.
func reach_rescue(f: RewardFlag, rescuer: Hero, h: Hero) -> void:
	if f.presence.has(rescuer.id):
		return
	f.presence[rescuer.id] = 1.0
	if rescuer.potions > 0 and h.hp_ratio() < 0.7:
		rescuer.potions -= 1
		var amount := h.max_hp * Defs.RESCUE_POTION_HEAL
		h.hp = minf(h.max_hp, h.hp + amount)
		fx("heal", h, {"amount": int(amount)})
	h.say(Chronicle.bark("rescued", {"hero": rescuer.display_name}, rng), 3.0)
	if f.presence.size() == 1:
		HeroAI.go_home(self, h, "Being helped home by %s." % rescuer.display_name)

func _finish_rescue(f: RewardFlag, h: Hero) -> void:
	var names: Array[String] = []
	for hid in f.presence:
		var r: Hero = units.get(hid)
		if r != null and r.alive:
			names.append(r.display_name)
			r.rescues += 1
			_change_relation(r.id, h.id, Defs.RESCUE_BOND)
			note(r, "Rescued %s." % h.display_name)
			_check_titles(r)
	note(h, "Rescued by %s." % _join(names))
	stats["rescues"] = stats.get("rescues", 0) + 1
	var reward := f.reward
	_pay_flag(f, f.presence)
	if not names.is_empty():
		chronicle("rescued", {"heroes": _join(names), "hero": h.display_name, "reward": reward})

## Adds a line to a hero's history, for the roster.
func note(h: Hero, text: String) -> void:
	h.history.append("Day %d: %s" % [day_number(), text])
	if h.history.size() > Defs.HISTORY_MAX:
		h.history.remove_at(0)

## The best support rank this hero has with an ally standing close by (0 = none).
func support_rank_near(h: Unit) -> int:
	if not (h is Hero):
		return 0
	var best := 0
	for oid in h.relations:
		var rel: float = h.relations[oid]
		if rel < Defs.SUPPORT_RANKS[0]:
			continue
		var o: Unit = units.get(oid)
		if o != null and o.alive and o.pos.distance_to(h.pos) <= Defs.SUPPORT_RANGE:
			best = maxi(best, Defs.support_rank(rel))
	return best

func _finish_defend(f: RewardFlag) -> void:
	if not f.active:
		return
	var t := get_unit(f.target_id)
	var names: Array[String] = []
	for hid in f.presence:
		if units.has(hid) and units[hid].alive:
			names.append(units[hid].display_name)
	var reward := f.reward
	_pay_flag(f, f.presence)
	if not names.is_empty():
		chronicle("defend_done", {"building": t.display_name if t else "post", "heroes": _join(names), "reward": reward})

func complete_explore(f: RewardFlag, h: Hero) -> void:
	reveal(f.tile, 6.0)
	var reward := f.reward
	_pay_flag(f, {h.id: 1.0})
	HeroAI.feel(self, h, "discover")
	chronicle("explored", {"hero": h.display_name, "reward": reward})

func reveal(p: Vector2, r: float) -> void:
	var ri := int(ceil(r))
	var c := Vector2i(p)
	for y in range(c.y - ri, c.y + ri + 1):
		for x in range(c.x - ri, c.x + ri + 1):
			if x < 0 or y < 0 or x >= W or y >= H:
				continue
			if explored[y * W + x] == 0 and Vector2(x, y).distance_to(Vector2(c)) <= r:
				explored[y * W + x] = 1
				explored_count += 1

func _update_fog() -> void:
	for u in units.values():
		if not u.alive:
			continue
		if u is Hero:
			reveal(u.pos, u.sight + Shrines.night_sight(self))
		elif u is Building and u.built:
			reveal(u.pos, float(u.def_data().get("sight", 4)))
		elif u is Caravan or (u is TaxCollector and not u.inside):
			reveal(u.pos, 3.0)
		elif u is Monarch and not u.inside:
			reveal(u.pos, u.sight)
	_discover()

## Notes the landmarks the fog has lifted from and the regions a hero has first set foot in.
func _discover() -> void:
	for l: Dictionary in landmarks:
		if not l["found"] and is_explored(Vector2i(l["pos"])):
			l["found"] = true
			stats["landmarks_found"] = int(stats.get("landmarks_found", 0)) + 1
			var tenant := MapGen.landmark_tenant(self, l)
			if tenant != null:
				chronicle("landmark_found_held", {"landmark": l["name"], "region": region_data(l["region"])["name"], "lair": tenant.display_name})
			else:
				chronicle("landmark_found", {"landmark": l["name"], "region": region_data(l["region"])["name"]})
	for h in heroes():
		if h.inside_id != 0:
			continue
		var reg := region_data(region_at(h.pos))
		if not reg["found"]:
			reg["found"] = true
			chronicle("region_entered", {"hero": h.display_name, "region": reg["name"]})

func _cleanup() -> void:
	for id in units.keys():
		var u: Unit = units[id]
		if not u.alive and not (u is Hero):
			units.erase(id)
	# Dead heroes stay in a graveyard list for the Chronicle and UI.
	for id in units.keys():
		var u: Unit = units[id]
		if u is Hero and not u.alive:
			graveyard.append(u)
			units.erase(id)

var graveyard: Array = []
## Trading wagon listings: heroes sell loot to each other here. [{item, seller_id, price}]
var wagon: Array = []
## Extra path grids for heroes who fly, wade through water or climb mountains.
var move_grids: Dictionary = {}

## Presentation events for the view (damage numbers, level-ups). The sim never reads these.
## Each is {kind:String, id:int, pos:Vector2, ...}. Capped so a headless run doesn't grow it forever.
var fx_events: Array = []

func fx(kind: String, u: Unit, extra := {}) -> void:
	var e := {"kind": kind, "id": u.id, "pos": u.pos, "time": time}
	e.merge(extra)
	fx_events.append(e)
	if fx_events.size() > 200:
		fx_events = fx_events.slice(fx_events.size() - 100)

# ---------------------------------------------------------------- loot, items and the trading wagon

## One use off a hero's weapon; handles breaking.
func _wear(h: Hero) -> void:
	if h.weapon == "bow" and h.has_gear_power("bow_wear"):
		h.set_meta("bow_tick", not bool(h.get_meta("bow_tick", false)))
		if h.get_meta("bow_tick"):
			return   # the Everfull Quiver: every other shot costs the bow nothing
	var broke := h.wear_weapon()
	if broke == "":
		return
	stats["weapons_broken"] = stats.get("weapons_broken", 0) + 1
	fx("broke", h, {"text": Hero.item_name(broke)})
	h.say(Chronicle.bark("weapon_broke", {"item": Hero.item_name(broke)}, rng), 2.5)
	if item_rarity(broke) == "legendary":
		chronicle("legend_broke", {"hero": h.display_name, "item": Hero.item_name(broke)})

## Rolls a loot table for a hero. Returns an item key, or "" if the roll paid out gold or potions directly.
func _roll_loot(table: Array, h: Hero) -> String:
	var total := 0
	for row: Array in table:
		total += int(row[1])
	var r := rng.randi() % total
	var kind := ""
	for row: Array in table:
		r -= int(row[1])
		if r < 0:
			kind = row[0]
			break
	match kind:
		"gold":
			var g := rng.randi_range(80, 200)
			h.gold += g
			h.gold_earned += g
			fx("loot", h, {"text": "%d gold" % g, "rarity": "common"})
			return ""
		"potion":
			h.potions = mini(Defs.MAX_POTIONS + 1, h.potions + 2)
			fx("loot", h, {"text": "2 potions", "rarity": "common"})
			return ""
		"promo":
			return _roll_promo_item()
		"legendary":
			if rng.randf() < Defs.LEGENDARY_GEAR_SHARE:
				var piece := _roll_legendary_gear(h)
				if piece != "":
					return piece
			var keys := Defs.LEGENDARY.keys()
			return keys[rng.randi() % keys.size()]
	if kind in ["steel", "silver"] and rng.randf() < Defs.GEAR_LOOT_SHARE:
		return _roll_gear(kind, h)
	# A weapon of that tier. Usually a random type, sometimes one the finder can use.
	var types: Array = Defs.WEAPON_TYPES
	var own: Array = h.weapons_allowed()
	var t: String = own[rng.randi() % own.size()] if not own.is_empty() and rng.randf() < 0.35 else types[rng.randi() % types.size()]
	return "%s_%s" % [kind, t]

## A gear piece of a tier: one of the finder's own families some of the time, any family otherwise.
func _roll_gear(tier: String, h: Hero) -> String:
	var own: Array = h.gear_families().values()
	var all: Array = Defs.GEAR_FAMILIES.keys()
	var fam: String = own[rng.randi() % own.size()] if not own.is_empty() and rng.randf() < Defs.GEAR_OWN_FAMILY else all[rng.randi() % all.size()]
	return "%s_%s" % [tier, fam]

## A legendary piece nobody has yet, leaning toward the finder's families; "" if all are out.
func _roll_legendary_gear(h: Hero) -> String:
	var out := legendary_gear_out()
	var free: Array = Defs.LEGENDARY_GEAR.keys().filter(func(k): return not out.has(k))
	if free.is_empty():
		return ""
	var own: Array = h.gear_families().values()
	var mine: Array = free.filter(func(k): return own.has(Defs.LEGENDARY_GEAR[k]["family"]))
	if not mine.is_empty() and rng.randf() < Defs.GEAR_OWN_FAMILY:
		return mine[rng.randi() % mine.size()]
	return free[rng.randi() % free.size()]

## Legendary pieces that are worn, carried or listed right now. One of each per reign.
func legendary_gear_out() -> Dictionary:
	var out := {}
	for u in heroes():
		var h: Hero = u
		for slot in h.gear_slots:
			if Defs.LEGENDARY_GEAR.has(h.gear_slots[slot]):
				out[h.gear_slots[slot]] = true
		for it in h.bag:
			if Defs.LEGENDARY_GEAR.has(it):
				out[it] = true
	for l: Dictionary in wagon:
		if Defs.LEGENDARY_GEAR.has(l["item"]):
			out[l["item"]] = true
	# Veterans on the Roll keep theirs, and released ones are on their way to the Wagon.
	for e: Dictionary in roll:
		for it in World.roll_legendaries(e):
			out[it] = true
	for it in wagon_pending:
		out[it] = true
	return out

## The Lionmane Helm: +5 hit for heroes near whoever wears it (the wearer included).
func lionmane_aura(a: Unit) -> float:
	if not (a is Hero):
		return 0.0
	for u in heroes():
		var o: Hero = u
		if o.has_gear_power("aura_hit") and o.pos.distance_to(a.pos) <= Defs.AURA_HIT_RANGE and o.inside_id == 0:
			return o.gear_bonus("aura_hit")
	return 0.0

func _roll_promo_item() -> String:
	if rng.randf() < Defs.PROMO_CROWN_SEAL_SHARE:
		return "crown_seal"
	var keys := Defs.PROMO_ITEMS.keys().filter(func(k): return k != "crown_seal")
	return keys[rng.randi() % keys.size()]

static func item_rarity(item: String) -> String:
	if Defs.PROMO_ITEMS.has(item):
		return "promo"
	var d: Dictionary = Defs.WEAPONS.get(item, Defs.GEAR.get(item, {}))
	match d.get("tier", ""):
		"legendary": return "legendary"
		"silver", "keen": return "rare"
	return "common"

## Puts an item in a hero's bag, equips it if it's an upgrade, and uses promotion items they qualify for.
func give_item(h: Hero, item: String, source: String, uses := -1) -> void:
	if item == "" or not h.alive:
		return
	h.bag.append(item)
	if uses >= 0 and uses < Hero.max_uses(item):
		h.bag_uses[item] = uses
	var rarity := item_rarity(item)
	fx("loot", h, {"text": Hero.item_name(item), "rarity": rarity})
	if rarity in ["promo", "legendary"]:
		stats["rare_finds"] = stats.get("rare_finds", 0) + 1
		chronicle("rare_find", {"hero": h.display_name, "item": Hero.item_name(item), "source": source})
	note(h, "Found the %s." % Hero.item_name(item))
	HeroAI.feel(self, h, "loot")
	if Defs.GEAR.has(item) and source != "bought at the market":
		stats["gear_found"] = stats.get("gear_found", 0) + 1
	put_on_gear(h)
	if h.equip_best() and rarity != "common":
		h.say(Chronicle.bark("new_weapon", {"item": Hero.item_name(h.weapon_item)}, rng), 2.5)
	HeroAI.try_promote(self, h)
	# Too much to carry: drop the least valuable thing.
	while h.bag.size() > Defs.MAX_BAG:
		var worst := h.bag[0]
		for it in h.bag:
			if Hero.item_value(it) < Hero.item_value(worst):
				worst = it
		h.bag.erase(worst)
		if not h.bag.has(worst):
			h.bag_uses.erase(worst)

## Puts on any better gear in the bag, with a bark for Silver and legendary pieces and a
## Chronicle line for a first full Silver kit.
func put_on_gear(h: Hero) -> void:
	var was_silver := h.full_silver()
	var changed := h.equip_best_gear()
	for slot in changed:
		var it: String = h.gear_slots[slot]
		var tier: String = Defs.GEAR[it]["tier"]
		if tier == "legendary":
			h.say(Chronicle.bark("legend_gear", {"item": Hero.item_name(it)}, rng), 3.0)
			note(h, "Put on the %s." % Hero.item_name(it))
		elif tier == "silver":
			h.say(Chronicle.bark("silver_gear", {"item": h.gear_display(slot)}, rng), 2.5)
	if not changed.is_empty():
		fx("gear", h, {})
	if not was_silver and h.full_silver() and not h.has_meta("silver_kit"):
		h.set_meta("silver_kit", true)
		chronicle("silver_kit", {"hero": h.full_name(), "class": h.class_title()})
		note(h, "Wore Silver from head to toe for the first time.")

## The first hero to reach a village gets a gift from grateful (or relieved) villagers.
func visit_village(h: Hero, v: Building) -> void:
	v.visited = true
	stats["villages_visited"] = stats.get("villages_visited", 0) + 1
	HeroAI.feel(self, h, "discover")
	HeroAI.feel(self, h, "loot")
	var item := _roll_loot(Defs.VILLAGE_LOOT, h)
	var what := ("the " + Hero.item_name(item)) if item != "" else "a gift"
	chronicle("village_gift", {"hero": h.display_name, "village": v.display_name, "item": what})
	if item != "":
		give_item(h, item, "a gift from %s" % v.display_name)
	HeroAI.gain_xp(self, h, 20)

func has_wagon() -> bool:
	return not buildings_of("trading_wagon").is_empty()

## A hero lists everything they have no use for. Returns how many items were listed.
func wagon_sell(h: Hero) -> int:
	var n := 0
	for it in h.spare_items():
		var uses := h.uses_of(it)
		h.bag.erase(it)
		if not h.bag.has(it):
			h.bag_uses.erase(it)
		var wear := 1.0
		if Hero.max_uses(it) > 0:
			wear = float(uses) / Hero.max_uses(it)
		if wear < 0.15:
			continue   # too worn to sell; junked
		wagon.append({"item": it, "seller_id": h.id, "price": maxi(10, int(Hero.item_value(it) * 0.8 * wear)), "uses": uses})
		n += 1
	return n

## The best listing a hero would buy right now, or {}.
func wagon_pick(h: Hero) -> Dictionary:
	var best := {}
	var best_gain := 0.0
	for l: Dictionary in wagon:
		var it: String = l["item"]
		if int(l["seller_id"]) == h.id or int(l["price"]) > h.gold:
			continue
		var gain := 0.0
		if Defs.WEAPONS.has(it) and h.could_wield(it) and h.level + 3 >= int(Defs.WEAPONS[it]["min_level"]):
			gain = Hero.weapon_score(it) - (Hero.weapon_score(h.weapon_item) if h.weapon_item != "" else -4.0)
			if h.weapon_worn():
				gain += 2.0   # current weapon is nearly worn out
		elif Defs.PROMO_ITEMS.has(it) and h.item_fits(it) and not h.bag.has(it):
			gain = 6.0 + h.level * 0.5
		elif Defs.GEAR.has(it) and h.fits_gear(it) and h.level + 3 >= int(Defs.GEAR[it]["min_level"]):
			var slot: String = Defs.GEAR[it]["slot"]
			gain = h.gear_score(it) - maxf(0.0, h.worn_score(slot))
			if int(l["price"]) + _gear_reserve(h) > h.gold:
				gain = 0.0
		if gain > best_gain + 0.5:
			best_gain = gain
			best = l
	return best

## Gold a hero keeps back before buying gear (potions and a drink come first).
static func _gear_reserve(h: Hero) -> int:
	var r := Defs.GEAR_RESERVE
	if h.has_trait("show_off"):
		r = 25
	if h.has_trait("drunkard"):
		r += 30
	return r

## The Market's Armoury upgrade: Silver pieces go on sale there. Returns "" or why not.
func can_buy_armoury(b: Building) -> String:
	if b == null or b.type_id != "market" or not b.built:
		return "Only a finished Market can have an Armoury."
	if b.armoury:
		return "This Market already has an Armoury."
	if gold < Defs.ARMOURY_COST:
		return "Not enough gold (%d needed)." % Defs.ARMOURY_COST
	return ""

# ---------------------------------------------------------------- research

func has_research(key: String) -> bool:
	return research_done.has(key)

## Growth grades show once Muster Rolls is done; exact numbers once Royal Ledger is.
func growth_grades_shown() -> bool:
	return has_research("muster_rolls")

func growth_numbers_shown() -> bool:
	return has_research("royal_ledger")

func can_research(key: String) -> String:
	var d: Dictionary = Defs.RESEARCH.get(key, {})
	if d.is_empty():
		return "No such research."
	if has_research(key):
		return "Already done."
	if research_current != "":
		return "The clerks are busy with %s." % Defs.RESEARCH[research_current]["name"]
	var needs: String = d["needs"]
	if needs != "" and not has_research(needs):
		return "Needs %s first." % Defs.RESEARCH[needs]["name"]
	if castle() == null or not castle().alive:
		return "Needs the fort."
	if gold < int(d["cost"]):
		return "Not enough gold (%d needed)." % int(d["cost"])
	return ""

func start_research(key: String) -> bool:
	if can_research(key) != "":
		return false
	var d: Dictionary = Defs.RESEARCH[key]
	spend("research", int(d["cost"]))
	research_current = key
	research_left = float(d["days"])
	return true

func _update_research(dt: float) -> void:
	if research_current == "":
		return
	research_left -= dt / Defs.DAY_LENGTH * Shrines.work_speed(self)
	if research_left > 0.0:
		return
	var key := research_current
	research_current = ""
	research_left = 0.0
	research_done.append(key)
	chronicle("research_" + key, {})

func buy_armoury(b: Building) -> bool:
	if can_buy_armoury(b) != "":
		return false
	spend("upgrades", Defs.ARMOURY_COST)
	b.armoury = true
	chronicle("armoury", {"market": b.display_name})
	return true

func wagon_buy(h: Hero, listing: Dictionary) -> void:
	var price: int = listing["price"]
	if not wagon.has(listing) or h.gold < price:
		return
	wagon.erase(listing)
	h.gold -= price
	var crown := int(price * Defs.WAGON_TAX)
	var seller: Hero = units.get(int(listing["seller_id"]))
	if seller != null and seller.alive:
		seller.gold += price - crown
		seller.gold_earned += price - crown
		_change_relation(h.id, seller.id, 5.0)
	else:
		crown = price
	earn("wagon_cut", crown)
	stats["trades"] = stats.get("trades", 0) + 1
	var it: String = listing["item"]
	if item_rarity(it) != "common":
		chronicle("trade", {"buyer": h.display_name, "seller": seller.display_name if seller != null else "the estate of a late hero",
			"item": Hero.item_name(it), "price": price})
	give_item(h, it, "bought at the wagon", int(listing.get("uses", -1)))

## Daily: friends pass on promotion items they can't use to someone who can.
func _share_items() -> void:
	for a in heroes():
		var giver: Hero = a
		for it in giver.bag.duplicate():
			if not Defs.PROMO_ITEMS.has(it) or giver.item_fits(it):
				continue
			var best: Hero = null
			for b in heroes():
				var o: Hero = b
				if o != giver and o.item_fits(it) and giver.relation(o.id) > 35.0 and (best == null or o.level > best.level):
					best = o
			if best != null:
				giver.bag.erase(it)
				chronicle("gift", {"giver": giver.display_name, "hero": best.display_name, "item": Hero.item_name(it)})
				give_item(best, it, "a gift from %s" % giver.display_name)

# ---------------------------------------------------------------- chronicle

func chronicle(key: String, data: Dictionary) -> void:
	var text := Chronicle.entry(key, data, rng)
	log_entries.append({"day": day_number(), "text": text})
	logged.emit(text)

## A Chronicle entry that is already written out, for one-off story text (side missions).
func chronicle_text(text: String) -> void:
	log_entries.append({"day": day_number(), "text": text})
	logged.emit(text)

func _join(names: Array) -> String:
	if names.size() <= 1:
		return "".join(names)
	return ", ".join(names.slice(0, names.size() - 1)) + " and " + names[-1]

# ---------------------------------------------------------------- graves and treasure chests

## Old barrows and hidden chests, scattered through the wilds when the act begins. They draw on
## their own random numbers, so the rest of the map comes out the same as it would without them.
func _place_treasures() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed_value, act, "treasure"])
	for i in Defs.START_BARROWS:
		# Barrows keep to the downs and to the old stones and graveyards, when the map has any.
		var spot := _treasure_spot(20.0, 110.0, r)
		for attempt in 14:
			if spot.x < 0.0 or region_data(region_at(spot))["biome"] == "downs":
				break
			var lm := landmark_near(spot, 12.0)
			if not lm.is_empty() and (lm["kind"] == "stones" or lm["kind"] == "graveyard"):
				break
			spot = _treasure_spot(20.0, 110.0, r)
		if spot.x >= 0.0:
			var b := _add_treasure("barrow", spot)
			var far := spot.distance_to(castle().pos)
			b.gold = int(r.randi_range(Defs.BARROW_GOLD[0], Defs.BARROW_GOLD[1]) * (1.0 + far / 100.0))
			b.level = 1 + int(far / 40.0)
	for i in Defs.START_CHESTS:
		_hide_chest(false, r)

## A passable, reachable spot in the wilds, clear of lairs, buildings and other treasure.
## Returns (-1, -1) if nowhere fits.
func _treasure_spot(min_d: float, max_d: float, r: RandomNumberGenerator) -> Vector2:
	var c := castle().pos
	for attempt in 200:
		var p := c + Vector2.from_angle(r.randf() * TAU) * r.randf_range(min_d, max_d)
		var t := Vector2i(p)
		if t.x < 3 or t.y < 3 or t.x > W - 4 or t.y > H - 4 or not passable(t) or building_tiles.has(t):
			continue
		var at := Vector2(t) + Vector2(0.5, 0.5)
		if lairs().any(func(l): return l.pos.distance_to(at) < 5.0) or buildings(false).any(func(b): return b.pos.distance_to(at) < 4.0):
			continue
		if treasures().any(func(o): return o.pos.distance_to(at) < 6.0):
			continue
		if not _reachable(Vector2i(c), t):
			continue
		return at
	return Vector2(-1, -1)

func _add_treasure(type_id: String, at: Vector2) -> Treasure:
	var t := Treasure.new()
	t.id = _new_id()
	t.kind = "treasure"
	t.type_id = type_id
	t.display_name = Defs.TREASURES[type_id]["name"]
	t.pos = at
	t.radius = 0.3
	t.max_hp = 1.0
	t.hp = 1.0
	units[t.id] = t
	return t

## A chest somewhere out in the wilds: richer the further it is from the fort.
func _hide_chest(rumour: bool, r: RandomNumberGenerator = null) -> Treasure:
	if r == null:
		r = rng
	var spot := _treasure_spot(14.0, 115.0, r)
	if spot.x < 0.0:
		return null
	var t := _add_treasure("chest", spot)
	var far := spot.distance_to(castle().pos)
	t.level = 1 if far < 40.0 else (2 if far < 75.0 else 3)
	t.display_name = ["Treasure Chest", "Iron-bound Chest", "Gilded Chest"][t.level - 1]
	t.gold = r.randi_range(Defs.CHEST_GOLD[0], Defs.CHEST_GOLD[1]) * t.level
	t.trapped = r.randf() < Defs.CHEST_TRAP
	if rumour:
		stats["chests_rumoured"] = int(stats.get("chests_rumoured", 0)) + 1
		chronicle("chest_rumour", {"chest": t.display_name.to_lower()})
	return t

## A fallen hero is buried where they fell, with their weapon and half their purse.
func _bury(h: Hero) -> void:
	var at := Vector2(nearest_passable(Vector2i(h.pos))) + Vector2(0.5, 0.5)
	var g := _add_treasure("grave", at)
	g.display_name = "Grave of %s" % h.display_name
	g.buried_id = h.id
	g.buried_name = h.full_name()
	g.buried_level = h.level
	g.day = day_number()
	g.until = day() + Defs.GRAVE_DAYS
	g.gold = int(h.gold * Defs.GRAVE_GOLD_SHARE)
	h.gold -= g.gold
	if h.weapon_item != "":
		g.item = h.weapon_item
		g.item_uses = h.weapon_uses
	stats["graves"] = int(stats.get("graves", 0)) + 1

## A slain foe gets a shallow grave where they fell, with a few coins in it and nothing else.
## Foes that fall close together share one, so a battlefield leaves a few graves and not a field of them.
func _bury_foe(m: Monster) -> void:
	var g := int(m.gold_value * Defs.FOE_GRAVE_GOLD)
	if g <= 0:
		return
	stats["foe_graves_gold"] = int(stats.get("foe_graves_gold", 0)) + g
	for u in unopened("foe_grave"):
		var o: Treasure = u
		if o.pos.distance_to(m.pos) < Defs.FOE_GRAVE_SHARE:
			o.gold += g
			o.buried += 1
			return
	var t := _add_treasure("foe_grave", Vector2(nearest_passable(Vector2i(m.pos))) + Vector2(0.5, 0.5))
	t.buried_name = m.display_name
	t.day = day_number()
	t.until = day() + Defs.FOE_GRAVE_DAYS
	t.gold = g
	stats["foe_graves"] = int(stats.get("foe_graves", 0)) + 1

## Graves don't last. A hero's is gone in a couple of days and a foe's in one, dug up or not.
func _weather_graves() -> void:
	for u in treasures():
		var t: Treasure = u
		if not t.fades():
			continue
		if t.until <= 0.0:
			t.until = day() + Defs.GRAVE_DAYS   # a grave from an older save: it gets its two days from now
		elif day() >= t.until:
			t.alive = false
			stats["graves_faded"] = int(stats.get("graves_faded", 0)) + 1

## A hero reaches a chest or a grave and helps themselves.
func open_treasure(h: Hero, t: Treasure) -> void:
	if t.opened or not t.alive or not h.alive:
		return
	t.opened = true
	t.opened_by = h.display_name
	if t.type_id == "chest":
		_open_chest(h, t)
	elif t.type_id == "wreck":
		Trade.salvage(self, h, t)
	else:
		_rob_grave(h, t)

func _open_chest(h: Hero, t: Treasure) -> void:
	t.alive = false   # carried off, or kicked to pieces
	var thief := h.robs_graves()
	var g := t.gold
	if t.trapped and thief:
		g += int(t.gold * Defs.THIEF_CHEST_BONUS)
		h.say(Chronicle.bark("trap_spotted", {}, rng), 2.5)
	elif t.trapped:
		h.hp = maxf(1.0, h.hp - h.max_hp * Defs.CHEST_TRAP_HURT)
		h.last_hit_time = time
		stats["traps_sprung"] = int(stats.get("traps_sprung", 0)) + 1
		h.say(Chronicle.bark("trap_sprung", {}, rng), 2.5)
		fx("hit", h, {"amount": int(h.max_hp * Defs.CHEST_TRAP_HURT), "ally": true})
	elif thief:
		g += int(t.gold * Defs.THIEF_CHEST_BONUS)
	h.gold += g
	h.gold_earned += g
	fx("loot", h, {"text": "%d gold" % g, "rarity": "common"})
	stats["chests_opened"] = int(stats.get("chests_opened", 0)) + 1
	stats["chest_gold"] = int(stats.get("chest_gold", 0)) + g
	HeroAI.feel(self, h, "loot")
	HeroAI.feel(self, h, "discover")
	var item := ""
	if rng.randf() < Defs.CHEST_ITEM_CHANCE + Defs.CHEST_ITEM_LEVEL * t.level:
		item = _roll_loot(Defs.CHEST_LOOT, h)
	var what := ("%d gold and the %s" % [g, Hero.item_name(item)]) if item != "" else "%d gold" % g
	chronicle("chest_trapped" if t.trapped and not thief else "chest_opened", {"hero": h.display_name, "chest": t.display_name.to_lower(), "loot": what})
	if item != "":
		give_item(h, item, "found in a %s" % t.display_name.to_lower())
	HeroAI.gain_xp(self, h, 6 * t.level)

func _rob_grave(h: Hero, t: Treasure) -> void:
	var g := t.gold
	h.gold += g
	h.gold_earned += g
	if g > 0:
		fx("loot", h, {"text": "%d gold" % g, "rarity": "common"})
	t.gold = 0
	stats["graves_robbed"] = int(stats.get("graves_robbed", 0)) + 1
	stats["grave_gold"] = int(stats.get("grave_gold", 0)) + g
	HeroAI.feel(self, h, "loot")
	if t.type_id == "grave":
		var what := ("%d gold and the %s" % [g, Hero.item_name(t.item)]) if t.item != "" else "%d gold" % g
		chronicle("grave_robbed", {"hero": h.display_name, "dead": t.buried_name, "loot": what})
		note(h, "Dug up the grave of %s." % t.buried_name)
		h.say(Chronicle.bark("grave_rob", {}, rng), 2.5)
		if t.item != "":
			give_item(h, t.item, "the grave of %s" % t.buried_name, t.item_uses)
			t.item = ""
		return
	if t.type_id == "foe_grave":
		# Pocket change, and nobody in the company minds.
		stats["foe_graves_robbed"] = int(stats.get("foe_graves_robbed", 0)) + 1
		note(h, "Went through a shallow grave.")
		h.say(Chronicle.bark("foe_grave_rob", {}, rng), 2.5)
		return
	# An old barrow: older gold, maybe something better, and maybe someone still guarding it.
	var item := ""
	if rng.randf() < Defs.BARROW_ITEM_CHANCE:
		item = _roll_loot(Defs.BARROW_LOOT, h)
	var what := ("%d gold and the %s" % [g, Hero.item_name(item)]) if item != "" else "%d gold" % g
	chronicle("barrow_robbed", {"hero": h.display_name, "loot": what})
	note(h, "Dug up an old barrow.")
	h.say(Chronicle.bark("grave_rob", {}, rng), 2.5)
	if item != "":
		give_item(h, item, "an old barrow")
	HeroAI.gain_xp(self, h, 10 * t.level)
	if rng.randf() < Defs.BARROW_RESTLESS:
		var n := 1 if t.level < 3 else 2
		for i in n:
			var at := Vector2(nearest_passable(Vector2i(t.pos + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5))))) + Vector2(0.5, 0.5)
			var m := make_monster("skeleton", t.level, at)
			m.display_name = "Barrow Guardian"
			m.target_id = h.id
			m.last_attacker_id = h.id
			m.last_hit_time = time
		stats["barrows_woken"] = int(stats.get("barrows_woken", 0)) + 1
		chronicle("barrow_woke", {"hero": h.display_name})

## An elite always carries something worth having; the hero who did the most to bring it down gets it.
func _on_elite_slain(m: Monster, killer: Unit, takers: Array[Hero]) -> void:
	TownLife.celebrate(self, "elite", "the fall of %s" % m.display_name)
	stats["elites_slain"] = int(stats.get("elites_slain", 0)) + 1
	var best: Hero = null
	for h in takers:
		if best == null or float(m.damage_by.get(h.id, 0.0)) > float(m.damage_by.get(best.id, 0.0)):
			best = h
	if best == null and killer is Hero:
		best = killer
	if best == null:
		chronicle("elite_slain", {"elite": m.display_name, "hero": "the fort's guard", "loot": "nothing anyone could carry"})
		return
	var item := _roll_loot(Defs.ELITE_LOOT, best)
	chronicle("elite_slain", {"elite": m.display_name, "hero": best.display_name, "loot": ("the " + Hero.item_name(item)) if item != "" else "a heavy purse"})
	note(best, "Brought down %s." % m.display_name)
	if item != "":
		give_item(best, item, "carried by %s" % m.display_name)
