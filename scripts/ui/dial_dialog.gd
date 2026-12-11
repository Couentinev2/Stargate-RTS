class_name DialDialog
extends Control
## Modal destination picker: known addresses as glyph rows, plus a manual glyph pad.

var hud: Hud
var panel: PanelContainer
var title: Label
var list: VBoxContainer
var entry_row: GlyphRow
var pad: GridContainer
var cb: Callable
var entered: Array = []

func setup(h: Hud) -> void:
	hud = h
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0.01, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(980, 0)
	center.add_child(panel)
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	panel.add_child(hb)
	var left: VBoxContainer = VBoxContainer.new()
	left.custom_minimum_size = Vector2(560, 0)
	left.add_theme_constant_override("separation", 8)
	hb.add_child(left)
	title = UiTheme.heading("DIAL", 26)
	left.add_child(title)
	left.add_child(UiTheme.label("Known gate addresses - click one to dial.", 16, UiTheme.DIM))
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	left.add_child(list)
	var cancel: Button = Button.new()
	cancel.text = "CANCEL  [Esc]"
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(close)
	left.add_child(cancel)
	var right: VBoxContainer = VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	hb.add_child(right)
	right.add_child(UiTheme.heading("MANUAL DIAL", 20))
	right.add_child(UiTheme.label("Enter six symbols. The point of origin is added for you.", 15, UiTheme.DIM))
	entry_row = GlyphRow.new()
	entry_row.custom_minimum_size = Vector2(7 * 46, 44)
	right.add_child(entry_row)
	pad = GridContainer.new()
	pad.columns = 8
	pad.add_theme_constant_override("h_separation", 3)
	pad.add_theme_constant_override("v_separation", 3)
	right.add_child(pad)
	for n: int in range(2, 40):
		var b: GlyphButton = GlyphButton.new()
		b.glyph = n
		b.custom_minimum_size = Vector2(42, 42)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "%d - %s" % [n, DataDB.glyph_name(n)]
		b.pressed.connect(func() -> void: _press(n))
		pad.add_child(b)
	var row: HBoxContainer = HBoxContainer.new()
	right.add_child(row)
	var clr: Button = Button.new()
	clr.text = "CLEAR"
	clr.focus_mode = Control.FOCUS_NONE
	clr.pressed.connect(func() -> void:
		entered.clear()
		_sync_entry())
	row.add_child(clr)
	var go: Button = Button.new()
	go.text = "ENGAGE"
	go.focus_mode = Control.FOCUS_NONE
	go.pressed.connect(_engage)
	row.add_child(go)

func open(title_text: String, callback: Callable) -> void:
	cb = callback
	title.text = title_text.to_upper()
	entered.clear()
	_sync_entry()
	for c: Node in list.get_children():
		list.remove_child(c)
		c.queue_free()
	var here: String = hud.world.active_zone.id
	for id: String in DataDB.planet_order:
		if id == here:
			continue
		var pd: Dictionary = DataDB.planets[id]
		var known: bool = GameState.stage(id) >= GameState.STAGE_KNOWN
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(560, 62)
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = not known
		var hb: HBoxContainer = HBoxContainer.new()
		hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 12; hb.offset_right = -10
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 10)
		b.add_child(hb)
		var vb: VBoxContainer = VBoxContainer.new()
		vb.custom_minimum_size = Vector2(200, 0)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", -2)
		hb.add_child(vb)
		if known:
			vb.add_child(UiTheme.label(str(pd["name"]).to_upper(), 22, UiTheme.TEXT, UiTheme.font_bold()))
			var o: String = GameState.owner_of(id)
			vb.add_child(UiTheme.label("%s  -  %s" % [UiTheme.owner_text(o), UiTheme.stage_text(GameState.stage(id))], 14, UiTheme.owner_color(o)))
			var gr: GlyphRow = GlyphRow.new()
			gr.glyphs = (pd["address"] as Array).duplicate()
			gr.glyphs.append(1)
			gr.custom_minimum_size = Vector2(7 * 46, 44)
			gr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			gr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(gr)
			var dest: String = id
			b.pressed.connect(func() -> void: _choose(dest))
		else:
			vb.add_child(UiTheme.label("UNKNOWN WORLD", 22, UiTheme.DIM, UiTheme.font_bold()))
			vb.add_child(UiTheme.label("Address not yet discovered", 14, UiTheme.DIM))
		list.add_child(b)
	visible = true
	Audio.play_ui("click", 0.5)

func close() -> void:
	visible = false

func _choose(dest: String) -> void:
	visible = false
	if cb.is_valid():
		cb.call(dest)

func _press(n: int) -> void:
	if entered.size() < 6 and not entered.has(n):
		entered.append(n)
		Audio.play_ui("chevron", 0.4)
		_sync_entry()

func _sync_entry() -> void:
	entry_row.glyphs = entered.duplicate()
	if entered.size() == 6:
		entry_row.glyphs.append(1)
	entry_row.queue_redraw()

func _engage() -> void:
	if entered.size() < 6:
		EventBus.alert.emit("A gate address needs six symbols plus the point of origin.", "error", "", Vector3.ZERO)
		Audio.play_ui("error")
		return
	for id: String in DataDB.planet_order:
		var addr: Array = DataDB.planets[id]["address"]
		var same: bool = true
		for i: int in 6:
			if int(addr[i]) != int(entered[i]):
				same = false
				break
		if same and id != hud.world.active_zone.id:
			if GameState.stage(id) < GameState.STAGE_KNOWN:
				GameState.discover(id, GameState.STAGE_KNOWN, "A manual dial found a valid address!")
			_choose(id)
			return
	visible = false
	EventBus.alert.emit("Chevron seven will not lock. No gate answers that address.", "error", "", Vector3.ZERO)
	Audio.play_ui("error")


class GlyphRow extends Control:
	var glyphs: Array = []
	func _draw() -> void:
		for i: int in 7:
			var r: Rect2 = Rect2(i * 46, 2, 40, 40)
			draw_rect(r, Color(0.02, 0.03, 0.05, 0.85))
			draw_rect(r, UiTheme.LINE, false, 1.0)
			if i < glyphs.size():
				UiTheme.draw_glyph(self, r, int(glyphs[i]), UiTheme.GOLD if i == 6 else Color(0.55, 0.8, 1.0))


class GlyphButton extends Button:
	var glyph: int = 1
	func _draw() -> void:
		UiTheme.draw_glyph(self, Rect2(Vector2.ZERO, size).grow(-3), glyph, Color(0.75, 0.86, 0.95) if not is_hovered() else UiTheme.YELLOW, 1.4)
