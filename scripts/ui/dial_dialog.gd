class_name DialDialog
extends Control
## Modal destination picker: known addresses as glyph rows, plus a manual glyph pad.

var hud: Hud
var panel: PanelContainer
var title: Label
var list: VBoxContainer
var destinations: ScrollContainer
var entry_row: GlyphRow
var pad: GridContainer
var cb: Callable
var entered: Array = []
var phase_button: Button
var phase_info: Label
var troops: Array = []
var _phase_timer:=0.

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
	title = UiTheme.heading("COMPOSER", 26)
	left.add_child(title)
	left.add_child(UiTheme.label("Cliquez sur une adresse connue pour la composer.", 16, UiTheme.DIM))
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	destinations=ScrollContainer.new()
	destinations.custom_minimum_size=Vector2(586,558)
	destinations.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(destinations)
	destinations.add_child(list)
	var cancel: Button = Button.new()
	cancel.text = "ANNULER [Échap]"
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(close)
	left.add_child(cancel)
	var right: VBoxContainer = VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	hb.add_child(right)
	right.add_child(UiTheme.heading("COMPOSITION MANUELLE", 20))
	right.add_child(UiTheme.label("Six symboles. Point d’origine automatique.", 15, UiTheme.DIM))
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
	clr.text = "EFFACER"
	clr.focus_mode = Control.FOCUS_NONE
	clr.pressed.connect(func() -> void:
		entered.clear()
		_sync_entry())
	row.add_child(clr)
	var go: Button = Button.new()
	go.text = "ACTIVER"
	go.focus_mode = Control.FOCUS_NONE
	go.pressed.connect(_engage)
	row.add_child(go)

	phase_button=Button.new()
	phase_button.focus_mode=FOCUS_NONE
	phase_button.toggle_mode=true
	phase_button.custom_minimum_size.y=45
	phase_button.toggled.connect(func(_on: bool) -> void: _phase_refresh())
	right.add_child(HSeparator.new())
	right.add_child(phase_button)
	phase_info=UiTheme.label("",17,UiTheme.DIM)
	phase_info.custom_minimum_size.x=340
	phase_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	right.add_child(phase_info)

func open(title_text: String, callback: Callable, crew: Array=[]) -> void:
	troops=crew.duplicate()
	phase_button.set_pressed_no_signal(false)
	phase_button.visible=hud.world.living() and not troops.is_empty() and hud.world.active_zone.id=="earth"
	phase_info.visible=phase_button.visible
	cb = callback
	title.text = title_text.to_upper()
	entered.clear()
	_sync_entry()
	for c: Node in list.get_children():
		list.remove_child(c)
		c.queue_free()
	var here: String = hud.world.active_zone.id
	var order:=DataDB.planet_order.duplicate()
	order.sort_custom(func(a:String,b:String)->bool: return GameState.stage(a)>0 and GameState.stage(b)==0)
	destinations.scroll_vertical=0
	for id: String in order:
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
			vb.add_child(UiTheme.label(UiTheme.world_name(id).to_upper(), 22, UiTheme.TEXT, UiTheme.font_bold()))
			var o: String = GameState.owner_of(id)
			vb.add_child(UiTheme.label("%s  -  %s" % [UiTheme.owner_text(o), UiTheme.stage_text(GameState.stage(id))], 14, UiTheme.owner_color(o)))
			var gr: GlyphRow = GlyphRow.new()
			gr.glyphs = (pd["address"] as Array).duplicate()
			gr.glyphs.append(1)
			gr.custom_minimum_size = Vector2(7 * 46, 44)
			gr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			gr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(gr)
			b.set_meta("dest",id)
			var dest: String = id
			b.pressed.connect(func() -> void: _choose(dest))
		else:
			vb.add_child(UiTheme.label("MONDE INCONNU", 22, UiTheme.DIM, UiTheme.font_bold()))
			vb.add_child(UiTheme.label("Adresse à découvrir", 14, UiTheme.DIM))
		list.add_child(b)
	if phase_button.visible: _phase_refresh()
	visible = true
	Audio.play_ui("click", 0.5)

func close() -> void:
	visible = false

func _process(dt: float) -> void:
	if not visible or not phase_button.button_pressed: return
	_phase_timer-=dt
	if _phase_timer<=0.:
		_phase_timer=.4
		_phase_refresh()

func _phase_refresh() -> void:
	var on:=phase_button.button_pressed
	phase_button.text="◆   PASSAGE DISCRET   •   ACTIF" if on else "◇   ACTIVER LE PASSAGE DISCRET"
	phase_button.add_theme_color_override("font_color",UiTheme.GOLD if on else UiTheme.BLUE)
	var choices:=0
	var reason:=""
	for b: Button in list.get_children():
		if not b.has_meta("dest"): continue
		var dest:String=b.get_meta("dest")
		var why:=hud.world.phase.blocked(troops,dest) if on else ""
		b.disabled=why!=""
		b.tooltip_text=why
		if not b.disabled: choices+=1
		elif GameState.owner_of(dest) in ["goauld","contested"]: reason=why
	phase_info.text="1 à 4 personnes à pied. Monde hostile reconnu par un MALP. Après le passage, 22 s de camouflage. Une action autre que marcher ou attendre y met fin. Recharge de 80 s."
	if on and not choices:
		phase_info.text=reason if reason!="" else "Faites reconnaître un monde hostile par un MALP. Désactivez le passage discret pour voyager normalement."

func _choose(dest: String) -> void:
	if phase_button.button_pressed:
		var why:=hud.world.phase.dispatch(troops,dest)
		if why!="":
			phase_info.text=why
			Audio.play_ui("error")
			return
		Audio.play_ui("order",.4)
		close()
		return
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
		EventBus.alert.emit("Une adresse demande six symboles et le point d’origine.", "error", "", Vector3.ZERO)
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
			if not phase_button.button_pressed and GameState.stage(id) < GameState.STAGE_KNOWN:
				GameState.discover(id, GameState.STAGE_KNOWN, "La composition manuelle a révélé une adresse valide !")
			_choose(id)
			return
	visible = false
	EventBus.alert.emit("Le septième chevron ne se verrouille pas. Aucune Porte ne répond.", "error", "", Vector3.ZERO)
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
