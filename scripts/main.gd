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
	world = World.new()
	world.name = "World"
	add_child(world)

## Rebuild a saved game from a slot (see SaveGame).
func load_game(slot: String) -> void:
	var data: Dictionary = SaveGame.read(slot)
	if data.is_empty():
		return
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
			if t > bt:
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
	menu_root = Control.new()
	_full(menu_root)
	menu_root.theme = UiTheme.theme()
	ui.add_child(menu_root)
	var black: ColorRect = ColorRect.new()
	black.color = Color(0.005, 0.008, 0.015)
	menu_root.add_child(_full(black))
	menu_root.add_child(_stars())
	var ring: MenuRing = MenuRing.new()
	_full(ring)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(ring)
	var col: VBoxContainer = VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	col.offset_left = 110; col.offset_right = 620; col.offset_top = 130; col.offset_bottom = -60
	col.add_theme_constant_override("separation", 10)
	menu_root.add_child(col)
	var t1: Label = UiTheme.label("STARGATE", 96, UiTheme.TEXT, UiTheme.font_stencil())
	col.add_child(t1)
	var t2: Label = UiTheme.label("POINT OF ORIGIN", 44, UiTheme.YELLOW, UiTheme.font_stencil())
	col.add_child(t2)
	col.add_child(UiTheme.label("An unofficial, non-commercial fan prototype", 17, UiTheme.DIM))
	var sp: Control = Control.new()
	sp.custom_minimum_size = Vector2(0, 40)
	col.add_child(sp)
	var main_box: VBoxContainer = VBoxContainer.new()
	main_box.add_theme_constant_override("separation", 10)
	main_box.custom_minimum_size = Vector2(380, 0)
	main_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(main_box)
	var set_panel: PanelContainer = PanelContainer.new()
	set_panel.visible = false
	set_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(set_panel)
	var set_vb: VBoxContainer = VBoxContainer.new()
	set_vb.add_theme_constant_override("separation", 10)
	set_panel.add_child(set_vb)
	GameMenus.build_settings(set_vb, func() -> void:
		set_panel.visible = false
		main_box.visible = true)
	var tb: Button = GameMenus._btn(main_box, "EPISODE 1:  POINT OF ORIGIN  (tutorial)", func() -> void: start_tutorial())
	tb.tooltip_text = "A guided first mission that follows the pilot: the gate room under attack, Abydos, Chulak and your first Jaffa ally."
	tb.custom_minimum_size = Vector2(380, 52)
	var sp0: Control = Control.new()
	sp0.custom_minimum_size = Vector2(0, 10)
	main_box.add_child(sp0)
	main_box.add_child(UiTheme.label("NEW CAMPAIGN", 20, UiTheme.DIM, UiTheme.font_bold()))
	var descs: Array = ["Easy - a slower, poorer enemy that seldom raids", "Normal - the intended experience", "Hard - a rich, aggressive System Lord"]
	for d: int in 3:
		var b: Button = GameMenus._btn(main_box, ["EASY", "NORMAL", "HARD"][d], func() -> void:
			tutorial_mode = false
			start_game(d))
		b.tooltip_text = descs[d]
		b.custom_minimum_size = Vector2(380, 52)
		if d == Settings.difficulty:
			b.text += "   (last played)"
	var sp2: Control = Control.new()
	sp2.custom_minimum_size = Vector2(0, 14)
	main_box.add_child(sp2)
	var last: String = latest_slot()
	if last != "":
		var cb: Button = GameMenus._btn(main_box, "CONTINUE", func() -> void: load_game(last))
		cb.tooltip_text = GameMenus.slot_text(last)
	var load_panel: PanelContainer = PanelContainer.new()
	load_panel.visible = false
	load_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(load_panel)
	var load_vb: VBoxContainer = VBoxContainer.new()
	load_vb.add_theme_constant_override("separation", 10)
	load_panel.add_child(load_vb)
	GameMenus.build_slots(load_vb, false, null, func() -> void:
		load_panel.visible = false
		main_box.visible = true, load_game)
	var lb: Button = GameMenus._btn(main_box, "LOAD GAME", func() -> void:
		main_box.visible = false
		load_panel.visible = true)
	lb.disabled = last == ""
	GameMenus._btn(main_box, "SETTINGS", func() -> void:
		main_box.visible = false
		set_panel.visible = true)
	GameMenus._btn(main_box, "QUIT", func() -> void: get_tree().quit())
	var foot: Label = UiTheme.label("Fan project - not affiliated with or endorsed by the rights holders. Built with Godot. See CREDITS.md.", 14, UiTheme.DIM)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	foot.offset_left = 112; foot.offset_top = -40; foot.offset_bottom = -16; foot.offset_right = 1200
	menu_root.add_child(foot)
	Audio.set_ambient("bunker")

# ------------------------------------------------------------------ loading + briefing

func start_tutorial() -> void:
	tutorial_mode = true
	start_game(0)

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
	var head: Label = UiTheme.label("ESTABLISHING WORMHOLE...", 40, UiTheme.YELLOW, UiTheme.font_stencil())
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(head)
	var tips: Array = DataDB.tips()
	var tip: Label = UiTheme.label("TIP:  " + (str(tips[randi() % tips.size()]) if not tips.is_empty() else ""), 20)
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
	vb.add_child(GameMenus._stencil("MISSION BRIEFING", 34))
	vb.add_child(UiTheme.label("Stargate Command, Cheyenne Mountain  -  Level 28", 16, UiTheme.DIM))
	var text: String = ""
	if tutorial_mode:
		text = "Episode 1  -  Point of Origin\n\nThe Stargate program was shut down after a single mission. Tonight a skeleton crew guards a dead gate under Cheyenne Mountain.\n\nThis guided mission teaches the basics step by step: camera, selecting and fighting, training troops, probing a world with a MALP, travelling through the Stargate, building, defending, rescuing and retreating home.\n\nFollow the objectives at the top right."
		var lt: Label = UiTheme.label(text, 18)
		lt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lt.custom_minimum_size = Vector2(780, 0)
		vb.add_child(lt)
		GameMenus._btn(vb, "BEGIN EPISODE   [Enter]", _begin)
		return
	for line: Variant in (DataDB.lore.get("briefing", []) as Array):
		text += "\"%s\"\n\n" % str(line)
	text += "OBJECTIVES\n  -  Gather Supplies and Materials, raise an army.\n  -  Dial Abydos, secure its naquadah and win over its people.\n  -  Find the address of Chulak and destroy the Palace of Apophis.\n  -  Do not lose Stargate Command."
	var l: Label = UiTheme.label(text, 18)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(780, 0)
	vb.add_child(l)
	GameMenus._btn(vb, "BEGIN MISSION   [Enter]", _begin)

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


class MenuRing extends Control:
	## Stylised gate ring drawn on the main menu.
	var t: float = 0.0
	func _process(d: float) -> void:
		t += d
		queue_redraw()
	func _draw() -> void:
		var c: Vector2 = Vector2(size.x * 0.68, size.y * 0.52)
		var r: float = size.y * 0.36
		for i: int in 14:
			var k: float = float(i) / 14.0
			draw_circle(c, r * 0.86 * (1.0 - k * 0.9), Color(0.25, 0.55, 0.95, 0.035 + 0.02 * sin(t * 1.3 + k * 9.0)))
		draw_arc(c, r, 0.0, TAU, 96, Color(0.36, 0.4, 0.45), r * 0.13, true)
		draw_arc(c, r * 1.065, 0.0, TAU, 96, Color(0.5, 0.55, 0.6), 2.0, true)
		draw_arc(c, r * 0.935, 0.0, TAU, 96, Color(0.22, 0.25, 0.29), 2.0, true)
		draw_arc(c, r * 0.88, 0.0, TAU, 96, Color(0.5, 0.8, 1.0, 0.5 + 0.2 * sin(t * 2.0)), 3.0, true)
		for i: int in 39:
			var a: float = float(i) / 39.0 * TAU + t * 0.08
			var p: Vector2 = c + Vector2(cos(a), sin(a)) * r
			UiTheme.draw_glyph(self, Rect2(p - Vector2(r, r) * 0.05, Vector2(r, r) * 0.1), i + 1, Color(0.72, 0.78, 0.84, 0.8), 1.2)
		var lit: int = int(fmod(t * 0.8, 12.0))
		for i: int in 9:
			var a2: float = -PI * 0.5 + float(i) / 9.0 * TAU
			var dir: Vector2 = Vector2(cos(a2), sin(a2))
			var side: Vector2 = Vector2(-dir.y, dir.x)
			var tip: Vector2 = c + dir * r * 0.95
			var base: Vector2 = c + dir * r * 1.1
			var on: bool = i < lit
			var colr: Color = Color(1.0, 0.45, 0.12) if on else Color(0.45, 0.2, 0.12)
			draw_colored_polygon(PackedVector2Array([tip, base + side * r * 0.055, base - side * r * 0.055]), colr)
			if on:
				draw_circle(c + dir * r * 1.04, r * 0.05, Color(1.0, 0.5, 0.15, 0.25))
