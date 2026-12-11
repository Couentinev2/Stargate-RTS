class_name AgePanel
extends PanelContainer
## Drop-down under the top bar's age button: current age, next age requirements with progress, cost and time.

var body: VBoxContainer
var _t: float = 0.0

func setup() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiTheme.panel_box())
	custom_minimum_size = Vector2(470, 0)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 5)
	add_child(body)

func toggle() -> void:
	visible = not visible
	if visible:
		_sync()
		Audio.play_ui("click", 0.5)

func _process(delta: float) -> void:
	if not visible:
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		_sync()

func _line(text: String, size: int, color: Color, f: Font = null) -> Label:
	var l: Label = UiTheme.label(text, size, color, f)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(440, 0)
	body.add_child(l)
	return l

func _sync() -> void:
	for c: Node in body.get_children():
		body.remove_child(c)
		c.queue_free()
	var f: String = "tauri"
	var a: int = GameState.age(f)
	var head: Label = _line("AGE %s  -  %s" % [GameState.AGE_ROMAN[a], GameState.age_name(f).to_upper()], 24, UiTheme.YELLOW, UiTheme.font_stencil())
	head.add_theme_font_override("font", UiTheme.font_stencil())
	if a >= GameState.MAX_AGE:
		_line("The final age. Earth meets the Goa'uld in orbit.", 16, UiTheme.DIM)
		return
	var nd: Dictionary = GameState.age_def(f, a + 1)
	_line("Next: Age %s  %s" % [GameState.AGE_ROMAN[a + 1], str(nd["name"])], 19, UiTheme.TEXT, UiTheme.font_bold())
	_line("Unlocks: " + str(nd.get("unlocks", "")), 15, UiTheme.DIM)
	for r: Dictionary in GameState.next_age_reqs(f):
		var txt: String = ("  [ok]  " if r["done"] else "  [  ]  ") + str(r["text"])
		if str(r["progress"]) != "":
			txt += "  (%s)" % r["progress"]
		_line(txt, 17, UiTheme.GREEN if r["done"] else UiTheme.TEXT)
	var cost: Dictionary = GameState.research_cost(f, nd.get("cost", {}))
	var parts: Array = []
	for k: String in ["supplies", "materials", "naquadah"]:
		if int(cost.get(k, 0)) > 0:
			parts.append("%d %s" % [int(cost[k]), k.capitalize()])
	var afford: bool = GameState.can_afford(f, cost)
	_line(("  [ok]  " if afford else "  [  ]  ") + "Cost: " + ", ".join(parts) + "   Time: %d s" % int(nd.get("time", 60)), 17, UiTheme.GREEN if afford else UiTheme.TEXT)
	if GameState.flags.has("aging_" + f):
		_line("Advancing at SGC Command...", 17, UiTheme.BLUE, UiTheme.font_bold())
	elif GameState.age_locked(f) == "":
		_line("Ready! Select SGC Command and press Advance (Y).", 17, UiTheme.YELLOW, UiTheme.font_bold())
	else:
		_line("Advance at SGC Command once everything is ticked.", 15, UiTheme.DIM)
