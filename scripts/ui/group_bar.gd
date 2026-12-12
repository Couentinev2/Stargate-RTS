class_name GroupBar
extends HBoxContainer
## Mouse control for groups, above the selection panel.
## ARMY selects every combat unit on this planet (Ctrl+A). + GROUP saves the selection as the next free group.
## Group buttons: left-click selects (double-click jumps the camera), Shift+click adds to the selection,
## right-click replaces the group with the current selection.

var ctl: PlayerController
var _sig: String = ""
var _t: float = 0.0

func setup(c: PlayerController) -> void:
	ctl = c
	add_theme_constant_override("separation", 4)
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.selection_changed.connect(_rebuild)
	_rebuild()

func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		_rebuild()

func _btn(text: String, tip: String, col: Color, active: bool = false) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(48, 34)
	b.add_theme_font_override("font", UiTheme.font_bold())
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", col)
	var fill: Color = Color("234458") if active else UiTheme.NAVY
	var edge: Color = UiTheme.BLUE if active else UiTheme.LINE
	b.add_theme_stylebox_override("normal", UiTheme.box(fill, edge, 1, 4, 6))
	b.add_theme_stylebox_override("hover", UiTheme.box(Color("20394b"), UiTheme.BLUE, 1, 4, 6))
	b.add_theme_stylebox_override("pressed", UiTheme.box(Color("2b4757"), UiTheme.GOLD, 1, 4, 6))
	add_child(b)
	return b

func _rebuild() -> void:
	if ctl == null:
		return
	# rebuild only when something shown changed
	var selected: Array = ctl.selection
	var groups: Dictionary = {}
	var sig: String = "%d:%s" % [selected.size(), not selected.is_empty() and selected[0] is Unit]
	for n: int in [1, 2, 3, 4, 5, 6, 7, 8, 9, 0]:
		var group: Array = ctl.group_alive(n)
		if group.is_empty():
			continue
		var active: bool = group.size() == selected.size() and selected.all(func(u: Entity) -> bool: return group.has(u))
		groups[n] = [group.size(), active]
		sig += "|%d:%d:%s" % [n, group.size(), active]
	if sig == _sig:
		return
	_sig = sig
	for ch: Node in get_children():
		remove_child(ch)
		ch.queue_free()
	var army: Button = _btn("ARMÉE", "Sélectionner les unités de combat de cette planète (Ctrl+A). Maj+clic les ajoute à la sélection.", UiTheme.TEXT)
	army.pressed.connect(func() -> void: ctl.select_army(Input.is_key_pressed(KEY_SHIFT)))
	for n: int in groups:
		var group: Array = groups[n]
		var tip: String = "Groupe %d. Maj+clic pour ajouter, double-clic pour centrer, clic droit pour remplacer. Raccourcis %d et Ctrl+%d." % [n, n, n]
		var gb: Button = _btn("%d · %d" % [n, group[0]], tip, UiTheme.BLUE if group[1] else UiTheme.TEXT, group[1])
		gb.gui_input.connect(_group_input.bind(n))
	if not ctl.selection.is_empty() and ctl.selection[0] is Unit and ctl.free_group() >= 0:
		var add: Button = _btn("+ GROUPE", "Former le groupe %d avec les unités sélectionnées (Ctrl+%d)." % [ctl.free_group(), ctl.free_group()], UiTheme.BLUE)
		add.pressed.connect(func() -> void: ctl.set_group(ctl.free_group()))

func _group_input(ev: InputEvent, n: int) -> void:
	# act on release, after the button has taken the whole click (the bar may rebuild right after)
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev
		if mb.pressed:
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			ctl.select_group(n, mb.shift_pressed)
			Audio.play_ui("click", 0.5)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and not ctl.selection.is_empty():
			ctl.set_group(n)
		accept_event()
