class_name ArchivePanel
extends Control
## The SGC Archive: every artifact type. Delivered ones show what they unlocked; unknown ones a silhouette and a hint.

var hud: Hud
var grid: GridContainer
var summary: Label

func setup(h: Hud) -> void:
	hud = h
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.panel_box())
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(1240, 720)
	panel.position = Vector2(-620, -360)
	add_child(panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	var top: HBoxContainer = HBoxContainer.new()
	vb.add_child(top)
	var head: Label = UiTheme.heading("SGC ARCHIVE  -  ALIEN ARTIFACTS", 32)
	head.add_theme_font_override("font", UiTheme.font_stencil())
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	var close_b: Button = Button.new()
	close_b.text = "CLOSE [Esc]"
	close_b.focus_mode = Control.FOCUS_NONE
	close_b.pressed.connect(close)
	top.add_child(close_b)
	summary = UiTheme.label("", 17, UiTheme.DIM)
	vb.add_child(summary)
	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	vb.add_child(grid)

func open() -> void:
	_sync()
	visible = true
	Audio.play_ui("click", 0.5)

func close() -> void:
	visible = false

func toggle() -> void:
	if visible:
		close()
	else:
		open()

## Where an undelivered artifact of this type is known to be (seen by us), or "".
func _known_location(t: String) -> String:
	if hud.world == null:
		return ""
	for a: Artifact in hud.world.artifacts:
		if a.alive and a.type == t:
			if a.carrier != null and is_instance_valid(a.carrier) and a.carrier.faction == "tauri":
				return "One is being carried by your team on %s." % str(a.zone.def["name"])
			if a.zone.is_explored_at(a.position) and GameState.stage(a.zone.id) >= GameState.STAGE_SCOUTED:
				return "One has been sighted on %s." % str(a.zone.def["name"])
	return ""

func _sync() -> void:
	for c: Node in grid.get_children():
		c.queue_free()
	var types: Dictionary = DataDB.artifacts["types"]
	summary.text = "%d of %d artifact types secured. Carry artifacts through the Stargate to the Research Lab on Earth. Carriers move 30%% slower and cannot fight." % [GameState.artifact_types_delivered(), types.size()]
	for t: String in types:
		grid.add_child(_card(t, types[t]))

func _card(t: String, d: Dictionary) -> Control:
	var known: bool = GameState.artifact_known(t)
	var c: Array = d["color"]
	var col: Color = Color(float(c[0]), float(c[1]), float(c[2]))
	var pc: PanelContainer = PanelContainer.new()
	pc.custom_minimum_size = Vector2(296, 300)
	pc.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.NAVY_LIGHT, col if known else UiTheme.LINE, 2 if known else 1, 4, 10))
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	pc.add_child(vb)
	var ic: TextureRect = TextureRect.new()
	ic.texture = Kit.icon("artifact")
	ic.custom_minimum_size = Vector2(64, 64)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.modulate = col if known else Color(0.12, 0.14, 0.17)
	vb.add_child(ic)
	var nm: Label = UiTheme.label(str(d["name"]).to_upper() if known else "UNKNOWN ARTIFACT", 20, UiTheme.YELLOW if known else UiTheme.DIM, UiTheme.font_bold())
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(nm)
	var body: String
	if known:
		body = str(d["desc"]) + "\n\n" + str(d["effect"])
		var r: String = str(d.get("research", ""))
		if r != "":
			var rn: String = str(DataDB.research[r]["name"])
			if GameState.flags.has("research_" + r):
				body += "\n%s: complete." % rn
			elif GameState.flags.has("researching_" + r):
				body += "\n%s: in progress." % rn
			else:
				body += "\n%s: available at the Research Lab." % rn
		var n: int = int(GameState.artifacts.get(t, 0))
		if n > 1:
			body += "\nDelivered %d times (extras broken down for resources)." % n
	else:
		body = "Hint: " + str(d["hint"])
	var loc: String = _known_location(t)
	if loc != "":
		body += "\n" + loc
	var bl: Label = UiTheme.label(body, 15, UiTheme.TEXT if known else UiTheme.DIM)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.custom_minimum_size = Vector2(270, 0)
	vb.add_child(bl)
	return pc
