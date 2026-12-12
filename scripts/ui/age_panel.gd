class_name AgePanel
extends PanelContainer
## Drop-down under the top bar's age button: current age, next age requirements with progress, cost and time.

var body: VBoxContainer
var world: World
var advance: Button
var _t: float = 0.0

func setup(w: World) -> void:
	world = w
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiTheme.panel_box())
	custom_minimum_size = Vector2(470, 0)
	var frame: VBoxContainer = VBoxContainer.new()
	add_child(frame)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 5)
	frame.add_child(body)
	advance = Button.new()
	advance.focus_mode = Control.FOCUS_NONE
	advance.custom_minimum_size.y = 38
	advance.pressed.connect(_advance_from_sgc)
	frame.add_child(advance)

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

func _stages(current: int,limit: int) -> void:
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation",4)
	body.add_child(strip)
	for n in range(1,limit+1):
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col := UiTheme.GREEN if n<current else (UiTheme.YELLOW if n==current else UiTheme.DIM)
		box.add_theme_stylebox_override("panel",UiTheme.box(UiTheme.NAVY_LIGHT,col if n<=current else UiTheme.LINE,1,3,3))
		box.tooltip_text = "Âge %s · %s" % [GameState.AGE_ROMAN[n],GameState.age_name("tauri",n)]
		var roman := UiTheme.label(GameState.AGE_ROMAN[n],17,col,UiTheme.font_bold())
		roman.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(roman)
		strip.add_child(box)

func _sync() -> void:
	for c: Node in body.get_children():
		body.remove_child(c)
		c.queue_free()
	var f := "tauri"
	var a := GameState.age(f)
	var limit := GameState.max_age(f)
	_stages(a,limit)
	_line("ÂGE %s  ·  %s" % [GameState.AGE_ROMAN[a],GameState.age_name(f).to_upper()],22,UiTheme.YELLOW,UiTheme.font_stencil())
	advance.visible = a<limit
	if a>=limit:
		_line(str(GameState.age_def(f,a).get("unlocks","")),17,UiTheme.TEXT)
		_line("Dernier âge atteint",16,UiTheme.GREEN)
		reset_size()
		return
	var nd := GameState.age_def(f,a+1)
	_line("Âge %s  ·  %s" % [GameState.AGE_ROMAN[a+1],nd.name],20,UiTheme.BLUE,UiTheme.font_bold())
	_line(nd.unlocks,16,UiTheme.TEXT)
	var command: Building = world.zones.earth.command_building(f)
	var speed := GameState.research_speed(f)
	var advancing := GameState.flags.has("aging_"+f)
	var cost := GameState.research_cost(f,nd.cost)
	if advancing and command!=null:
		for q: Dictionary in command.queue:
			if q.kind!="age":
				continue
			var progress := ProgressBar.new()
			progress.max_value = float(q.time)
			progress.value = float(q.t)
			progress.custom_minimum_size.y = 21
			body.add_child(progress)
			if command.queue[0]==q:
				_line("Progression au SGC  ·  environ %d s restantes" % ceili((q.time-q.t)/speed),17,UiTheme.GREEN)
			else:
				_line("En attente dans la file du SGC",17,UiTheme.BLUE)
	else:
		for r: Dictionary in GameState.next_age_reqs(f):
			var text := ("[OK]  " if r.done else "[  ]  ") + str(r.text)
			if r.progress!="":
				text += "  ·  %s" % r.progress
			_line(text,17,UiTheme.GREEN if r.done else UiTheme.TEXT)
		var enough := GameState.can_afford(f,cost)
		var price := "%s  ·  environ %d s au SGC" % [DataDB.cost_text(cost),ceili(float(nd.time)/speed)]
		if not enough:
			price += "  ·  il manque %d" % ceili(float(cost.naquadah)-GameState.res(f,"naquadah"))
		_line(price,17,UiTheme.GREEN if enough else UiTheme.YELLOW)
	advance.text = "Avancée en cours au SGC" if advancing else "Passer à l’âge %s" % GameState.AGE_ROMAN[a+1]
	advance.disabled = GameState.over or command==null or not command.built or GameState.age_locked(f)!=""
	reset_size()

func _advance_from_sgc() -> void:
	var command: Building = world.zones["earth"].command_building("tauri")
	if command == null or GameState.over:
		return
	var error: String = command.queue_age()
	if not error.is_empty():
		EventBus.alert.emit(preload("res://scripts/ui/french.gd").message(error), "error", "", Vector3.ZERO)
		return
	Audio.play_ui("click", 0.5)
	_sync()
