extends Node
## Entry point: main menu -> loading -> briefing -> world. Also handles command-line dev/QA modes.

var world: World = null
var args: PackedStringArray
var ui: CanvasLayer
var menu_root: Control = null
var overlay: Control = null

func _ready() -> void:
	args = OS.get_cmdline_user_args()
	ui = CanvasLayer.new()
	ui.layer = 50
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	if args.has("--screenshot-tour") or _arg_value("--shot") != "":
		_spawn_world(Settings.difficulty)
		var t: Node = load("res://scripts/qa/screenshot_tour.gd").new()
		add_child(t)
		t.begin(self, _arg_value("--shot"))
		return
	if args.has("--skip-menu") or DisplayServer.get_name() == "headless":
		_spawn_world(Settings.difficulty)
		return
	show_main_menu()

func _arg_value(key: String) -> String:
	for a: String in args:
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return ""

func _clear_ui() -> void:
	for c: Node in ui.get_children():
		ui.remove_child(c)
		c.queue_free()
	menu_root = null
	overlay = null

func _free_world() -> void:
	if world != null:
		remove_child(world)
		world.queue_free()
		world = null
		GameState.world = null
	Audio.loops_stop_all()

var tutorial_mode: bool = false

func _spawn_world(difficulty: int) -> void:
	_free_world()
	GameState.reset(difficulty)
	if tutorial_mode:
		GameState.flags["tutorial_mode"] = true
	else:
		GameState.flags[GalaxyCampaign.FLAG] = true
	world = World.new()
	world.name = "World"
	add_child(world)

## Rebuild a saved game from a slot (see SaveGame).
func load_game(slot: String) -> void:
	var data: Dictionary = SaveGame.read(slot)
	if data.is_empty():
		return
	tutorial_mode = false
	_free_world()
	_clear_ui()
	GameState.reset(int(data["meta"].get("difficulty", 1)))
	world = World.new()
	world.name = "World"
	world.load_data = data
	add_child(world)

## Most recently written save slot, or "".
func latest_slot() -> String:
	var best: String = ""
	var bt: int = 0
	for s: String in SaveGame.SLOTS:
		if SaveGame.exists(s):
			var t: int = FileAccess.get_modified_time(SaveGame.path(s))
			if t > bt and not SaveGame.info(s).is_empty():
				bt = t
				best = s
	return best

func _full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

func _stars() -> ColorRect:
	var bg: ColorRect = ColorRect.new()
	_full(bg)
	var sh: Shader = Shader.new()
	sh.code = GalaxyMap.STAR_SHADER
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = sh
	bg.material = m
	return bg

# ------------------------------------------------------------------ main menu

func show_main_menu() -> void:
	_free_world()
	_clear_ui()
	var screen: TitleScreen = TitleScreen.new()
	screen.name = "TitleScreen"
	menu_root = _full(screen)
	ui.add_child(screen)
	screen.setup(start_expedition, load_game, latest_slot())
	Audio.set_ambient("bunker")

func start_expedition() -> void:
	tutorial_mode = false
	start_game(Settings.difficulty)

# ------------------------------------------------------------------ loading + briefing

func start_tutorial() -> void:
	tutorial_mode = true
	start_game(0)

func restart_game() -> void:
	if GameState.flags.has("tutorial_mode"):
		start_tutorial()
	else:
		tutorial_mode = false
		start_game(GameState.difficulty)

func start_game(difficulty: int, skip_intro: bool = false) -> void:
	Settings.difficulty = difficulty
	Settings.save()
	if skip_intro:
		_clear_ui()
		_spawn_world(difficulty)
		return
	_free_world()
	_clear_ui()
	overlay = Control.new()
	_full(overlay)
	overlay.theme = UiTheme.theme()
	ui.add_child(overlay)
	var black: ColorRect = ColorRect.new()
	black.color = Color(0.01, 0.014, 0.022)
	overlay.add_child(_full(black))
	overlay.add_child(_stars())
	var cc: CenterContainer = CenterContainer.new()
	overlay.add_child(_full(cc))
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	cc.add_child(vb)
	var head: Label = UiTheme.heading("OUVERTURE DE LA PORTE…", 40)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(head)
	var tip: Label = UiTheme.label("Consultez l’Atlas avec Tab pour retrouver une adresse ou suivre la flotte.", 20)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(760, 0)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tip)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_spawn_world(difficulty)
	world.paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	_show_briefing()

func _show_briefing() -> void:
	_clear_ui()
	overlay = Control.new()
	_full(overlay)
	overlay.theme = UiTheme.theme()
	ui.add_child(overlay)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0.01, 0.03, 0.72)
	overlay.add_child(_full(dim))
	var cc: CenterContainer = CenterContainer.new()
	overlay.add_child(_full(cc))
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = Vector2(820, 0)
	cc.add_child(p)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	vb.add_child(GameMenus._stencil("ORDRE DE MISSION", 34))
	vb.add_child(UiTheme.label("Stargate Command  •  Mont Cheyenne, niveau 28", 16, UiTheme.DIM))
	var text: String
	var action: String
	if tutorial_mode:
		text = "Épisode 1 · Point d’origine\n\nAprès une seule mission, le programme a été suspendu. Cette nuit, une poignée de soldats garde une Porte inactive sous le mont Cheyenne.\n\nSuivez les objectifs en haut à droite. La mission vous apprend à déplacer vos équipes, ouvrir la Porte, construire un avant-poste et ramener les captifs sur Terre."
		action = "Commencer l’épisode  [Entrée]"
	else:
		text = "Mont Cheyenne, niveau 28. Depuis le retour de la première équipe, le programme est suspendu. Une petite garnison veille sur une Porte silencieuse.\n\nGarde de nuit. Les détecteurs viennent de s’allumer. Personne n’a lancé de composition.\n\nGlissez pour sélectionner vos soldats. Donnez vos ordres au clic droit. Les pistes de l’expédition apparaîtront dans l’Atlas au fil de vos découvertes."
		action = "Prendre la garde  [Entrée]"
	var l: Label = UiTheme.label(text, 18)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(780, 0)
	vb.add_child(l)
	GameMenus._btn(vb, action, _begin)

func _begin() -> void:
	if overlay == null:
		return
	_clear_ui()
	if world != null:
		world.paused = false

func _unhandled_input(ev: InputEvent) -> void:
	if overlay != null and world != null and world.paused and ev is InputEventKey and (ev as InputEventKey).pressed:
		var k: int = (ev as InputEventKey).keycode
		if k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE:
			_begin()
			get_viewport().set_input_as_handled()
