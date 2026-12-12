class_name ScreenPanel
extends Control
## Base for the full-screen info screens (Tech Tree, Economy): dimmed backdrop, framed panel,
## title bar with a close button and a scrolling body that _sync() refills each time it opens.

var hud: Hud
var body: VBoxContainer
var top_extra: HBoxContainer

func build(h: Hud, title: String, sz: Vector2 = Vector2(1360, 780)) -> void:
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
	panel.custom_minimum_size = sz
	panel.position = -sz * 0.5
	add_child(panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	vb.add_child(top)
	var head: Label = UiTheme.heading(title, 30)
	head.add_theme_font_override("font", UiTheme.font_stencil())
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	top_extra = HBoxContainer.new()
	top_extra.add_theme_constant_override("separation", 8)
	top.add_child(top_extra)
	var close_b: Button = Button.new()
	close_b.text = "FERMER [Échap]"
	close_b.focus_mode = Control.FOCUS_NONE
	close_b.pressed.connect(close)
	top.add_child(close_b)
	var sc: ScrollContainer = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(sz.x - 30, sz.y - 90)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(body)

func open() -> void:
	refresh()
	visible = true
	Audio.play_ui("click", 0.5)

func close() -> void:
	visible = false

func toggle() -> void:
	if visible:
		close()
	else:
		open()

func refresh() -> void:
	for c: Node in body.get_children():
		body.remove_child(c)
		c.queue_free()
	_sync()

func _sync() -> void:
	pass

func add_label(parent: Node, text: String, sz: int = 16, col: Color = UiTheme.TEXT, f: Font = null) -> Label:
	var l: Label = UiTheme.label(text, sz, col, f)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l
