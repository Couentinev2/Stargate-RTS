class_name EconomyPanel
extends ScreenPanel
## Economy overview (F8): income per minute by source, Earth production buildings with staffing,
## planet bonuses, and where the Engineers are.

const RES_NAMES: Dictionary = {"supplies": "Supplies", "materials": "Materials", "naquadah": "Naquadah"}

func setup(h: Hud) -> void:
	build(h, "ECONOMY OVERVIEW", Vector2(1180, 760))

func _process(_d: float) -> void:
	# keep the numbers live while open (about twice a second)
	if visible and Engine.get_process_frames() % 30 == 0:
		refresh()

static func _fmt(d: Dictionary) -> Array:
	var out: Array = []
	for k: String in ["supplies", "materials", "naquadah"]:
		out.append("%d" % roundi(float(d.get(k, 0.0))) if float(d.get(k, 0.0)) >= 0.5 else "-")
	return out

func _row(grid: GridContainer, cells: Array, col: Color = UiTheme.TEXT, bold: bool = false) -> void:
	for i: int in cells.size():
		var l: Label = UiTheme.label(str(cells[i]), 16, col, UiTheme.font_bold() if bold else null)
		if i > 0:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l.custom_minimum_size = Vector2(130, 0)
		else:
			l.custom_minimum_size = Vector2(560, 0)
		grid.add_child(l)

func _grid(cols: int) -> GridContainer:
	var g: GridContainer = GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 3)
	body.add_child(g)
	return g

func _sync() -> void:
	var w: World = hud.world
	if w == null:
		return
	# income
	add_label(body, "INCOME PER MINUTE (last 60 s)", 20, UiTheme.YELLOW, UiTheme.font_bold())
	var g: GridContainer = _grid(4)
	_row(g, ["Source", "Supplies", "Materials", "Naquadah"], UiTheme.DIM, true)
	var inc: Dictionary = GameState.income_per_min("tauri")
	var srcs: Array = inc.keys()
	srcs.sort()
	var total: Dictionary = {}
	for s: String in srcs:
		_row(g, [s] + _fmt(inc[s]))
		for k: String in inc[s]:
			total[k] = float(total.get(k, 0.0)) + float(inc[s][k])
	if srcs.is_empty():
		_row(g, ["(no income yet)", "-", "-", "-"], UiTheme.DIM)
	_row(g, ["TOTAL"] + _fmt(total), UiTheme.GREEN, true)
	# production buildings
	add_label(body, "")
	add_label(body, "PRODUCTION BUILDINGS", 20, UiTheme.YELLOW, UiTheme.font_bold())
	var g2: GridContainer = _grid(4)
	_row(g2, ["Building", "Output / min", "Staff", "Level"], UiTheme.DIM, true)
	var any_prod: bool = false
	for z: PlanetZone in w.zone_list:
		for b: Building in z.buildings:
			if b.alive and b.faction == "tauri" and b.def.has("production"):
				any_prod = true
				var res_name: String = str(RES_NAMES.get(str(b.def["production"]["res"]), ""))
				_row(g2, ["%s (%s)%s" % [str(b.def["name"]), str(z.def["name"]), "" if b.built else "  - under construction"],
					"%.0f %s" % [b.production_rate(), res_name], "%d / %d" % [b.staff_working(), b.staff_slots()], b.level_name()])
	if not any_prod:
		_row(g2, ["None yet. Production rooms at the SGC make resources on their own; Engineers assigned as staff raise their output.", "", "", ""], UiTheme.DIM)
	var boost: float = w.earth_boost("tauri")
	if boost > 0.0:
		add_label(body, "Earth production boost from support buildings: +%d%%" % roundi(boost * 100.0), 15, UiTheme.GREEN)
	# planet bonuses
	add_label(body, "")
	add_label(body, "PLANET BONUSES", 20, UiTheme.YELLOW, UiTheme.font_bold())
	var bl: PackedStringArray = GameState.bonus_lines("tauri")
	add_label(body, "\n".join(bl) if not bl.is_empty() else "None. Hold a planet (a command post and no enemy buildings) to gain its bonus.", 16, UiTheme.TEXT if not bl.is_empty() else UiTheme.DIM)
	var gb: PackedStringArray = GameState.bonus_lines("goauld")
	if not gb.is_empty():
		add_label(body, "Held by the Goa'uld: " + "; ".join(gb), 15, UiTheme.RED)
	# engineers
	add_label(body, "")
	add_label(body, "ENGINEERS", 20, UiTheme.YELLOW, UiTheme.font_bold())
	var g3: GridContainer = _grid(4)
	_row(g3, ["Planet", "Gathering", "Building / staff", "Idle"], UiTheme.DIM, true)
	for z2: PlanetZone in w.zone_list:
		var ga: int = 0
		var bu: int = 0
		var idle: int = 0
		for u: Unit in z2.units:
			if u.alive and u.faction == "tauri" and u.worker:
				if u.gather_node != null or u.carry_amt > 0.0:
					ga += 1
				elif u.build_target != null or u.staff_at != null:
					bu += 1
				elif u.state == Unit.S.IDLE:
					idle += 1
		if ga + bu + idle > 0:
			_row(g3, [str(z2.def["name"]), str(ga), str(bu), str(idle)], UiTheme.TEXT)
