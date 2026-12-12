class_name Hud
extends CanvasLayer
const French := preload("res://scripts/ui/french.gd")
## In-game HUD: top bar, minimap, selection panel, command card, alerts, subtitles and modal dialogs.

var res_icons: Array = []
var _bonus_t: int = 0
var world: World
var tour: Control
var contact: Control
var orion_bar: Control
var missions: Control
var briefing: Control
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
var command_card: PanelContainer
var command_nav: HBoxContainer
var command_previous: Button
var command_next: Button
var command_page_label: Label
var _command_page: int = 0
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
	if GalaxyCampaign.enabled():
		contact=preload("res://scripts/ui/local_contact.gd").new()
		contact.setup(self)
		orion_bar=preload("res://scripts/ui/orion_bar.gd").new()
		orion_bar.setup(self)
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
	age_panel.setup(world)
	_build_banner()
	if w.living():
		missions=preload("res://scripts/ui/mission_board.gd").new()
		missions.setup(self)
		briefing=preload("res://scripts/ui/sg1_briefing.gd").new()
		briefing.setup(self)
	EventBus.age_changed.connect(_on_age_changed)
	menus = GameMenus.new()
	root.add_child(menus)
	menus.setup(self)
	EventBus.alert.connect(_on_alert)
	EventBus.subtitle.connect(_on_subtitle)
	EventBus.selection_changed.connect(func() -> void: _command_page = 0)
	EventBus.game_over.connect(func(_v: bool, _r: String) -> void: menus.show_end())
	EventBus.planet_discovered.connect(func(id: String, stage: int) -> void:
		if stage == GameState.STAGE_KNOWN:
			galaxy.flash_planet(id))
	if GameState.flags.has("sgc_visit_v1"):
		tour=preload("res://scripts/ui/sgc_visit.gd").new()
		tour.setup(self)

func modal_open() -> bool:
	return (briefing!=null and briefing.visible) or (missions!=null and missions.visible) or dial.visible or galaxy.visible or archive.visible or tech.visible or economy.visible or menus.any_open()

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
	var sb: StyleBoxFlat = UiTheme.box(UiTheme.NAVY, UiTheme.LINE, 0, 0, 6)
	sb.border_width_bottom = 2
	sb.content_margin_left = 16
	sb.content_margin_right = 12
	bar.add_theme_stylebox_override("panel", sb)
	root.add_child(bar)
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	bar.add_child(hb)
	var cols: Dictionary = {"supplies": UiTheme.GOLD, "materials": UiTheme.TEXT, "naquadah": PlayerController.SITE_CLEAR}
	for k: String in ["supplies", "materials", "naquadah"]:
		var ir: TextureRect = _icon_rect(k, 28, cols[k])
		ir.mouse_filter = Control.MOUSE_FILTER_STOP
		ir.tooltip_text = French.term(k.capitalize())
		hb.add_child(ir)
		res_icons.append(ir)
		var l: Label = UiTheme.label("0", 22, UiTheme.TEXT, UiTheme.font_bold())
		l.custom_minimum_size = Vector2(45, 0)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		hb.add_child(l)
		res_labels[k] = l
	hb.add_child(_icon_rect("population", 28, UiTheme.BLUE))
	pop_label = UiTheme.label("0/0", 22, UiTheme.TEXT, UiTheme.font_bold())
	pop_label.custom_minimum_size = Vector2(58, 0)
	hb.add_child(pop_label)
	age_btn = Button.new()
	age_btn.icon = Kit.icon("age")
	age_btn.expand_icon = true
	age_btn.custom_minimum_size = Vector2(98, 0)
	age_btn.focus_mode = Control.FOCUS_NONE
	age_btn.tooltip_text = "Âge actuel et conditions pour passer à l’âge suivant."
	age_btn.pressed.connect(func() -> void:
		age_panel.position = Vector2(maxf(age_btn.global_position.x, 440.0), age_btn.global_position.y + age_btn.size.y + 8.0)
		age_panel.toggle())
	hb.add_child(age_btn)
	var sp1: Control = Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(sp1)
	planet_label = UiTheme.heading("TERRE", 26)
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
	idle_btn.text = "Ingénieurs 0"
	idle_btn.tooltip_text = "Cliquez pour rejoindre un ingénieur inoccupé. Raccourci [.]"
	idle_btn.focus_mode = Control.FOCUS_NONE
	idle_btn.pressed.connect(func() -> void: controller._cycle_idle_worker())
	hb.add_child(idle_btn)
	var gb: Button = Button.new()
	gb.text = "ATLAS [Tab]"
	gb.icon = Kit.icon("galaxy")
	gb.expand_icon = true
	gb.custom_minimum_size = Vector2(128, 0)
	gb.tooltip_text = "Afficher les mondes, les pistes et les routes de la flotte."
	gb.focus_mode = Control.FOCUS_NONE
	gb.pressed.connect(func() -> void: toggle_galaxy())
	hb.add_child(gb)
	var ab: Button = Button.new()
	ab.text = "ARCHIVES [F6]"
	ab.icon = Kit.icon("archive")
	ab.expand_icon = true
	ab.custom_minimum_size = Vector2(128, 0)
	ab.focus_mode = Control.FOCUS_NONE
	ab.tooltip_text = "Consulter les artefacts de l’expédition."
	ab.pressed.connect(func() -> void: toggle_archive())
	hb.add_child(ab)
	for spec: Array in [["TECH [F7]", "Constructions, unités et recherches par âge.", func() -> void: toggle_screen("tech")],
			["ÉCO [F8]", "Revenus, production et affectations.", func() -> void: toggle_screen("economy")]]:
		var xb: Button = Button.new()
		xb.text = str(spec[0])
		xb.custom_minimum_size = Vector2(92, 0)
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
	command_card = PanelContainer.new()
	command_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	command_card.offset_left = -398
	command_card.offset_right = -10
	command_card.offset_top = -246
	command_card.offset_bottom = -10
	root.add_child(command_card)
	var command_body: VBoxContainer = VBoxContainer.new()
	command_body.add_theme_constant_override("separation", 5)
	command_card.add_child(command_body)
	command_nav = HBoxContainer.new()
	command_nav.hide()
	command_body.add_child(command_nav)
	command_previous = Button.new()
	command_previous.text = "‹"
	command_previous.tooltip_text = "Commandes précédentes"
	command_previous.focus_mode = Control.FOCUS_NONE
	command_previous.pressed.connect(func() -> void: _turn_command_page(-1))
	command_nav.add_child(command_previous)
	command_page_label = UiTheme.label("", 17, UiTheme.TEXT, UiTheme.font_bold())
	command_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	command_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	command_nav.add_child(command_page_label)
	command_next = Button.new()
	command_next.text = "›"
	command_next.tooltip_text = "Commandes suivantes"
	command_next.focus_mode = Control.FOCUS_NONE
	command_next.pressed.connect(func() -> void: _turn_command_page(1))
	command_nav.add_child(command_next)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	command_body.add_child(grid)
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
	hint_label.offset_left = -440
	hint_label.offset_right = 440
	hint_label.offset_top = -293
	hint_label.offset_bottom = -244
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
	text = French.message(text)
	var col: Color = UiTheme.TEXT
	var edge: Color = UiTheme.LINE
	match kind:
		"danger": col = Color(1.0, 0.8, 0.75); edge = UiTheme.RED
		"discovery": col = Color(0.8, 1.0, 0.9); edge = UiTheme.GREEN
		"error": col = Color(1.0, 0.85, 0.6); edge = UiTheme.YELLOW
		"info": edge = UiTheme.BLUE
		"operation": edge = UiTheme.GOLD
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
			if kind=="operation" and missions!=null:
				missions.open(zone_id)
			else:
				world.jump_to(zone_id, pos))
	alerts_box.add_child(p)
	while alerts_box.get_child_count() > 7:
		var first: Node = alerts_box.get_child(0)
		alerts_box.remove_child(first)
		first.queue_free()

func _on_subtitle(text: String, duration: float) -> void:
	text = French.message(text)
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
		b.tooltip_text = "%s · %s\nCoque %d / %d\nCliquez pour sélectionner le vaisseau." % [str(s["name"]), world.orbital.status_text(s), int(s["hp"]), int(s["max_hp"])]
		var ref: Dictionary = s
		b.pressed.connect(func() -> void: controller.select_ship(ref))
		fleet_box.add_child(b)

func open_dial_dialog(title: String, cb: Callable, troops: Array=[]) -> void:
	dial.open(title, cb, troops)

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
	(ls[0] as Label).text = "NOUVEL ÂGE DU SGC" if mine else "PROGRESSION DES GOA’ULDS"
	(ls[1] as Label).text = "ÂGE %s  ·  %s" % [GameState.AGE_ROMAN[n], str(ad.get("name", "")).to_upper()]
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
		tech.close()
		economy.close()
		age_panel.hide()
		galaxy.open()

func _cmd_pressed(slot: int) -> void:
	var i: int = _command_page * cmd_buttons.size() + slot
	if i < cmds.size() and bool(cmds[i].get("enabled", true)):
		(cmds[i]["fn"] as Callable).call()
		Audio.play_ui("click", 0.5)
		_refresh()

func _turn_command_page(direction: int) -> void:
	_command_page = maxi(0, _command_page + direction)
	_refresh_command_card()
	Audio.play_ui("click", 0.5)

func _refresh_command_card() -> void:
	var capacity: int = cmd_buttons.size()
	var pages: int = maxi(1, ceili(float(cmds.size()) / float(capacity)))
	_command_page = clampi(_command_page, 0, pages - 1)
	command_nav.visible = pages > 1
	command_card.offset_top = -282 if command_nav.visible else -246
	command_previous.disabled = _command_page == 0
	command_next.disabled = _command_page == pages - 1
	command_page_label.text = "%s  ·  %d / %d" % ["Constructions" if controller.menu == "build" else "Commandes", _command_page + 1, pages]
	for slot: int in capacity:
		var button: CmdButton = cmd_buttons[slot]
		var command_index: int = _command_page * capacity + slot
		button.set_cmd(cmds[command_index] if command_index < cmds.size() else {})

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey:
		var ke: InputEventKey = ev
		if not ke.pressed or ke.echo:
			return
		if missions!=null and missions.visible:
			if ke.keycode in [KEY_O,KEY_ESCAPE]: missions.close()
			elif ke.keycode in [KEY_P,KEY_PAUSE]: world.user_paused=not world.user_paused
			get_viewport().set_input_as_handled()
			return
		if ke.keycode==KEY_O and missions!=null and galaxy.visible and galaxy.raid_button.is_visible_in_tree():
			var selected:=galaxy.selected
			galaxy.close()
			missions.open(selected)
			get_viewport().set_input_as_handled()
		elif ke.keycode==KEY_O and missions!=null and not modal_open() and not world.paused and controller.mode=="normal" and not controller.cam.blocked_keys.has(KEY_O):
			missions.open()
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_TAB or (ke.keycode == KEY_M and not controller.cam.blocked_keys.has(KEY_M)):
			toggle_galaxy()
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_F6:
			toggle_archive()
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_F7 or ke.keycode == KEY_F8:
			toggle_screen("tech" if ke.keycode == KEY_F7 else "economy")
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_F9:
			if ke.shift_pressed or orion_bar==null: debug_label.visible = not debug_label.visible
			elif orion_bar.visible: orion_bar.focus_team()
			elif not modal_open() and not world.paused:
				EventBus.alert.emit("SG-1 rejoindra le SGC après l’incursion.","info","",Vector3.ZERO)
			get_viewport().set_input_as_handled()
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
			elif orion_bar!=null and orion_bar.drawer.visible:
				orion_bar.drawer.hide()
			elif contact!=null and contact.card.visible:
				contact.close()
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
	EventBus.alert.emit("Vitesse de jeu ×%s" % str(world.speed), "info", "", Vector3.ZERO)

# ------------------------------------------------------------------ refresh

func _process(delta: float) -> void:
	if banner_t > 0.0:
		banner.visible = not modal_open()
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
	age_btn.text = "ÂGE %s" % GameState.AGE_ROMAN[ag]
	age_btn.modulate = Color(1.0, 0.9, 0.4) if ag < GameState.max_age("tauri") and GameState.age_locked("tauri") == "" and not GameState.flags.has("aging_tauri") else Color.WHITE
	for k: String in res_labels:
		(res_labels[k] as Label).text = "∞" if GameState.is_infinite(k) else str(int(float(f["res"][k])))
	_bonus_t -= 1
	if _bonus_t <= 0:
		_bonus_t = 30
		var tip: String = "Vivres et matériaux illimités grâce à l’industrie terrestre.\nPour obtenir du naquadah, commercez avec vos alliés ou exploitez des mines sur d’autres planètes.\nRevenus de la dernière minute · %d" % int(round(GameState.naq_per_min("tauri")))
		for line: String in GameState.bonus_lines("tauri"):
			tip += "\n" + line
		for ir: Control in res_icons:
			ir.tooltip_text = tip
		for l: Label in res_labels.values():
			l.tooltip_text = tip
	pop_label.text = "%d/%d" % [int(f["pop"]), int(f["pop_cap"])]
	pop_label.add_theme_color_override("font_color", UiTheme.RED if int(f["pop"]) >= int(f["pop_cap"]) else UiTheme.TEXT)
	var z: PlanetZone = world.active_zone
	planet_label.text = UiTheme.world_name(z.id).to_upper()
	var o: String = GameState.owner_of(z.id)
	var home: bool = z.id == "earth" or GameState.is_sub(z.id)
	owner_label.text = "  %s  " % UiTheme.owner_text(o) if not home else ("  SGC  " if z.id == "earth" else "  Nevada  ")
	owner_label.add_theme_color_override("font_color", UiTheme.owner_color(o) if not home else UiTheme.BLUE)
	var ts: Dictionary = world.transit_summary("tauri")
	var tt: PackedStringArray = PackedStringArray()
	for d: String in ts:
		tt.append("  TRANSPORT → %s · %d unité%s, %d s" % ["ZONE 51" if d == "area51" else "SGC", int(ts[d][0]), "" if int(ts[d][0]) == 1 else "s", int(ceil(float(ts[d][1])))])
	transit_label.text = "".join(tt)
	_refresh_fleet()
	var g: Stargate = z.gate
	if g == null:
		gate_label.text = ""
	else:
		match g.state:
			Stargate.ST_DIAL: gate_label.text = "Porte · Composition"
			Stargate.ST_INCOMING: gate_label.text = "Porte · Signal entrant"
			Stargate.ST_KAWOOSH: gate_label.text = "Porte · Activation"
			Stargate.ST_OPEN_IN: gate_label.text = "Porte · Connexion entrante"
			Stargate.ST_OPEN_OUT: gate_label.text = "Porte · Ouverte"
			Stargate.ST_CLOSING: gate_label.text = "Porte · Fermeture"
			_: gate_label.text = ""
		gate_label.tooltip_text = g.status_text()
		gate_label.add_theme_color_override("font_color", UiTheme.RED if (g.state == Stargate.ST_INCOMING or g.state == Stargate.ST_OPEN_IN) else UiTheme.BLUE)
	var t: int = int(GameState.time)
	clock_label.text = "%02d:%02d" % [t / 60, t % 60]
	if world.user_paused:
		clock_label.text += "  PAUSE"
	elif world.speed != 1.0:
		clock_label.text += "  x%s" % str(world.speed)
	var idle: int = controller.idle_worker_count()
	idle_btn.text = "Ingénieurs %d" % idle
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
			"age": nm = "Âge %s" % GameState.AGE_ROMAN[int(rq["id"])]
			_: nm = "Niveau %s" % str(rq["id"])
		research_label.text = nm
	# command card
	cmds = controller.get_commands()
	_refresh_command_card()
	hint_label.add_theme_color_override("font_color", UiTheme.YELLOW)
	match controller.mode:
		"patrol": hint_label.text = "PATROUILLE  ·  Clic gauche pour placer le point de demi-tour. Clic droit pour annuler."
		"attack_move": hint_label.text = "MARCHE D’ATTAQUE · Clic gauche pour choisir la destination, clic droit pour annuler"
		"place":
			var bd: Dictionary = DataDB.buildings[controller.place_type]
			var title: String = "Avant-poste" if controller.place_type == "fob" else str(bd["name"])
			var site: String = "Site constructible" if controller.ghost_ok else _placement_issue(controller.place_issue, bd)
			hint_label.text = "%s  •  %s\nClic placer  /  R pivoter  /  Maj enchaîner  /  Échap annuler" % [title, site]
			hint_label.add_theme_color_override("font_color", PlayerController.SITE_CLEAR if controller.ghost_ok else PlayerController.SITE_BLOCKED)
		_: hint_label.text = ""
	subtitle.offset_top = -330 if hint_label.text.is_empty() else -380
	subtitle.offset_bottom = -250 if hint_label.text.is_empty() else -300
	sel_panel.queue_redraw()
	if debug_label.visible:
		debug_label.text = world.ai.debug_text()


func _placement_issue(issue: String, bd: Dictionary) -> String:
	if issue.begins_with("Must be within"):
		return "Restez à %d m de la Porte" % int(bd["near_gate"])
	if issue.begins_with("Must be built next to"):
		return "Rapprochez-vous des cristaux de naquadah"
	match issue:
		"Out of bounds": return "Hors de la zone de construction"
		"Road": return "Laissez la route libre"
		"Blocked": return "Site encombré"
		"Ground too uneven": return "Terrain trop accidenté"
		"Unexplored": return "Zone à explorer"
		"Sector sealed": return "Secteur verrouillé"
		"Only one command post per planet": return "Un poste de commandement existe déjà"
	return issue


class DragOverlay extends Control:
	var controller: PlayerController
	func _process(_d: float) -> void:
		queue_redraw()
	# Draw only the lead unit's route, even for a large formation. Do not
	# query paths for future orders or disclose detours in the fog.
	func _routes() -> void:
		if controller==null or controller.ui_block or controller.selection.is_empty(): return
		var u:=controller.selection.front() as Unit
		if not is_instance_valid(u) or not u.alive or u.in_transit or u.faction!="tauri" or u.zone!=controller.zone(): return
		var cam:=controller.cam
		if cam.in_cinematic(): return
		var orders:=u.orders.duplicate()
		if u.cur.get("type","")=="move":
			orders.push_front(u.cur)
		if orders.is_empty(): return
		var n:=0
		var color:=UiTheme.GREEN
		for o: Dictionary in orders:
			if not o.has("pos") or o.get("type")!="move": break
			n+=1
			var patrol:=o.has("patrol")
			color=UiTheme.BLUE if patrol else (UiTheme.GOLD if o.get("amove",false) else UiTheme.GREEN)
			if n==1 and u.state==Unit.S.MOVE:
				var from:=u.position
				for j in range(u.path_i,u.path.size()):
					var point:=u.zone.snap(u.path[j])
					# Stop drawing at the first unobserved cell.
					var visible_leg:=true
					var samples:=maxi(1,ceili(point.distance_to(from)/PlanetZone.FOG_CELL))
					for k in range(1,samples+1):
						if not u.zone.is_visible_at(from.lerp(point,float(k)/samples)):
							visible_leg=false
							break
					if not visible_leg: break
					if not cam.is_behind(from) and not cam.is_behind(point):
						var a:=cam.to_screen(from)
						var b:=cam.to_screen(point)
						if a.distance_to(b)<3.*size.length():
							draw_dashed_line(a,b,Color(UiTheme.NAVY,.6),3.8,7.)
							draw_dashed_line(a,b,Color(color,.9),2.,7.)
					from=point
			if n==1 and o.has("origin") and cam.is_on_screen(o.origin):
				draw_arc(cam.to_screen(o.origin),10.,0.,TAU,20,color,2.,true)
			if cam.is_on_screen(o.pos):
				var p:=cam.to_screen(o.pos)
				var marked:=patrol or orders.size()>1
				var radius:=13. if marked else 5.5
				draw_circle(p,radius,UiTheme.NAVY)
				draw_arc(p,radius,0.,TAU,24,color,1.7,true)
				if marked:
					draw_string(UiTheme.font_bold(),p+Vector2(-13,5),("R" if patrol else str(n)),HORIZONTAL_ALIGNMENT_CENTER,26,16,color)
			if n>=12: break

	func _draw() -> void:
		_routes()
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
		icon_rect.texture = Formation.icon(c["shape"]) if c.has("shape") else Kit.icon(str(c["icon"]))
		var col: Color = Color(0.9, 0.94, 0.98)
		if c.has("specialist"): col=PlayerController.Orion.COLORS[c.specialist]
		if bool(c.get("active", false)):
			col = UiTheme.YELLOW
		if not en:
			col = Color(0.4, 0.44, 0.48)
		elif not afford:
			col = Color(0.95, 0.4, 0.3)
		icon_rect.modulate = col
		var hk: String = str(c.get("hotkey", ""))
		key_label.text = "Échap" if hk == "Escape" else ("Retour" if hk == "Backspace" else hk)
		var tip: String = str(c["label"])
		if hk != "":
			tip += "  [%s]" % key_label.text
		if not cost.is_empty():
			tip += "\nCoût · " + DataDB.cost_text(cost)
		if int(c.get("remaining",0))>0:
			key_label.text="%d s"%c.remaining
			tip+=" · Disponible dans "+key_label.text
		tip += "\n" + str(c["tip"])
		tooltip_text = tip
