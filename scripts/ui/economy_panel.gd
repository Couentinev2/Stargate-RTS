class_name EconomyPanel
extends ScreenPanel
const French := preload("res://scripts/ui/french.gd")
## Economy overview (F8): naquadah income by source, mines and their deposits, Earth logistics,
## planet bonuses, and where the Engineers are.

const RES_NAMES: Dictionary = {"supplies": "Vivres", "materials": "Matériaux", "naquadah": "Naquadah"}

func setup(h: Hud) -> void:
	build(h, "ÉCONOMIE", Vector2(1180, 760))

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
			l.custom_minimum_size = Vector2(534, 0)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	add_label(body, "L’industrie terrestre fournit des vivres et des matériaux sans limite. Le naquadah doit venir d’autres planètes.", 15, UiTheme.DIM)
	# naquadah income
	add_label(body, "REVENUS EN NAQUADAH · 60 DERNIÈRES SECONDES", 20, UiTheme.YELLOW, UiTheme.font_bold())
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
		_row(g, [French.term(s2), "%d" % roundi(v)])
		total += v
	if total < 0.5:
		_row(g, ["Aucune livraison pour le moment.", "-"], UiTheme.DIM)
	_row(g, ["TOTAL", "%d" % roundi(total)], UiTheme.GREEN, true)
	# mines
	add_label(body, "")
	add_label(body, "MINES DE NAQUADAH", 20, UiTheme.YELLOW, UiTheme.font_bold())
	var g2: GridContainer = _grid(5)
	_row(g2, ["Mine", "Débit / min", "Effectif", "Niveau", "Réserves"], UiTheme.DIM, true)
	var any_mine: bool = false
	for z: PlanetZone in w.zone_list:
		for b: Building in z.buildings:
			if b.alive and b.faction == "tauri" and b.type_id == "naq_mine":
				any_mine = true
				var left: float = z.res_amount_near(b.position, "naquadah", float(b.def["production"]["drain"]) + b.radius)
				var state: String = "" if b.built else "  · En chantier"
				if b.exhausted or (b.built and left <= 0.0):
					state = "  · Filon épuisé"
				_row(g2, ["%s%s" % [str(z.def["name"]), state], "%.0f" % (b.production_rate() if not b.exhausted else 0.0),
					"%d / %d" % [b.staff_working(), b.staff_slots()], French.message(b.level_name()), "%d" % roundi(left)], UiTheme.TEXT if not b.exhausted else UiTheme.DIM)
	if not any_mine:
		_row(g2, ["Construisez une mine [K] près des cristaux de naquadah.", "", "", "", ""], UiTheme.DIM)
	if not GameState.flags.has("abydos_allied"):
		add_label(body, "Une alliance avec Abydos rapporte jusqu’à %d naquadah/min. Construisez une base avancée et envoyez de l’aide à Nagada ou repoussez le raid des Goa’ulds." % int(World.ABYDOS_TRADE), 15, UiTheme.DIM)
	# logistics
	add_label(body, "")
	add_label(body, "LOGISTIQUE TERRESTRE", 20, UiTheme.YELLOW, UiTheme.font_bold())
	add_label(body, "Réquisitions · Formation +%d%%    Atelier · Construction +%d%%" % [roundi(w.logistics("tauri", "train") * 100.0), roundi(w.logistics("tauri", "build") * 100.0)], 16, UiTheme.TEXT)
	var boost: float = w.earth_boost("tauri")
	if boost > 0.0:
		add_label(body, "Générateur à naquadah · Bonus logistiques +%d%%" % roundi(boost * 100.0), 15, UiTheme.GREEN)
	# planet bonuses
	add_label(body, "")
	add_label(body, "BONUS PLANÉTAIRES ET ACCORDS", 20, UiTheme.YELLOW, UiTheme.font_bold())
	var bl: PackedStringArray = GameState.bonus_lines("tauri")
	add_label(body, "\n".join(bl) if not bl.is_empty() else "Établissez une base sur une autre planète ou négociez un accord depuis l’Atlas.", 16, UiTheme.TEXT if not bl.is_empty() else UiTheme.DIM)
	for id: String in DataDB.planet_order:
		if GameState.has_accord(id) and not GameState.accord_active(id):
			var dossier: Dictionary = w.accord(id)
			if not dossier.is_empty():
				add_label(body, "%s en suspens. %s" % [dossier["name"], dossier["blocked"]], 15, UiTheme.RED)
	var gb: PackedStringArray = GameState.bonus_lines("goauld")
	if not gb.is_empty():
		add_label(body, "Sous contrôle goa’uld · " + " · ".join(gb), 15, UiTheme.RED)
	# engineers
	add_label(body, "")
	add_label(body, "INGÉNIEURS", 20, UiTheme.YELLOW, UiTheme.font_bold())
	var g3: GridContainer = _grid(4)
	_row(g3, ["Planète", "Excavation / récolte", "Chantier / poste", "Inoccupés"], UiTheme.DIM, true)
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
