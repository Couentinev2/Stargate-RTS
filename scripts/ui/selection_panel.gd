class_name SelectionPanel
extends Control
const French := preload("res://scripts/ui/french.gd")
## Custom-drawn info panel for the current selection.

var world: World
var controller: PlayerController
var _slots: Array = []   # [Rect2, Entity] for multi-selection clicks
var _jobs: Array[Dictionary] = []
var _portraits := {}
var _first_row := 0
var _row_count := 0
const VISIBLE_ROWS := 3
const QUEUE_HINT := "Clic gauche  ·  Priorité       Clic droit  ·  Annuler et rembourser"

const PORTRAIT: Rect2 = Rect2(8, 8, 82, 82)
const CONTENT_X: float = 104.0
const RECESSED: Color = Color("07141f")

func setup(w: World, c: PlayerController) -> void:
	world = w
	controller = c
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(420, 168)
	clip_contents = true
	EventBus.selection_changed.connect(func() -> void: _first_row = 0)
	if w.hud and not GameState.headless:
		preload("res://scripts/ui/rally_overlay.gd").new().setup(w.hud)

func _text(pos: Vector2, s: String, sz: int = 17, col: Color = UiTheme.TEXT, f: Font = null, w: float = -1.0) -> void:
	draw_string(f if f != null else UiTheme.font_regular(), pos, tr(s), HORIZONTAL_ALIGNMENT_LEFT, w, sz, col)

func _bar(r: Rect2, frac: float, col: Color) -> void:
	draw_rect(r, RECESSED)
	var fill: Rect2 = Rect2(r.position + Vector2.ONE, Vector2(maxf(0.0, (r.size.x - 2.0) * clampf(frac, 0.0, 1.0)), r.size.y - 2.0))
	draw_rect(fill, col)
	if fill.size.x > 0.0:
		draw_line(fill.position, Vector2(fill.end.x, fill.position.y), Color(col.lightened(0.45), 0.72))
	draw_rect(r, UiTheme.LINE, false)

func _hp_col(f: float) -> Color:
	return UiTheme.GREEN if f > 0.6 else (UiTheme.YELLOW if f > 0.3 else UiTheme.RED)

func _icon(name: String, r: Rect2, col: Color = Color.WHITE) -> void:
	draw_rect(r, Color("102333"))
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.44)), Color("132b3b"))
	var tex: Texture2D = Kit.icon(name)
	if tex != null:
		draw_texture_rect(tex, r.grow(-r.size.x * 0.17), false, col)
	draw_rect(r, UiTheme.LINE, false)
	var corner: float = r.size.x * 0.23
	draw_line(r.position, r.position + Vector2(corner, 0), col, 1.4, true)
	draw_line(r.position, r.position + Vector2(0, corner), col, 1.4, true)

func _fcol(f: String) -> Color:
	match f:
		"tauri": return UiTheme.BLUE
		"goauld": return UiTheme.GOLD
		"allied": return UiTheme.GREEN
	return UiTheme.TEXT

func _portrait(u: Unit, r: Rect2, accent: Color) -> void:
	if not _portraits.has(u.type_id):
		var path := "res://assets/portraits/%s.png" % u.type_id
		_portraits[u.type_id] = load(path) if ResourceLoader.exists(path) else null
	var image: Texture2D = _portraits[u.type_id]
	if not image:
		_icon(u.def.icon, r, accent)
		return
	draw_rect(r, RECESSED)
	draw_texture_rect(image, r.grow(-1), false)
	draw_rect(r, accent, false, 1.5)

func _identity(icon_name: String, title: String, faction: String, hp: float, hp_max: float, hero: Unit = null) -> void:
	var accent: Color = _fcol(faction)
	if hero:
		_portrait(hero, PORTRAIT, world.orion.COLORS[world.orion.TEAM.find(hero.type_id)])
	else:
		_icon(icon_name, PORTRAIT, accent)
	_text(Vector2(CONTENT_X, 31), title, 27, UiTheme.TEXT, UiTheme.font_bold(), size.x - CONTENT_X - 8.0)
	var fraction: float = hp / maxf(1.0, hp_max)
	var width: float = minf(340.0, size.x - CONTENT_X - 104.0)
	_bar(Rect2(CONTENT_X, 43, width, 9), fraction, _hp_col(fraction))
	_text(Vector2(CONTENT_X + width + 10.0, 52), "%d / %d" % [ceili(hp), int(hp_max)], 15, UiTheme.DIM, UiTheme.font_semi())

func _detail_rule(y: float) -> void:
	draw_line(Vector2(8, y), Vector2(size.x - 8.0, y), Color(UiTheme.LINE, 0.63))

func _draw() -> void:
	_slots.clear()
	_jobs.clear()
	_row_count = 0
	if controller == null or world.active_zone == null:
		return
	var sel: Array = []
	for e: Variant in controller.selection:
		if is_instance_valid(e) and (e as Entity).alive:
			sel.append(e)
	if not controller.sel_ship.is_empty() and world.orbital.ships.has(controller.sel_ship):
		_draw_ship(controller.sel_ship)
	elif controller.selected_gate:
		_draw_gate()
	elif sel.is_empty():
		_draw_planet()
	elif sel.size() == 1:
		if (sel[0] as Entity).is_building:
			_draw_building(sel[0])
		else:
			_draw_unit(sel[0])
	elif sel.size() <= 4 and sel.all(func(e: Entity) -> bool: return e.def.get("hero", false)):
		_draw_heroes(sel)
	elif sel[0] is Building and _can_show_queues(sel):
		_draw_queues(sel)
	else:
		_draw_multi(sel)

func _draw_ship(s: Dictionary) -> void:
	var d: Dictionary = DataDB.units[str(s["type"])]
	_identity(str(d.get("icon", "pad")), str(s["name"]), str(s["faction"]), float(s["hp"]), float(s["max_hp"]))
	_text(Vector2(CONTENT_X, 78), world.orbital.status_text(s), 17, UiTheme.BLUE, UiTheme.font_semi(), size.x - CONTENT_X - 8.0)
	var y: float = 102.0
	var info: PackedStringArray = PackedStringArray()
	info.append("Troupes %d / %d" % [world.orbital.troop_pop(s), Orbital.RING_POP])
	if d.has("carry_fighters"):
		info.append("X-302 %d / %d" % [(s["docked"] as Array).size(), int(d["carry_fighters"])])
	var bcd: float = float(s["bomb_cd"])
	info.append("Frappe %s" % ("prête" if bcd <= 0.0 else "%d s" % ceili(bcd)))
	_text(Vector2(8, y), "   ".join(info), 16, UiTheme.TEXT)
	var inc: float = world.orbital.incoming_dps(s) if str(s["state"]) == "orbit" else 0.0
	if inc > 0.0:
		_text(Vector2(8, y + 23), "SOUS LE FEU  ·  −%d intégrité/s" % int(inc), 16, UiTheme.RED, UiTheme.font_bold())
	else:
		_text(Vector2(8, y + 23), "Réparations en orbite alliée." if str(s["state"]) == "orbit" else "En transit hyperspatial.", 15, UiTheme.DIM)
	_detail_rule(size.y - 31.0)
	_text(Vector2(8, size.y - 10), "J Saut   B Frappe   R / U Anneaux   L Escorte", 15, UiTheme.DIM)

func _draw_planet() -> void:
	var z: PlanetZone = world.active_zone
	_icon("galaxy", PORTRAIT, UiTheme.BLUE)
	var owner: String = GameState.owner_of(z.id)
	var designation: String = str(z.def.get("designation", ""))
	_text(Vector2(CONTENT_X, 33), UiTheme.world_name(z.id), 29, UiTheme.TEXT, UiTheme.font_bold())
	_text(Vector2(CONTENT_X, 57), designation, 17, UiTheme.owner_color(owner), UiTheme.font_semi())
	draw_multiline_string(UiTheme.font_regular(), Vector2(CONTENT_X, 83), tr(str(z.def.get("summary", ""))), HORIZONTAL_ALIGNMENT_LEFT, size.x - CONTENT_X - 8.0, 16, 2, UiTheme.DIM)
	_detail_rule(size.y - 33.0)
	_text(Vector2(8, size.y - 11), "TAB  Atlas    ·    G  Porte    ·    M  Former une équipe", 15, UiTheme.BLUE)

func _draw_gate() -> void:
	var z: PlanetZone = world.active_zone
	var g: Stargate = z.gate
	if g == null:
		return
	_icon("dial", PORTRAIT, UiTheme.BLUE)
	_text(Vector2(CONTENT_X, 30), "Porte des étoiles", 28, UiTheme.TEXT, UiTheme.font_bold())
	_text(Vector2(CONTENT_X, 54), "%s  ·  %s" % [UiTheme.world_name(z.id), g.status_text()], 17, UiTheme.BLUE)
	var addr: Array = z.def["address"]
	var step: float = minf(46.0, (size.x - CONTENT_X - 8.0) / 7.0)
	for i: int in addr.size():
		var r: Rect2 = Rect2(CONTENT_X + i * step, 63, step - 5.0, 37)
		draw_rect(r, Color("102333"))
		draw_rect(r, UiTheme.LINE, false)
		UiTheme.draw_glyph(self, r, int(addr[i]), UiTheme.BLUE)
	var r7: Rect2 = Rect2(CONTENT_X + 6.0 * step, 63, step - 5.0, 37)
	draw_rect(r7, Color("192b35"))
	draw_rect(r7, UiTheme.LINE, false)
	UiTheme.draw_glyph(self, r7, 1, UiTheme.GOLD)
	_detail_rule(112.0)
	_text(Vector2(8, 134), "Passage à sens unique. Éloignez-vous du vortex à l’ouverture.", 15, UiTheme.DIM)
	if not controller.can_use_gate(z):
		_text(Vector2(8, 156), "Approchez une unité ou installez une base avancée pour composer.", 15, UiTheme.RED, UiTheme.font_semi(), size.x - 16.0)

func _status(u: Unit) -> String:
	if u.in_transit:
		return "Dans le vortex"
	match u.state:
		Unit.S.MOVE:
			if u.cur.has("patrol"): return "En patrouille"
			return "Marche d’attaque" if u.attack_moving else "En déplacement"
		Unit.S.ATTACK: return "Au combat"
		Unit.S.GATHER: return "Récolte · %s" % French.term(u.gather_kind.capitalize())
		Unit.S.RETURN: return "Transport · %d %s" % [int(u.carry_amt), French.term(u.carry_kind.capitalize())]
		Unit.S.BUILD: return "En construction"
		Unit.S.PICKUP: return "Récupération · %s" % u.art_target.display_name() if is_instance_valid(u.art_target) else "Récupère un artefact"
		Unit.S.DELIVER: return "En route avec %s" % u.carrying.display_name() if is_instance_valid(u.carrying) else "En livraison"
		Unit.S.SALVAGE: return "Récupération de l’épave (%d %%)" % int(100.0 * u.art_target.salvage_done / Artifact.SALVAGE_TIME) if is_instance_valid(u.art_target) else "En récupération"
		Unit.S.STAFF: return "En service · %s" % str(u.staff_at.def["name"]) if is_instance_valid(u.staff_at) else "Au travail"
		Unit.S.GATE: return "Vers la Porte (%s)" % str(DataDB.planets[u.gate_dest]["name"]) if DataDB.planets.has(u.gate_dest) else "Vers la Porte"
	return "Tient sa position" if u.hold else "En attente"

func _draw_unit(u: Unit) -> void:
	var title: String = (u.team_name() + "  ·  " if u.team > 0 else "") + French.term(u.display_name()) + ("  " + "▴".repeat(u.rank) if u.rank > 0 else "")
	var hero: bool = u.def.get("hero", false)
	_identity(str(u.def.get("icon", "rifleman")), title, u.faction, u.hp, u.max_hp, u if hero else null)
	var stats: String
	if u.dmg > 0.0:
		stats = "Dégâts %d    Portée %d m    Cadence %.1f s    Armure %s" % [int(u.dmg), int(u.atk_range), u.cooldown, French.term(u.armor.capitalize())]
	else:
		stats = "Sans arme    Armure %s    Vitesse %.1f" % [French.term(u.armor.capitalize()), u.speed]
	_text(Vector2(CONTENT_X, 78), stats, 16, UiTheme.TEXT, UiTheme.font_regular(), size.x - CONTENT_X - 8.0)
	var st: String = _status(u)
	if u.carrying != null and u.state != Unit.S.DELIVER:
		st += "   ·   Artefact : %s" % u.carrying.display_name()
	if u.stun_t > 0.0:
		st = "Étourdi"
	if hero:
		var index: int = world.orion.TEAM.find(u.type_id)
		var ability: Array = world.orion.ABILITIES[index]
		var remaining: int = world.orion.cooldown(u.type_id)
		var badge := "[%s]   %s" % [ability[2], ability[0]]
		if u.type_id=="sg_scholar" and u.zone.id in ["earth","area51"]: badge="Fouilles hors Terre"
		if remaining > 0:
			badge += "   ·   %d s" % remaining
		var length := UiTheme.font_bold().get_string_size(tr(badge), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		_text(Vector2(size.x - length - 8, 111), badge, 17, UiTheme.DIM if remaining else world.orion.COLORS[index], UiTheme.font_bold())
		_text(Vector2(8, 111), st, 17, _fcol(u.faction), UiTheme.font_semi(), size.x - length - 30)
	else:
		_text(Vector2(8, 111), st, 17, _fcol(u.faction), UiTheme.font_semi())
	_detail_rule(120.0)
	draw_multiline_string(UiTheme.font_regular(), Vector2(8, 142), tr(str(u.def.get("desc", ""))), HORIZONTAL_ALIGNMENT_LEFT, size.x - 16.0, 15, 2, UiTheme.DIM)

func _draw_building(b: Building) -> void:
	_identity(str(b.def.get("icon", "hq")), str(b.def["name"]), b.faction, b.hp, b.max_hp)
	if not b.built:
		_text(Vector2(CONTENT_X, 80), "Construction  ·  %d %%" % int(b.progress * 100.0), 17, UiTheme.BLUE)
		_bar(Rect2(CONTENT_X, 88, minf(300.0, size.x - CONTENT_X - 10.0), 9), b.progress, UiTheme.BLUE)
		_text(Vector2(8, 128), "Sélectionnez un ingénieur puis faites un clic droit sur le chantier.", 15, UiTheme.DIM)
		return
	if b.faction != "tauri":
		draw_multiline_string(UiTheme.font_regular(), Vector2(104, 80), tr(str(b.def.get("desc", ""))), HORIZONTAL_ALIGNMENT_LEFT, size.x - 112, 16, 3, UiTheme.DIM)
		return
	if b.queue.is_empty():
		draw_multiline_string(UiTheme.font_regular(), Vector2(104, 80), tr(str(b.def.get("desc", ""))), HORIZONTAL_ALIGNMENT_LEFT, size.x - 112, 16, 3, UiTheme.DIM)
	else:
		_queue_row(b, Vector2(CONTENT_X, 62), false)
		_text(Vector2(8, 135), QUEUE_HINT, 16, UiTheme.DIM, UiTheme.font_semi())
	if b.population_shortfall() == 0:
		var details: PackedStringArray = []
		if b.def.has("levels"):
			details.append("Niveau %d / %d" % [b.level, (b.def["levels"] as Array).size()])
		if b.def.has("production"):
			details.append("+%d %s/min" % [roundi(b.production_rate()), French.term(str(b.def["production"]["res"]).capitalize())])
		if b.staff_slots() > 0:
			details.append("Équipe %d / %d" % [b.staff_working(), b.staff_slots()])
		if b.rally_set:
			details.append("Ralliement actif")
		elif b.def.has("trains") and not b.queue.is_empty():
			details.append("Clic droit sur le terrain pour fixer le point de ralliement")
		_text(Vector2(8, size.y - 12.0), "    ·    ".join(details), 16, UiTheme.BLUE, UiTheme.font_semi(), size.x - 16.0)
	else:
		var hint := "Capacité insuffisante · Construisez des quartiers pour reprendre."
		if int(GameState.factions.tauri.pop_cap) >= GameState.POP_MAX + world.orion.members.size():
			hint = "Population maximale · Libérez des places pour reprendre."
		_text(Vector2(8, size.y - 10.0), hint, 16, UiTheme.RED, UiTheme.font_semi())

func _task(q: Dictionary) -> Dictionary:
	match q.kind:
		"unit": return DataDB.units[q.id]
		"upgrade": return DataDB.upgrades[q.id]
		"research": return DataDB.research[q.id]
		"level": return {"name":"Niveau %s" % q.id, "icon":"upgrade"}
		"age": return {"name":"Passage à l’âge %s" % GameState.AGE_ROMAN[int(q.id)], "icon":"age"}
	return {"name":"Production", "icon":"research"}

func _queue_row(b: Building, pos: Vector2, compact: bool) -> void:
	var missing := b.population_shortfall()
	var accent := UiTheme.RED if missing else UiTheme.BLUE
	var side := 31.0 if compact else 50.0
	var pitch := side + 7.0
	var x := pos.x + Building.QUEUE_MAX * pitch + 6.0
	if b.queue.is_empty():
		_text(pos + Vector2(0, 22), "Disponible" if b.built else "Construction en cours", 16, UiTheme.DIM)
		return
	for i: int in Building.QUEUE_MAX:
		var r := Rect2(pos + Vector2(i * pitch, 0), Vector2.ONE * side)
		if i >= b.queue.size():
			draw_rect(r, RECESSED)
			draw_rect(r, Color(UiTheme.LINE, 0.46), false)
			continue
		var job: Dictionary = b.queue[i]
		var active := i == 0
		var tint := accent if active else UiTheme.DIM
		_icon(_task(job).icon, r, tint)
		if active or job.t > 0.0:
			_bar(Rect2(r.position.x, r.end.y - 4, side, 6), job.t / maxf(0.01, job.time), tint)
		if r.has_point(get_local_mouse_position()):
			draw_rect(r.grow(1), UiTheme.YELLOW, false, 2)
		_jobs.append({"rect":r, "owner":b, "index":i, "task":job})
	var q: Dictionary = b.queue.front()
	var title: String = _task(q).name
	var state := "%d s" % b.work_seconds_left(q)
	if q.kind == "unit" and b._queue_speed(q) > 1.0:
		state += "   ×1,5"
		accent = UiTheme.GREEN
	if missing:
		accent = UiTheme.RED
		state = "Il manque %d place%s" % [missing, "s" if missing > 1 else ""]
	if compact:
		_text(Vector2(x, pos.y + 21), title, 16, UiTheme.TEXT, UiTheme.font_semi(), size.x - x - 145)
		_text(Vector2(size.x - 138, pos.y + 21), state, 16, accent, UiTheme.font_bold())
	else:
		_text(Vector2(x, pos.y + 19), title, 19, UiTheme.TEXT, UiTheme.font_bold(), size.x - x - 6)
		if not missing:
			state += "   ·   %d / %d en file" % [b.queue.size(), Building.QUEUE_MAX]
		_text(Vector2(x, pos.y + 43), state, 17, accent, UiTheme.font_semi())

func _can_show_queues(sel: Array) -> bool:
	var any_jobs := false
	for e: Entity in sel:
		if not (e is Building) or e.faction != "tauri" or e.type_id != sel[0].type_id:
			return false
		if not (e as Building).queue.is_empty():
			any_jobs = true
	return any_jobs

func _draw_queues(sel: Array) -> void:
	_row_count = sel.size()
	_first_row = clampi(_first_row, 0, maxi(0, _row_count - VISIBLE_ROWS))
	var end := mini(_row_count, _first_row + VISIBLE_ROWS)
	_text(Vector2(8, 19), "%s   × %d" % [sel[0].def.name, _row_count], 19, UiTheme.TEXT, UiTheme.font_bold())
	if _row_count > VISIBLE_ROWS:
		_text(Vector2(size.x - 180, 18), "Molette     %d–%d / %d" % [_first_row + 1, end, _row_count], 16, UiTheme.BLUE)
	_detail_rule(25)
	for i in range(_first_row, end):
		var b: Building = sel[i]
		var y := 30 + (i - _first_row) * 38
		var r := Rect2(8, y, 31, 31)
		_icon(b.def.icon, r, UiTheme.BLUE)
		_bar(Rect2(r.position.x, r.end.y - 3, r.size.x, 5), b.hp / b.max_hp, _hp_col(b.hp / b.max_hp))
		_slots.append([r, b])
		_text(Vector2(46, y + 21), "%02d" % (i + 1), 16, UiTheme.DIM)
		_queue_row(b, Vector2(80, y), true)
	_text(Vector2(8, size.y - 8), QUEUE_HINT, 16, UiTheme.DIM, UiTheme.font_semi())

func _job_at(point: Vector2) -> Dictionary:
	for hit: Dictionary in _jobs:
		if not hit.rect.has_point(point) or not is_instance_valid(hit.owner):
			continue
		var b: Building = hit.owner
		if not b.alive or b.zone != world.active_zone or not controller.selection.has(b):
			continue
		# Completion may advance the queue between redraws. Identical units still
		# have separate job dictionaries and must never cancel one another.
		if hit.index < b.queue.size() and is_same(hit.task, b.queue[hit.index]):
			return hit
	return {}

func _get_tooltip(at_position: Vector2) -> String:
	var hit := _job_at(at_position)
	if hit.is_empty():
		for entry: Array in _slots:
			if not entry[0].has_point(at_position) or not is_instance_valid(entry[1]):
				continue
			var e: Entity = entry[1]
			if e.def.get("hero", false):
				var ability: Array = world.orion.ABILITIES[world.orion.TEAM.find(e.type_id)]
				if entry.size()>2 and at_position.y>123.:
					if e.type_id=="sg_scholar" and e.zone.id in ["earth","area51"]: return "Rejoignez un monde habité ou des vestiges par la Porte."
					return "%s  [%s]\n%s\nCliquez pour activer la compétence."%[ability[0],ability[2],ability[3]]
				return "%s   ·   %s\n%s\nClic pour sélectionner   ·   Maj + clic pour retirer du groupe" % [e.def.name, ability[0], ability[3]]
			return "%s\nClic pour sélectionner   ·   Maj + clic pour retirer du groupe" % e.def.name
		return ""
	var q: Dictionary = hit.task
	var desc := "%s   ·   Travail restant   %d s" % [_task(q).name, hit.owner.work_seconds_left(q)]
	if hit.index > 0:
		desc += "\nClic gauche pour passer en tête. Le travail en cours est conservé."
	elif hit.owner.population_shortfall() > 0:
		desc += "\nConstruisez des quartiers pour reprendre."
	desc += "\nClic droit pour annuler"
	var refund := int(q.cost.get("naquadah", 0))
	if refund > 0:
		desc += " et récupérer %d de naquadah" % refund
	return desc + "."

func _draw_heroes(sel: Array) -> void:
	var step := minf(159.0, (size.x - 12.) / sel.size())
	var start := (size.x - step * sel.size()) * .5
	for i in sel.size():
		var u: Unit = sel[i]
		var index: int = world.orion.TEAM.find(u.type_id)
		var accent: Color = world.orion.COLORS[index]
		var x := start + i * step
		if i > 0:
			draw_line(Vector2(x, 10), Vector2(x, size.y - 8), UiTheme.LINE)
		var rect := Rect2(x + 5, 4, step - 10, size.y - 8)
		if rect.has_point(get_local_mouse_position()):
			draw_rect(rect, Color(accent, .10))
		var portrait := Rect2(x + step * .5 - 33, 7, 66, 66)
		_portrait(u, portrait, accent)
		_bar(Rect2(portrait.position.x, 73, 66, 6), u.hp / u.max_hp, _hp_col(u.hp / u.max_hp))
		draw_string(UiTheme.font_bold(), Vector2(x, 100), world.orion.NAMES[index], HORIZONTAL_ALIGNMENT_CENTER, step, 20, UiTheme.TEXT)
		draw_string(UiTheme.font_regular(), Vector2(x, 119), tr(u.def.role), HORIZONTAL_ALIGNMENT_CENTER, step, 16, UiTheme.DIM)
		var seconds: int = world.orion.cooldown(u.type_id)
		var ability: Array = world.orion.ABILITIES[index]
		var here:=u.type_id!="sg_scholar" or u.zone.id not in ["earth","area51"]
		var text := "[%s]   %s" % [ability[2], "%d s" % seconds if seconds else ability[0]]
		if not here: text="Fouilles hors Terre"
		var button:=Rect2(x+6,124,step-12,28)
		var lit:=button.has_point(get_local_mouse_position())
		if here:
			draw_rect(button,Color(accent,.20 if lit else .09))
			draw_rect(button,Color(accent,.85 if lit else .45),false,1.)
		draw_string(UiTheme.font_semi(), Vector2(x, 144), tr(text), HORIZONTAL_ALIGNMENT_CENTER, step, 16, UiTheme.DIM if seconds or not here else accent)
		_slots.append([rect, u, here])

func _draw_multi(sel: Array) -> void:
	var s: float = 42.0
	var spacing: float = s + 5.0
	var cols: int = clampi(floori((size.x - 12.0) / spacing), 1, 12)
	var rows: int = maxi(1, floori((size.y - 24.0) / spacing))
	var n: int = mini(sel.size(), cols * rows)
	for i: int in n:
		var e: Entity = sel[i]
		var r: Rect2 = Rect2(8 + (i % cols) * spacing, 6 + (i / cols) * spacing, s, s - 4)
		if e.def.get("hero", false):
			_portrait(e, r, world.orion.COLORS[world.orion.TEAM.find(e.type_id)])
		else:
			_icon(str(e.def.get("icon", "rifleman")), r, _fcol(e.faction))
		var f: float = clampf(e.hp / maxf(1.0, e.max_hp), 0.0, 1.0)
		draw_rect(Rect2(r.position.x, r.end.y, s, 3), RECESSED)
		draw_rect(Rect2(r.position.x, r.end.y, s * f, 3), _hp_col(f))
		_slots.append([r.grow_individual(0.0, 0.0, 0.0, 3.0), e])
	if sel.size() > n:
		_text(Vector2(8, size.y - 6), "%d sélectionnés  ·  %d hors panneau" % [sel.size(), sel.size() - n], 15, UiTheme.DIM)
	else:
		_text(Vector2(8, size.y - 6), "%d sélectionnés" % sel.size(), 15, UiTheme.DIM)

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		if _row_count > VISIBLE_ROWS and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_first_row = clampi(_first_row + (1 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, _row_count - VISIBLE_ROWS)
			queue_redraw()
			accept_event()
			return
		if ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and not _jobs.is_empty():
			var hit := _job_at(ev.position)
			if not hit.is_empty() and not world.hud.modal_open() and not GameState.over:
				var b: Building = hit.owner
				var ok := b.cancel_at(hit.index) if ev.button_index == MOUSE_BUTTON_RIGHT else b.prioritize_at(hit.index)
				if ok:
					Audio.play_ui("click", 0.5)
					world.hud._refresh()
				accept_event()
				return
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		for s: Array in _slots:
			if (s[0] as Rect2).has_point((ev as InputEventMouseButton).position) and is_instance_valid(s[1]):
				if s.size()>2 and s[2] and ev.position.y>=124. and not ev.shift_pressed:
					if controller.selection.has(s[1]) and not world.hud.modal_open():
						controller._ability(s[1].type_id)
						world.hud._refresh()
					accept_event()
					return
				if (ev as InputEventMouseButton).shift_pressed:
					var rest: Array = controller.selection.duplicate()
					rest.erase(s[1])
					controller.select(rest)
				else:
					controller.select([s[1]])
				break
		accept_event()
