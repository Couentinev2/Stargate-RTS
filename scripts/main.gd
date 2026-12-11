extends Node
## Entry point: menu -> loading -> world. Also handles command-line dev/QA modes.

var world: World = null
var args: PackedStringArray

func _ready() -> void:
	args = OS.get_cmdline_user_args()
	if args.has("--screenshot-tour") or _arg_value("--shot") != "":
		start_game(Settings.difficulty, true)
		var t: Node = load("res://scripts/qa/screenshot_tour.gd").new()
		add_child(t)
		t.begin(self, _arg_value("--shot"))
		return
	start_game(Settings.difficulty, true)

func _arg_value(key: String) -> String:
	for a: String in args:
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return ""

func start_game(difficulty: int, _skip_intro: bool = false) -> void:
	if world != null:
		world.queue_free()
	GameState.reset(difficulty)
	world = World.new()
	world.name = "World"
	add_child(world)
