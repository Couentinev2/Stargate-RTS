class_name Hud
extends CanvasLayer
## In-game HUD: top bar, minimap, selection panel, command card, alerts, subtitles and modal dialogs.

var res_icons: Array = []
var _bonus_t: int = 0
var world: World
var controller: PlayerController
var root: Control
var res_labels: Dictionary = {}
var pop_label: Label
var planet_label: Label
var owner_label: Label
var gate_label: Label
var transit_label: Label
var fleet_box: HBoxContainer
var _fleet_sig: String = ""
var clock_label: Label
var idle_btn: Button
var minimap: Minimap
var sel_panel: SelectionPanel
var group_bar: GroupBar
var cmd_buttons: Array = []
var cmds: Array = []
var alerts_box: VBoxContainer
var subtitle: Label
var subtitle_t: float = 0.0
var overlay: Control
var dial: DialDialog
var galaxy: GalaxyMap
var archive: ArchivePanel
var tech: TechPanel
var economy: EconomyPanel
var objectives: Objectives
var age_btn: Button
var age_panel: AgePanel
var banner: Control
var banner_t: float = 0.0
var menus: GameMenus
var debug_label: Label
var research_bar: ProgressBar
var research_label: Label
var hint_label: Label
var _refresh_t: float = 0.0

func setup(w: World, c: PlayerController) -> void:
	world = w
	controller = c
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.theme()
	add_child(root)
	overlay = DragOverlay.new()
	(overlay as DragOverlay).controller = c
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(overlay)
	_build_top_bar()
	_build_bottom()
	_build_alerts()
	dial = DialDialog.new()
	root.add_child(dial)
	dial.setup(self)
	galaxy = GalaxyMap.new()
	root.add_child(galaxy)
	galaxy.setup(self)
	archive = ArchivePanel.new()
	root.add_child(archive)
	archive.setup(self)
	tech = TechPanel.new()
	root.add_child(tech)
	tech.setup(self)
	economy = EconomyPanel.new()
	root.add_child(economy)
	economy.setup(self)
	objectives = Objectives.new()
	objectives.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	objectives.position = Vector2(-412, 58)
	objectives.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(objectives)
	objectives.setup(self)
	age_panel = AgePanel.new()
	age_panel.position = Vector2(300, 54)
	root.add_child(age_panel)
	age_panel.setup()
	_build_banner()
	EventBus.age_changed.connect(_on_age_changed)
	menus = GameMenus.new()
	root.add_child(menus)
	menus.setup(self)
	EventBus.alert.connect(_on_alert)
	EventBus.subtitle.connect(_on_subtitle)
	EventBus.game_over.connect(func(_v: bool, _r: String) -> void: menus.show_end())
	EventBus.planet_discovered.connect(func(id: String, stage: int) -> void:
		if stage == GameState.STAGE_KNOWN:
			galaxy.flash_planet(id))

func modal_open() -> bool:
	return dial.visible or galaxy.visible or archive.visible or tech.visible or economy.visible or menus.any_open()

# ------------------------------------------------------------------ construction

func _icon_rect(icon: String, size: float, color: Color = Color.WHITE) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.texture = Kit.icon(icon)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.modulate = color
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _build_top_bar() -> void:
	var bar: PanelContainer = PanelContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.custom_minimum_size = Vector2(0, 46)
	var sb: StyleBoxFlat = UiTheme.box(UiTheme.NAVY, UiTheme.YELLOW, 0, 0, 6)
	sb.border_width_bottom = 2
	sb.content_margin_left = 16
	sb.content_margin_right = 12
	bar.add_theme_stylebox_override("panel", sb)
	root.add_child(bar)
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	bar.add_child(hb)
	var cols: Dictionary = {"supplies": Color(0.95, 0.8, 0.45), "materials": Color(0.75, 0.62, 0.45), "naquadah": Color(0.4, 0.95, 0.8)}
	for k: String in ["supplies", "materials", "naquadah"]:
		var ir: TextureRect = _icon_rect(k, 28, cols[k])
		ir.mouse_filter = Control.MOUSE_FILTER_STOP
		ir.tooltip_text = k.capitalize()
		hb.add_child(ir)
		res_icons.append(ir)
		var l: Label = UiTheme.label("0", 22, UiTheme.TEXT, UiTheme.font_bold())
		l.custom_minimum_size = Vector2(72, 0)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		hb.add_child(l)
		res_labels[k] = l
	hb.add_child(_icon_rect("population", 28, UiTheme.BLUE))
	pop_label = UiTheme.label("0/0", 22, UiTheme.TEXT, UiTheme.font_bold())
	pop_label.custom_minimum_size = Vector2(90, 0)
	hb.add_child(pop_label)
	age_btn = Button.new()
	age_btn.icon = Kit.icon("age")
	age_btn.expand_icon = true
	age_btn.custom_minimum_size = Vector2(120, 0)
	age_btn.focus_mode = Control.FOCUS_NONE
	age_btn.tooltip_text = "Current age and what the next one needs."
	age_btn.pressed.connect(func() -> void:
		age_panel.position = Vector2(maxf(age_btn.global_position.x, 440.0), age_btn.global_position.y + age_btn.size.y + 8.0)
		age_panel.toggle())
	hb.add_child(age_btn)
	var sp1: Control = Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(sp1)
	planet_label = UiTheme.heading("EARTH", 26)
	hb.add_child(planet_label)
	owner_label = UiTheme.label("", 16, UiTheme.DIM)
	hb.add_child(owner_label)
	gate_label = UiTheme.label("", 17, UiTheme.BLUE, UiTheme.font_bold())
	hb.add_child(gate_label)
	transit_label = UiTheme.label("", 17, UiTheme.YELLOW, UiTheme.font_bold())
	hb.add_child(transit_label)
	fleet_box = HBoxContainer.new()
	fleet_box.add_theme_constant_override("separation", 6)
	hb.add_child(fleet_box)
	var sp2: Control = Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(sp2)
	research_label = UiTheme.label("", 15, UiTheme.DIM)
	hb.add_child(research_label)
	research_bar = ProgressBar.new()
	research_bar.custom_minimum_size = Vector2(110, 12)
	research_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	research_bar.show_percentage = false
	research_bar.visible = false
	hb.add_child(research_bar)
	clock_label = UiTheme.label("00:00", 22, UiTheme.TEXT, UiTheme.font_bold())
	clock_label.custom_minimum_size = Vector2(70, 0)
	hb.add_child(clock_label)
	idle_btn = Button.new()
	idle_btn.text = "Idle: 0"
	idle_btn.tooltip_text = "Idle Engineers. Click (or press .) to cycle through them."
	idle_btn.focus_mode = Control.FOCUS_NONE
	idle_btn.pressed.connect(func() -> void: controller._cycle_idle_worker())
	hb.add_child(idle_btn)
	var gb: Button = Button.new()
	gb.text = "GALAXY [Tab]"
	gb.icon = Kit.icon("galaxy")
	gb.expand_icon = true
	gb.custom_minimum_size = Vector2(150, 0)
	gb.focus_mode = Control.FOCUS_NONE
	gb.pressed.connect(func() -> void: toggle_galaxy())
	hb.add_child(gb)
	var ab: Button = Button.new()
	ab.text = "ARCHIVE [F6]"
	ab.icon = Kit.icon("archive")
	ab.expand_icon = true
	ab.custom_minimum_size = Vector2(150, 0)
	ab.focus_mode = Control.FOCUS_NONE
	ab.tooltip_text = "Alien artifacts found and still to find."
	ab.pressed.connect(func() -> void: toggle_archive())
	hb.add_child(ab)
	for spec: Array in [["TECH [F7]", "Tech tree: everything you can build, train and research, by age.", func() -> void: toggle_screen("tech")],
			["ECONOMY [F8]", "Economy overview: income by source, production, staffing and planet bonuses.", func() -> void: toggle_screen("economy")]]:
		var xb: Button = Button.new()
		xb.text = str(spec[0])
		xb.custom_minimum_size = Vector2(130, 0)
		xb.focus_mode = Control.FOCUS_NONE
		xb.tooltip_text = str(spec[1])
		xb.pressed.connect(spec[2])
		hb.add_child(xb)
	var mb: Button = Button.new()
	mb.text = "MENU"
	mb.focus_mode = Control.FOCUS_NONE
	mb.pressed.connect(func() -> void: menus.toggle_pause())
	hb.add_child(mb)

func _build_bottom() -> void:
	# minimap
	var mp: PanelContainer = PanelContainer.new()
	mp.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	mp.position = Vector2(10, -290)
	mp.offset_left = 10; mp.offset_right = 290; mp.offset_top = -292; mp.offset_bottom = -10
	root.add_child(mp)
	minimap = Minimap.new()
	minimap.custom_minimum_size = Vector2(260, 260)
	mp.add_child(minimap)
	minimap.setup(world)
	# selection panel
	var spn: PanelContainer = PanelContainer.new()
	spn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	spn.offset_left = -330; spn.offset_right = 330; spn.offset_top = -196; spn.offset_bottom = -10
	root.add_child(spn)
	sel_panel = SelectionPanel.new()
	spn.add_child(sel_panel)
	sel_panel.setup(world, controller)
	# group bar: ARMY, saved groups, + GROUP (mouse control for groups)
	group_bar = GroupBar.new()
	group_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	group_bar.offset_left = -330; group_bar.offset_right = 330; group_bar.offset_top = -236; group_bar.offset_bottom = -202
	root.add_child(group_bar)
	group_bar.setup(controller)
	# command card
	var cp: PanelContainer = PanelContainer.new()
	cp.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	cp.offset_left = -398; cp.offset_right = -10; cp.offset_top = -246; cp.offset_bottom = -10
	root.add_child(cp)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	cp.add_child(grid)
	for i: int in 15:
		var b: CmdButton = CmdButton.new()
		b.custom_minimum_size = Vector2(68, 68)
		b.focus_mode = Control.FOCUS_NONE
		var idx: int = i
		b.pressed.connect(func() -> void: _cmd_pressed(idx))
		grid.add_child(b)
		cmd_buttons.append(b)
	hint_label = UiTheme.label("", 16, UiTheme.YELLOW, UiTheme.font_bold())
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.offset_left = -400; hint_label.offset_right = 400; hint_label.offset_top = -232; hint_label.offset_bottom = -204
	hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	hint_label.add_theme_constant_override("outline_size", 6)
	root.add_child(hint_label)
	subtitle = UiTheme.label("", 28, Color(0.95, 0.97, 1.0), UiTheme.font_stencil())
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle.offset_left = -640; subtitle.offset_right = 640; subtitle.offset_top = -330; subtitle.offset_bottom = -250
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	subtitle.add_theme_color_override("font_outline_color", Color(0, 0.05, 0.12, 0.95))
	subtitle.add_theme_constant_override("outline_size", 10)
	root.add_child(subtitle)
	debug_label = UiTheme.label("", 15, Color(0.7, 1.0, 0.7), UiTheme.font_regular())
	debug_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	debug_label.offset_left = -560; debug_label.offset_right = -12; debug_label.offset_top = 56; debug_label.offset_bottom = 700
	debug_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	debug_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	debug_label.add_theme_constant_override("outline_size", 5)
	debug_label.visible = false
	root.add_child(debug_label)

func _build_alerts() -> void:
	alerts_box = VBoxContainer.new()
	alerts_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	alerts_box.position = Vector2(12, 58)
	alerts_box.custom_minimum_size = Vector2(430, 0)
	alerts_box.add_theme_constant_override("separation", 4)
	alerts_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(alerts_box)

# ------------------------------------------------------------------ events

func _on_alert(text: String, kind: String, zone_id: String, pos: Vector3) -> void:
	var col: Color = UiTheme.TEXT
	var edge: Color = UiTheme.LINE
	match kind:
		"danger": col = Color(1.0, 0.8, 0.75); edge = UiTheme.RED
		"discovery": col = Color(0.8, 1.0, 0.9); edge = UiTheme.GREEN
		"error": col = Color(1.0, 0.85, 0.6); edge = UiTheme.YELLOW
		"info": edge = UiTheme.BLUE
	# de-duplicate identical alerts
	for c: Node in alerts_box.get_children():
		if c.get_meta("text", "") == text:
			c.set_meta("life", 7.0)
			return
	var p: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = UiTheme.box(Color(0.04, 0.055, 0.08, 0.9), edge, 0, 2, 7)
	sb.border_width_left = 4
	p.add_theme_stylebox_override("panel", sb)
	var l: Label = UiTheme.label(text, 17, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(410, 0)
	p.add_child(l)
	p.set_meta("text", text)
	p.set_meta("life", 9.0 if kind != "error" else 4.0)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and zone_id != "":
			world.jump_to(zone_id, pos))
	alerts_box.add_child(p)
	while alerts_box.get_child_count() > 7:
		var first: Node = alerts_box.get_child(0)
		alerts_box.remove_child(first)
		first.queue_free()

func _on_subtitle(text: String, duration: float) -> void:
	subtitle.text = text
	subtitle.modulate.a = 1.0
	subtitle_t = duration

## One button per capital ship we own: name, hull and where it is. Click to select it.
func _refresh_fleet() -> void:
	var mine: Array = world.orbital.ships_of("tauri")
	var sig: String = ""
	for s: Dictionary in mine:
		sig += "%d:%d:%s:%s:%d|" % [int(s["uid"]), int(100.0 * float(s["hp"]) / float(s["max_hp"])), str(s["state"]), str(s["loc"]), int(ceil(float(s["eta"])))]
	if sig == _fleet_sig:
		return
	_fleet_sig = sig
	for c: Node in fleet_box.get_children():
		c.queue_free()
	for s: Dictionary in mine:
		var b: Button = Button.new()
		b.focus_mode = Control.FOCUS_NONE
		var pct: int = int(100.0 * float(s["hp"]) / float(s["max_hp"]))
		var where: String = ("HYPER %ds" % int(ceil(float(s["eta"])))) if str(s["state"]) == "hyper" else str(DataDB.planets[str(s["loc"])]["name"]).to_upper()
		b.text = "%s %d%%  %s" % [str(s["name"]).to_upper(), pct, where]
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_color_override("font_color", UiTheme.GREEN if pct > 60 else (UiTheme.YELLOW if pct > 30 else UiTheme.RED))
		b.tooltip_text = "%s - %s\nHull %d / %d\nClick to select the ship." % [str(s["name"]), world.orbital.status_text(s), int(s["hp"]), int(s["max_hp"])]
		var ref: Dictionary = s
		b.pressed.connect(func() -> void: controller.select_ship(ref))
		fleet_box.add_child(b)

func open_dial_dialog(title: String, cb: Callable) -> void:
	dial.open(title, cb)

func _build_banner() -> void:
	banner = PanelContainer.new()
	banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner.offset_top = 400
	banner.offset_bottom = 580
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = UiTheme.box(Color(0.02, 0.03, 0.05, 0.86), UiTheme.YELLOW, 0, 0, 14)
	sb.border_width_top = 3
	sb.border_width_bottom = 3
	banner.add_theme_stylebox_override("panel", sb)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(vb)
	for i: int in 3:
		var l: Label = UiTheme.label("", [20, 54, 20][i], [UiTheme.DIM, UiTheme.YELLOW, UiTheme.TEXT][i])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i == 1:
			l.add_theme_font_override("font", UiTheme.font_stencil())
		vb.add_child(l)
	banner.visible = false
	root.add_child(banner)

## Full-width age-up banner: who, the age name and a paraphrased line.
func _on_age_changed(faction: String, n: int) -> void:
	var ad: Dictionary = GameState.age_def(faction, n)
	var ls: Array = banner.get_child(0).get_children()
	var mine: bool = faction == "tauri"
	(ls[0] as Label).text = "STARGATE COMMAND ENTERS" if mine else "THE GOA'ULD ENTER"
	(ls[1] as Label).text = "AGE %s  -  %s" % [GameState.AGE_ROMAN[n], str(ad.get("name", "")).to_upper()]
	(ls[1] as Label).add_theme_color_override("font_color", UiTheme.YELLOW if mine else UiTheme.RED)
	(ls[2] as Label).text = "\"%s\"" % str(ad.get("quote", ""))
	var sb: StyleBoxFlat = banner.get_theme_stylebox("panel")
	sb.border_color = UiTheme.YELLOW if mine else UiTheme.RED
	banner.visible = true
	banner.modulate.a = 0.0
	banner_t = 7.0 if mine else 5.0

func toggle_archive() -> void:
	if menus.any_open():
		return
	galaxy.close()
	dial.close()
	tech.close()
	economy.close()
	archive.toggle()

## Tech tree / economy screens: one at a time, never over the pause menu.
func toggle_screen(which: String) -> void:
	if menus.any_open():
		return
	var p: ScreenPanel = tech if which == "tech" else economy
	var other: ScreenPanel = economy if which == "tech" else tech
	other.close()
	archive.close()
	galaxy.close()
	p.toggle()

func toggle_galaxy() -> void:
	if menus.any_open():
		return
	if galaxy.visible:
		galaxy.close()
	else:
		dial.close()
		archive.close()
		galaxy.open()

func _cmd_pressed(i: int) -> void:
	if i < cmds.size() and bool(cmds[i].get("enabled", true)):
		(cmds[i]["fn"] as Callable).call()
		Audio.play_ui("click", 0.5)
		_refresh()

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey:
		var ke: InputEventKey = ev
		if not ke.pressed or ke.echo:
			return
		if ke.keycode == KEY_TAB or (ke.keycode == KEY_M and not controller.cam.blocked_keys.has(KEY_M)):
			toggle_galaxy()
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_F6:
			toggle_archive()
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_F7 or ke.keycode == KEY_F8:
			toggle_screen("tech" if ke.keycode == KEY_F7 else "economy")
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_F9:
			debug_label.visible = not debug_label.visible
		elif ke.keycode == KEY_ESCAPE:
			if age_panel.visible:
				age_panel.visible = false
			elif archive.visible:
				archive.close()
			elif tech.visible:
				tech.close()
			elif economy.visible:
				economy.close()
			elif galaxy.visible:
				galaxy.close()
			elif dial.visible:
				dial.close()
			elif world.cam.in_cinematic():
				world.cam.skip_cinematic()
			elif controller.mode != "normal" or controller.menu != "" or not controller.selection.is_empty() or controller.selected_gate:
				return   # the controller handles it
			else:
				menus.toggle_pause()
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_F10:
			menus.toggle_pause()
		elif ke.keycode == KEY_P or ke.keycode == KEY_PAUSE:
			world.user_paused = not world.user_paused
			Audio.play_ui("click")
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_EQUAL or ke.keycode == KEY_KP_ADD or ke.keycode == KEY_MINUS or ke.keycode == KEY_KP_SUBTRACT:
			change_speed(1 if (ke.keycode == KEY_EQUAL or ke.keycode == KEY_KP_ADD) else -1)
			get_viewport().set_input_as_handled()

## Step the game speed through 0.5x / 1x / 1.5x / 2x.
func change_speed(step: int) -> void:
	var i: int = World.SPEEDS.find(world.speed)
	i = clampi((i if i >= 0 else 1) + step, 0, World.SPEEDS.size() - 1)
	world.speed = float(World.SPEEDS[i])
	Audio.play_ui("click")
	EventBus.alert.emit("Game speed x%s" % str(world.speed), "info", "", Vector3.ZERO)

# ------------------------------------------------------------------ refresh

func _process(delta: float) -> void:
	if banner_t > 0.0:
		banner_t -= delta
		banner.modulate.a = clampf(banner_t * 1.2, 0.0, 1.0) * clampf((7.3 - banner_t) * 2.0, 0.0, 1.0)
		if banner_t <= 0.0:
			banner.visible = false
	if world == null or world.active_zone == null:
		return
	controller.ui_block = modal_open()
	objectives.visible = not modal_open() and not age_panel.visible
	world.cam.input_enabled = not modal_open()
	if subtitle_t > 0.0:
		subtitle_t -= delta
		if subtitle_t <= 0.0:
			var tw: Tween = create_tween()
			tw.tween_property(subtitle, "modulate:a", 0.0, 0.4)
	for c: Node in alerts_box.get_children():
		var life: float = float(c.get_meta("life")) - delta
		c.set_meta("life", life)
		(c as Control).modulate.a = clampf(life, 0.0, 1.0)
		if life <= 0.0:
			c.queue_free()
	_refresh_t -= delta
	if _refresh_t <= 0.0:
		_refresh_t = 0.12
		_refresh()

func _refresh() -> void:
	var f: Dictionary = GameState.factions["tauri"]
	var ag: int = GameState.age("tauri")
	age_btn.text = "AGE %s" % GameState.AGE_ROMAN[ag]
	age_btn.modulate = Color(1.0, 0.9, 0.4) if ag < GameState.MAX_AGE and GameState.age_locked("tauri") == "" and not GameState.flags.has("aging_tauri") else Color.WHITE
	for k: String in res_labels:
		(res_labels[k] as Label).text = "∞" if GameState.is_infinite(k) else str(int(float(f["res"][k])))
	_bonus_t -= 1
	if _bonus_t <= 0:
		_bonus_t = 30
		var tip: String = "Supplies and Materials: unlimited (Earth's industry).\nNaquadah is not found on Earth: mine it off-world, trade with allies or take Goa'uld mines.\nNaquadah income, last minute: %d" % int(round(GameState.naq_per_min("tauri")))
		for line: String in GameState.bonus_lines("tauri"):
			tip += "\n" + line
		for ir: Control in res_icons:
			ir.tooltip_text = tip
		for l: Label in res_labels.values():
			l.tooltip_text = tip
	pop_label.text = "%d/%d" % [int(f["pop"]), int(f["pop_cap"])]
	pop_label.add_theme_color_override("font_color", UiTheme.RED if int(f["pop"]) >= int(f["pop_cap"]) else UiTheme.TEXT)
	var z: PlanetZone = world.active_zone
	planet_label.text = str(z.def["name"]).to_upper()
	var o: String = GameState.owner_of(z.id)
	var home: bool = z.id == "earth" or GameState.is_sub(z.id)
	owner_label.text = "  %s  " % UiTheme.owner_text(o) if not home else ("  Stargate Command  " if z.id == "earth" else "  Earth surface  ")
	owner_label.add_theme_color_override("font_color", UiTheme.owner_color(o) if not home else UiTheme.BLUE)
	var ts: Dictionary = world.transit_summary("tauri")
	var tt: PackedStringArray = PackedStringArray()
	for d: String in ts:
		tt.append("  TRANSPORT -> %s: %d unit%s, %d s" % ["AREA 51" if d == "area51" else "SGC", int(ts[d][0]), "" if int(ts[d][0]) == 1 else "s", int(ceil(float(ts[d][1])))])
	transit_label.text = "".join(tt)
	_refresh_fleet()
	var g: Stargate = z.gate
	if g == null:
		gate_label.text = ""
	else:
		gate_label.text = ("GATE: " + g.status_text()) if g.is_busy() else ""
		gate_label.add_theme_color_override("font_color", UiTheme.RED if (g.state == Stargate.ST_INCOMING or g.state == Stargate.ST_OPEN_IN) else UiTheme.BLUE)
	var t: int = int(GameState.time)
	clock_label.text = "%02d:%02d" % [t / 60, t % 60]
	if world.user_paused:
		clock_label.text += "  PAUSED"
	elif world.speed != 1.0:
		clock_label.text += "  x%s" % str(world.speed)
	var idle: int = controller.idle_worker_count()
	idle_btn.text = "Idle: %d" % idle
	idle_btn.modulate = Color(1, 1, 1) if idle > 0 else Color(1, 1, 1, 0.45)
	# research progress in the top bar
	var rq: Dictionary = {}
	for zz: PlanetZone in world.zone_list:
		for b: Building in zz.buildings:
			if b.faction == "tauri" and not b.queue.is_empty() and str(b.queue[0]["kind"]) != "unit":
				rq = b.queue[0]
	if rq.is_empty():
		research_bar.visible = false
		research_label.text = ""
	else:
		research_bar.visible = true
		research_bar.value = 100.0 * float(rq["t"]) / float(rq["time"])
		var nm: String
		match str(rq["kind"]):
			"research": nm = str(DataDB.research[str(rq["id"])]["name"])
			"upgrade": nm = str(DataDB.upgrades[str(rq["id"])]["name"])
			"age": nm = "Age %s" % GameState.AGE_ROMAN[int(rq["id"])]
			_: nm = "Level %s" % str(rq["id"])
		research_label.text = nm
	# command card
	cmds = controller.get_commands()
	for i: int in cmd_buttons.size():
		var b2: CmdButton = cmd_buttons[i]
		if i < cmds.size():
			b2.set_cmd(cmds[i])
		else:
			b2.set_cmd({})
	match controller.mode:
		"attack_move": hint_label.text = "ATTACK-MOVE: left-click a destination (right-click cancels)"
		"place": hint_label.text = "Left-click to place  |  R rotate  |  Shift: place several  |  right-click / Esc cancel"
		_: hint_label.text = ""
	sel_panel.queue_redraw()
	if debug_label.visible:
		debug_label.text = world.ai.debug_text()


class DragOverlay extends Control:
	var controller: PlayerController
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		if controller != null and controller.dragging:
			draw_rect(controller.drag_rect, Color(0.4, 1.0, 0.5, 0.12), true)
			draw_rect(controller.drag_rect, Color(0.5, 1.0, 0.6, 0.9), false, 1.5)


class CmdButton extends Button:
	var icon_rect: TextureRect
	var key_label: Label
	var cmd: Dictionary = {}
	func _init() -> void:
		icon_rect = TextureRect.new()
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon_rect.offset_left = 10; icon_rect.offset_top = 12; icon_rect.offset_right = -10; icon_rect.offset_bottom = -8
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(icon_rect)
		key_label = Label.new()
		key_label.position = Vector2(5, 0)
		key_label.add_theme_font_size_override("font_size", 15)
		key_label.add_theme_color_override("font_color", UiTheme.YELLOW)
		key_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		key_label.add_theme_constant_override("outline_size", 4)
		key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(key_label)
	func set_cmd(c: Dictionary) -> void:
		cmd = c
		if c.is_empty():
			icon_rect.texture = null
			key_label.text = ""
			tooltip_text = ""
			disabled = true
			modulate = Color(1, 1, 1, 0.35)
			return
		var en: bool = bool(c.get("enabled", true))
		var cost: Dictionary = c.get("cost", {})
		var afford: bool = cost.is_empty() or GameState.can_afford("tauri", cost)
		disabled = not en
		modulate = Color(1, 1, 1, 1)
		icon_rect.texture = Kit.icon(str(c["icon"]))
		var col: Color = Color(0.9, 0.94, 0.98)
		if bool(c.get("active", false)):
			col = UiTheme.YELLOW
		if not en:
			col = Color(0.4, 0.44, 0.48)
		elif not afford:
			col = Color(0.95, 0.4, 0.3)
		icon_rect.modulate = col
		var hk: String = str(c.get("hotkey", ""))
		key_label.text = "Esc" if hk == "Escape" else ("Bksp" if hk == "Backspace" else hk)
		var tip: String = str(c["label"])
		if hk != "":
			tip += "  [%s]" % key_label.text
		if not cost.is_empty():
			tip += "\nCost: " + DataDB.cost_text(cost)
		tip += "\n" + str(c["tip"])
		tooltip_text = tip
