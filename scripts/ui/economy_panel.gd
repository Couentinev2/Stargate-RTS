class_name EconomyPanel
extends ScreenPanel
## Economy overview (F8): naquadah income by source, mines and their deposits, Earth logistics,
## planet bonuses, and where the Engineers are.

const RES_NAMES: Dictionary = {"supplies": "Supplies", "materials": "Materials", "naquadah": "Naquadah"}

func setup(h: Hud) -> void:
	build(h, "ECONOMY OVERVIEW", Vector2(1180, 760))

func _process(_d: float) -> void:
	# keep the numbers live while open (about twice a second)
	if visible and Engine.get_process_frames() % 30 == 0:
		refresh()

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
	add_label(body, "Supplies and Materials are unlimited: Earth's industry backs the program. Naquadah is the one thing Earth cannot make.", 15, UiTheme.DIM)
	# naquadah income
	add_label(body, "NAQUADAH PER MINUTE (last 60 s)", 20, UiTheme.YELLOW, UiTheme.font_bold())
	var g: GridContainer = _grid(2)
	_row(g, ["Source", "Naquadah"], UiTheme.DIM, true)
	var inc: Dictionary = GameState.income_per_min("tauri")
	var srcs: Array = inc.keys()
	srcs.sort()
	var total: float = 0.0
	for s2: String in srcs:
		var v: float = float((inc[s2] as Dictionary).get("naquadah", 0.0))
		if v < 0.5:
			continue
		_row(g, [s2, "%d" % roundi(v)])
		total += v
	if total < 0.5:
		_row(g, ["(no naquadah income yet)", "-"], UiTheme.DIM)
	_row(g, ["TOTAL", "%d" % roundi(total)], UiTheme.GREEN, true)
	# mines
	add_label(body, "")
	add_label(body, "NAQUADAH MINES", 20, UiTheme.YELLOW, UiTheme.font_bold())
	var g2: GridContainer = _grid(5)
	_row(g2, ["Mine", "Output / min", "Staff", "Level", "Deposit left"], UiTheme.DIM, true)
	var any_mine: bool = false
	for z: PlanetZone in w.zone_list:
		for b: Building in z.buildings:
			if b.alive and b.faction == "tauri" and b.type_id == "naq_mine":
				any_mine = true
				var left: float = z.res_amount_near(b.position, "naquadah", float(b.def["production"]["drain"]) + b.radius)
				var state: String = "" if b.built else "  - under construction"
				if b.exhausted or (b.built and left <= 0.0):
					state = "  - deposit exhausted"
				_row(g2, ["%s%s" % [str(z.def["name"]), state], "%.0f" % (b.production_rate() if not b.exhausted else 0.0),
					"%d / %d" % [b.staff_working(), b.staff_slots()], b.level_name(), "%d" % roundi(left)], UiTheme.TEXT if not b.exhausted else UiTheme.DIM)
	if not any_mine:
		_row(g2, ["None yet. Build a Naquadah Mine (K) next to naquadah crystals on another world, then guard it.", "", "", "", ""], UiTheme.DIM)
	if not GameState.flags.has("abydos_allied"):
		add_label(body, "Allied Abydonians would trade %d Naquadah a minute: build a FOB on Abydos and Send Aid, or drive the Goa'uld raiders off." % int(World.ABYDOS_TRADE), 15, UiTheme.DIM)
	# logistics
	add_label(body, "")
	add_label(body, "LOGISTICS (EARTH)", 20, UiTheme.YELLOW, UiTheme.font_bold())
	add_label(body, "Training speed +%d%% (Requisitions Office)    Construction speed +%d%% (Fabrication Shop)" % [roundi(w.logistics("tauri", "train") * 100.0), roundi(w.logistics("tauri", "build") * 100.0)], 16, UiTheme.TEXT)
	var boost: float = w.earth_boost("tauri")
	if boost > 0.0:
		add_label(body, "Naquadah Generator Room: logistics bonuses +%d%%" % roundi(boost * 100.0), 15, UiTheme.GREEN)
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
	_row(g3, ["Planet", "Digging / gathering", "Building / staff", "Idle"], UiTheme.DIM, true)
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
