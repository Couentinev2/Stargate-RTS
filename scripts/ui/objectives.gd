class_name Objectives
extends PanelContainer
## Objectives / hints box at the top right: the next few things worth doing, worked out from the game state.
## Click the header to fold it.

var hud: Hud
var list: Label
var head: Button
var folded: bool = false
var _t: float = 0.0

## Up to `n` current objectives, most important first.
static func current(w: World, n: int = 4) -> Array:
	var out: Array = []
	if w == null:
		return out
	if w.tutorial != null:
		return w.tutorial.lines()
	var ab: String = "abydos"
	var age: int = GameState.age("tauri")
	# defence first
	for s: Dictionary in w.orbital.ships:
		if str(s["faction"]) == "goauld" and str(s["state"]) == "orbit" and str(s["loc"]) == "earth":
			out.append("A Ha'tak is over Earth: build Orbital Defense Batteries at Area 51 or bring the Prometheus home.")
			break
	if GameState.stage(ab) < GameState.STAGE_SCOUTED:
		out.append("Dial Abydos: select troops and press G at the Stargate (send a MALP first with V).")
	elif not GameState.flags.has("abydos_allied"):
		if not w.zones[ab].has_command("tauri"):
			out.append("Build a Forward Operating Base on Abydos near the gate.")
		else:
			out.append("Win over the Abydonians (they trade naquadah): drive Goa'uld raiders off Abydos, or Send Aid once you can speak with them.")
	# naquadah: Earth has none
	if GameState.stage(ab) >= GameState.STAGE_SCOUTED and w.count_buildings("tauri", "naq_mine") == 0:
		out.append("Earth has no naquadah: build a Naquadah Mine (Engineers, K) next to the crystals on another world, and guard it.")
	# Jaffa: take a Goa'uld world, then recruit
	if age >= 2 and not GameState.flags.has("jaffa_freed") and GameState.stage("tollan") >= GameState.STAGE_KNOWN and GameState.owner_of("tollan") == "goauld":
		out.append("Free the Jaffa: take %s from Apophis (destroy his garrison, then build a FOB there)." % str(DataDB.planets["tollan"]["name"]))
	elif GameState.flags.has("jaffa_freed") and w.count_buildings("tauri", "jaffa_camp") == 0:
		out.append("Jaffa will join you: build a Rebel Jaffa Camp on a liberated Jaffa world, and use Free Jaffa to talk wounded Jaffa into defecting.")
	# next age
	if age < GameState.MAX_AGE:
		var todo: Array = []
		for r: Dictionary in GameState.next_age_reqs("tauri"):
			if not bool(r["done"]):
				todo.append(str(r["text"]) + (" (%s)" % str(r["progress"]) if str(r["progress"]) != "" else ""))
		if todo.is_empty():
			out.append("Advance to Age %s: open the age panel (Age button, top left)." % GameState.AGE_ROMAN[age + 1])
		else:
			out.append("To reach Age %s: %s." % [GameState.AGE_ROMAN[age + 1], "; ".join(PackedStringArray(todo))])
	# artifacts
	for a: Artifact in w.artifacts:
		if is_instance_valid(a) and a.alive and a.carrier != null and is_instance_valid(a.carrier) and a.carrier.faction == "tauri":
			out.append("Carry the %s home through the Stargate to the Research Lab." % a.display_name())
			break
	# Area 51
	if age >= 3 and w.area51_open() and w.count_buildings("tauri", "research_complex") == 0:
		out.append("Area 51 is open: press F1 twice to visit and build the Research Complex.")
	# win condition
	if GameState.stage("chulak") < GameState.STAGE_KNOWN:
		out.append("Find Chulak: research the Goa'uld dialing logs at the Research Lab.")
	else:
		out.append("Destroy the Palace of Apophis on Chulak.")
	# economy nudges
	var idle: int = 0
	for z: PlanetZone in w.zone_list:
		for u: Unit in z.units:
			if u.alive and u.faction == "tauri" and u.worker and u.state == Unit.S.IDLE and u.gather_node == null and u.build_target == null and u.staff_at == null:
				idle += 1
	if idle >= 2:
		out.insert(mini(1, out.size()), "%d Engineers are idle: press Period to cycle through them." % idle)
	return out.slice(0, n)

func setup(h: Hud) -> void:
	hud = h
	add_theme_stylebox_override("panel", UiTheme.box(UiTheme.NAVY, UiTheme.LINE, 1, 3, 8))
	custom_minimum_size = Vector2(400, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	add_child(vb)
	head = Button.new()
	head.flat = true
	head.focus_mode = Control.FOCUS_NONE
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_theme_font_override("font", UiTheme.font_bold())
	head.add_theme_font_size_override("font_size", 17)
	head.add_theme_color_override("font_color", UiTheme.YELLOW)
	head.pressed.connect(func() -> void:
		folded = not folded
		_refresh())
	vb.add_child(head)
	list = UiTheme.label("", 15)
	list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.custom_minimum_size = Vector2(384, 0)
	vb.add_child(list)
	_refresh()

func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 1.0
		_refresh()

func _refresh() -> void:
	head.text = ("OBJECTIVES  [+]" if folded else "OBJECTIVES  [-]")
	list.visible = not folded
	if folded:
		size = Vector2.ZERO
		reset_size()
		return
	var lines: PackedStringArray = []
	for o: String in current(hud.world):
		lines.append("-  " + o)
	list.text = "\n".join(lines)
	reset_size()
