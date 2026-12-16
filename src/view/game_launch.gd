class_name GameLaunch
## Carries the main menu's choice into the game scene: start a new campaign, or load a slot.
## The game scene takes it once in _ready, so a later reload doesn't repeat it.

const GAME_SCENE := "res://src/view/main.tscn"
const MENU_SCENE := "res://src/view/main_menu.tscn"

static var _pending: Dictionary = {}
## Command-line options (demos, screenshots, --seed) apply to the first scene only, so coming
## back to the title screen later doesn't bounce straight into the game again.
static var args_used := false

static func new_campaign(tree: SceneTree, seed := -1) -> void:
	_pending = {"mode": "new", "seed": seed}
	tree.paused = false
	tree.change_scene_to_file(GAME_SCENE)

static func load_campaign(tree: SceneTree, slot: String) -> void:
	_pending = {"mode": "load", "slot": slot}
	tree.paused = false
	tree.change_scene_to_file(GAME_SCENE)

## Starts the game scene on a world made elsewhere: the next act of a campaign.
static func start_world(tree: SceneTree, world: World) -> void:
	_pending = {"mode": "world", "world": world}
	tree.paused = false
	tree.change_scene_to_file(GAME_SCENE)

static func to_menu(tree: SceneTree) -> void:
	_pending = {}
	tree.paused = false
	tree.change_scene_to_file(MENU_SCENE)

## The pending choice, cleared. {} when the game was started some other way.
static func take() -> Dictionary:
	var p := _pending
	_pending = {}
	return p
