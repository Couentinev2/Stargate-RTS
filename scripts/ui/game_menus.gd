class_name GameMenus
extends Control
## Pause menu, settings panel and end-of-game screen.

var hud: Hud
var dim: ColorRect
var pause_panel: PanelContainer
var settings_panel: PanelContainer
var end_panel: PanelContainer
var help_panel: PanelContainer
var slots_panel: PanelContainer

func setup(h: Hud) -> void:
	hud = h
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim = ColorRect.new()
	dim.color = Color(0, 0.01, 0.03, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	add_child(dim)
	pause_panel = _centered(360)
	var vb: VBoxContainer = pause_panel.get_child(0)
	vb.add_child(_stencil("PAUSED", 34))
	_btn(vb, "RESUME", func() -> void: toggle_pause())
	_btn(vb, "SETTINGS", func() -> void:
		pause_panel.visible = false
		settings_panel.visible = true)
	_btn(vb, "HOW TO PLAY", func() -> void:
		pause_panel.visible = false
		help_panel.visible = true)
	var sv: Button = _btn(vb, "SAVE GAME", func() -> void: _open_slots(true))
	sv.disabled = hud != null and hud.world != null and hud.world.tutorial != null
	_btn(vb, "LOAD GAME", func() -> void: _open_slots(false))
	_btn(vb, "RESTART MISSION", func() -> void: _main().call("start_game", GameState.difficulty))
	_btn(vb, "MAIN MENU", func() -> void: _main().call("show_main_menu"))
	_btn(vb, "QUIT TO DESKTOP", func() -> void: get_tree().quit())
	settings_panel = _centered(520)
	build_settings(settings_panel.get_child(0), func() -> void:
		settings_panel.visible = false
		pause_panel.visible = true
		if hud.world != null:
			hud.world.apply_graphics())
	help_panel = _centered(760)
	var hv: VBoxContainer = help_panel.get_child(0)
	hv.add_child(_stencil("HOW TO PLAY", 30))
	var hl: Label = UiTheme.label(HELP_TEXT, 17)
	hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hl.custom_minimum_size = Vector2(720, 0)
	hv.add_child(hl)
	_btn(hv, "BACK", func() -> void:
		help_panel.visible = false
		pause_panel.visible = true)
	end_panel = _centered(640)
	slots_panel = _centered(560)

func _open_slots(saving: bool) -> void:
	pause_panel.visible = false
	slots_panel.visible = true
	var vb: VBoxContainer = slots_panel.get_child(0)
	for c: Node in vb.get_children():
		c.queue_free()
	build_slots(vb, saving, hud.world, func() -> void:
		slots_panel.visible = false
		pause_panel.visible = true,
		func(slot: String) -> void: _main().call("load_game", slot))

## One-line description of a save slot for the menus.
static func slot_text(slot: String) -> String:
	var name: String = "AUTOSAVE" if slot == "autosave" else "SLOT " + slot.substr(4)
	var inf: Dictionary = SaveGame.info(slot)
	if inf.is_empty():
		return name + "   -   empty"
	var t: int = int(float(inf.get("time", 0.0)))
	var ages: Dictionary = inf.get("ages", {})
	return "%s   -   %02d:%02d  Age %s  %s   (%s)" % [name, t / 60, t % 60, GameState.AGE_ROMAN[int(ages.get("tauri", 1))], ["Easy", "Normal", "Hard"][clampi(int(inf.get("difficulty", 1)), 0, 2)], str(inf.get("saved", "")).replace("T", " ")]

## Save/load slot list. Saving writes to a manual slot; loading calls on_load(slot).
static func build_slots(vb: VBoxContainer, saving: bool, world: World, on_back: Callable, on_load: Callable) -> void:
	vb.add_child(_stencil("SAVE GAME" if saving else "LOAD GAME", 30))
	for slot: String in SaveGame.SLOTS:
		if saving and slot == "autosave":
			continue
		var b: Button = _btn(vb, slot_text(slot), func() -> void: pass)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if saving:
			b.pressed.connect(func() -> void:
				var ok: bool = SaveGame.write(world, slot)
				EventBus.alert.emit("Game saved" if ok else "Could not save the game", "info" if ok else "warn", "", Vector3.ZERO)
				b.text = slot_text(slot))
		else:
			b.disabled = not SaveGame.exists(slot) or SaveGame.info(slot).is_empty()
			b.pressed.connect(func() -> void: on_load.call(slot))
	_btn(vb, "BACK", on_back)

const HELP_TEXT: String = "GOAL  Drive the Goa'uld from Chulak by destroying the Palace of Apophis. You lose if Stargate Command falls, or if every off-world foothold is lost for too long.\n\nCAMERA  WASD / arrow keys / screen edge to pan, mouse wheel to zoom, Q and E (or hold middle mouse) to rotate. F1-F5 jump between known worlds, Tab opens the galaxy map, Space jumps to the last alert.\n\nUNITS  Left-click or drag a box to select (mixed unit types move together), Shift+click adds or removes, double-click selects every unit of that type. Right-click to move, attack, gather or build. A = attack-move, S = stop, H = hold. Groups: ARMY (Ctrl+A) selects every combat unit here; + GROUP saves the selection, then click its number to select it, double-click to look at it, right-click to replace it (keyboard: Ctrl+1-9, then 1-9). Period cycles idle Engineers.\n\nECONOMY  Supplies and Materials are unlimited: Earth's industry backs the program, so troops and buildings only cost time and population. Naquadah is the scarce one, and Earth has none. Get it three ways: build a Naquadah Mine (K) next to crystals on another world (it runs dry in time, and the Goa'uld will come for it), ally with the Abydonians for a steady trade, or take the Goa'uld mines. Engineers can also carry naquadah by hand, and on Earth they dig out rock walls to make room. Ages, techs, unit lines and ships cost naquadah. The Requisitions Office speeds up training and the Fabrication Shop speeds up construction. Crew Quarters raise the population cap.\n\nTHE STARGATE  Select units and press G to send them through: they dial, wait clear of the vortex, and step in. Wormholes are one-way and close on their own. Send a MALP (V) first to scout a new address. Build a Forward Operating Base off-world to train troops there.\n\nDEFENCE  When the klaxon sounds an enemy is dialing in. Earth's iris stops anything arriving while it is set to Auto; elsewhere, keep MG nests and troops near the gate.\n\nSCREENS AND TIME  F6 Archive, F7 Tech tree, F8 Economy. P pauses, + and - change the game speed (x0.5 to x2). Save and load from the Menu (3 slots, plus an autosave every 5 minutes)."

static func _stencil(text: String, size: int) -> Label:
	var l: Label = UiTheme.heading(text, size)
	l.add_theme_font_override("font", UiTheme.font_stencil())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func _btn(parent: Node, text: String, fn: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void:
		Audio.play_ui("click", 0.5)
		fn.call())
	parent.add_child(b)
	return b

func _centered(width: float) -> PanelContainer:
	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = Vector2(width, 0)
	p.visible = false
	cc.add_child(p)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	return p

func _main() -> Node:
	return hud.world.get_parent()

func any_open() -> bool:
	return pause_panel.visible or settings_panel.visible or end_panel.visible or help_panel.visible or slots_panel.visible

func toggle_pause() -> void:
	if end_panel.visible:
		return
	var open: bool = not any_open()
	pause_panel.visible = open
	settings_panel.visible = false
	help_panel.visible = false
	slots_panel.visible = false
	dim.visible = open
	hud.world.paused = open

func show_end() -> void:
	pause_panel.visible = false
	settings_panel.visible = false
	help_panel.visible = false
	dim.visible = true
	var vb: VBoxContainer = end_panel.get_child(0)
	for c: Node in vb.get_children():
		vb.remove_child(c)
		c.queue_free()
	var win: bool = GameState.victory
	var head: Label = _stencil("MISSION ACCOMPLISHED" if win else "MISSION FAILED", 44)
	head.add_theme_color_override("font_color", UiTheme.GREEN if win else UiTheme.RED)
	vb.add_child(head)
	var why: Label = UiTheme.label(GameState.over_reason, 19)
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	why.custom_minimum_size = Vector2(600, 0)
	vb.add_child(why)
	var t: int = int(GameState.time)
	var a: Dictionary = GameState.factions["tauri"]["stats"]
	var b: Dictionary = GameState.factions["goauld"]["stats"]
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 40)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(grid)
	var rows: Array = [
		["", "TAU'RI", "GOA'ULD"],
		["Units trained", str(int(a["trained"])), str(int(b["trained"]))],
		["Units lost", str(int(a["lost"])), str(int(b["lost"]))],
		["Kills", str(int(a["kills"])), str(int(b["kills"]))],
		["Buildings lost", str(int(a["buildings_lost"])), str(int(b["buildings_lost"]))],
		["Resources gathered", str(int(float(a["gathered"]))), str(int(float(b["gathered"])))],
		["Worlds held", str(GameState.planets_owned("tauri")), str(GameState.planets_owned("goauld"))],
	]
	for r: Array in rows:
		for i: int in 3:
			var l: Label = UiTheme.label(str(r[i]), 19, UiTheme.DIM if i == 0 else UiTheme.TEXT, UiTheme.font_bold() if i > 0 else UiTheme.font_regular())
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
			l.custom_minimum_size = Vector2(190 if i == 0 else 110, 0)
			grid.add_child(l)
	var tl: Label = UiTheme.label("Mission time  %02d:%02d   -   Difficulty: %s" % [t / 60, t % 60, ["Easy", "Normal", "Hard"][clampi(GameState.difficulty, 0, 2)]], 17, UiTheme.DIM)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tl)
	if GameState.flags.has("tutorial_mode") and GameState.victory:
		_btn(vb, "START THE CAMPAIGN (NORMAL)", func() -> void:
			_main().set("tutorial_mode", false)
			_main().call("start_game", 1))
	_btn(vb, "PLAY AGAIN", func() -> void: _main().call("start_game", GameState.difficulty))
	_btn(vb, "MAIN MENU", func() -> void: _main().call("show_main_menu"))
	_btn(vb, "KEEP WATCHING", func() -> void:
		end_panel.visible = false
		dim.visible = false)
	_btn(vb, "QUIT TO DESKTOP", func() -> void: get_tree().quit())
	end_panel.visible = true
	Audio.play_ui("complete" if win else "collapse", 0.8)

## Fills `vb` with the settings controls. Shared with the main menu.
static func build_settings(vb: VBoxContainer, on_back: Callable) -> void:
	vb.add_child(_stencil("SETTINGS", 30))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)
	grid.add_child(UiTheme.label("Graphics quality", 18))
	var ob: OptionButton = OptionButton.new()
	for s: String in ["Low", "Medium", "High", "Ultra"]:
		ob.add_item(s)
	ob.selected = Settings.graphics
	ob.focus_mode = Control.FOCUS_NONE
	ob.custom_minimum_size = Vector2(220, 0)
	ob.item_selected.connect(func(i: int) -> void:
		Settings.graphics = i
		Settings.save()
		if GameState.world != null:
			GameState.world.call("apply_graphics"))
	grid.add_child(ob)
	for row: Array in [["Master volume", "master_volume"], ["Effects volume", "sfx_volume"], ["Ambience volume", "ambient_volume"], ["Music volume", "music_volume"]]:
		grid.add_child(UiTheme.label(str(row[0]), 18))
		var sl: HSlider = HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = float(Settings.get(str(row[1])))
		sl.custom_minimum_size = Vector2(220, 24)
		sl.focus_mode = Control.FOCUS_NONE
		var key: String = str(row[1])
		sl.value_changed.connect(func(v: float) -> void:
			Settings.set(key, v)
			Settings.apply())
		sl.drag_ended.connect(func(_c: bool) -> void: Settings.save())
		grid.add_child(sl)
	grid.add_child(UiTheme.label("UI scale", 18))
	var us: HSlider = HSlider.new()
	us.min_value = 0.8
	us.max_value = 1.4
	us.step = 0.1
	us.value = Settings.ui_scale
	us.custom_minimum_size = Vector2(220, 24)
	us.focus_mode = Control.FOCUS_NONE
	us.drag_ended.connect(func(_c: bool) -> void:
		Settings.ui_scale = us.value
		Settings.save())
	grid.add_child(us)
	for row: Array in [["Edge-of-screen panning", "edge_pan"], ["Gate cinematic on first dial", "cinematic"], ["Engineers flee when attacked", "worker_flee"]]:
		grid.add_child(UiTheme.label(str(row[0]), 18))
		var cb: CheckButton = CheckButton.new()
		cb.button_pressed = bool(Settings.get(str(row[1])))
		cb.focus_mode = Control.FOCUS_NONE
		var key2: String = str(row[1])
		cb.toggled.connect(func(on: bool) -> void:
			Settings.set(key2, on)
			Settings.save())
		grid.add_child(cb)
	_btn(vb, "BACK", on_back)
