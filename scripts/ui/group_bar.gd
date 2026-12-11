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
	add_theme_constant_override("separation", 6)
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.selection_changed.connect(_rebuild)
	_rebuild()

func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		_rebuild()

func _btn(text: String, tip: String, col: Color) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 30)
	b.add_theme_font_override("font", UiTheme.font_bold())
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", col)
	b.add_theme_stylebox_override("normal", UiTheme.box(UiTheme.NAVY, UiTheme.LINE, 1, 3, 6))
	b.add_theme_stylebox_override("hover", UiTheme.box(UiTheme.NAVY.lightened(0.12), UiTheme.YELLOW, 1, 3, 6))
	b.add_theme_stylebox_override("pressed", UiTheme.box(UiTheme.NAVY.lightened(0.2), UiTheme.YELLOW, 1, 3, 6))
	add_child(b)
	return b

func _rebuild() -> void:
	if ctl == null:
		return
	# rebuild only when something shown changed
	var sig: String = str(ctl.selection.size())
	for n: int in [1, 2, 3, 4, 5, 6, 7, 8, 9, 0]:
		var c: int = ctl.group_alive(n).size()
		if c > 0:
			sig += "|%d:%d" % [n, c]
	if sig == _sig:
		return
	_sig = sig
	for ch: Node in get_children():
		ch.queue_free()
	var army: Button = _btn("ARMY", "Select every combat unit on this planet (Ctrl+A). Shift+click adds to the selection.", UiTheme.TEXT)
	army.pressed.connect(func() -> void: ctl.select_army(Input.is_key_pressed(KEY_SHIFT)))
	for n: int in [1, 2, 3, 4, 5, 6, 7, 8, 9, 0]:
		var c: int = ctl.group_alive(n).size()
		if c == 0:
			continue
		var gb: Button = _btn("%d  (%d)" % [n, c], "Group %d: click to select, double-click to look at it, Shift+click to add.\nRight-click: replace with the current selection. Keyboard: %d, Ctrl+%d to set." % [n, n, n], UiTheme.YELLOW)
		gb.gui_input.connect(_group_input.bind(n))
	if not ctl.selection.is_empty() and ctl.selection[0] is Unit and ctl.free_group() >= 0:
		var add: Button = _btn("+ GROUP", "Save the selected units as group %d (Ctrl+%d)." % [ctl.free_group(), ctl.free_group()], UiTheme.BLUE)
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
