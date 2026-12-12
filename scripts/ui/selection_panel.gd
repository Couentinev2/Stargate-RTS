class_name SelectionPanel
extends Control
## Custom-drawn info panel for the current selection.

var world: World
var controller: PlayerController
var _slots: Array = []   # [Rect2, Entity] for multi-selection clicks

func setup(w: World, c: PlayerController) -> void:
	world = w
	controller = c
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(640, 168)

func _text(pos: Vector2, s: String, sz: int = 17, col: Color = UiTheme.TEXT, f: Font = null, w: float = -1.0) -> void:
	draw_string(f if f != null else UiTheme.font_regular(), pos, s, HORIZONTAL_ALIGNMENT_LEFT, w, sz, col)

func _bar(r: Rect2, frac: float, col: Color) -> void:
	draw_rect(r, Color(0, 0, 0, 0.6))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(frac, 0.0, 1.0), r.size.y)), col)
	draw_rect(r, UiTheme.LINE, false, 1.0)

func _hp_col(f: float) -> Color:
	return UiTheme.GREEN if f > 0.6 else (UiTheme.YELLOW if f > 0.3 else UiTheme.RED)

func _icon(name: String, r: Rect2, col: Color = Color.WHITE) -> void:
	draw_rect(r, Color(0.02, 0.03, 0.05, 0.8))
	draw_texture_rect(Kit.icon(name), r.grow(-4), false, col)
	draw_rect(r, UiTheme.LINE, false, 1.0)

func _fcol(f: String) -> Color:
	match f:
		"tauri": return Color(0.75, 0.88, 1.0)
		"goauld": return Color(1.0, 0.7, 0.4)
	return Color(0.9, 0.9, 0.75)

func _draw() -> void:
	_slots.clear()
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
	else:
		_draw_multi(sel)

func _draw_ship(s: Dictionary) -> void:
	var d: Dictionary = DataDB.units[str(s["type"])]
	_icon(str(d.get("icon", "pad")), Rect2(8, 10, 64, 64), _fcol(str(s["faction"])))
	_text(Vector2(84, 32), str(s["name"]).to_upper(), 24, UiTheme.YELLOW, UiTheme.font_stencil())
	_text(Vector2(84, 54), world.orbital.status_text(s), 17, UiTheme.BLUE)
	var f: float = float(s["hp"]) / float(s["max_hp"])
	_bar(Rect2(84, 64, 260, 12), f, _hp_col(f))
	_text(Vector2(352, 76), "%d / %d" % [int(s["hp"]), int(s["max_hp"])], 15, UiTheme.DIM)
	var y: float = 102.0
	var info: PackedStringArray = PackedStringArray()
	info.append("Troops aboard: %d / %d pop" % [world.orbital.troop_pop(s), Orbital.RING_POP])
	if d.has("carry_fighters"):
		info.append("X-302s docked: %d / %d" % [(s["docked"] as Array).size(), int(d["carry_fighters"])])
	var bcd: float = float(s["bomb_cd"])
	info.append("Bombard: %s" % ("ready" if bcd <= 0.0 else "%d s" % int(ceil(bcd))))
	_text(Vector2(8, y), "   ".join(info), 16, UiTheme.TEXT)
	var inc: float = world.orbital.incoming_dps(s) if str(s["state"]) == "orbit" else 0.0
	if inc > 0.0:
		_text(Vector2(8, y + 24), "UNDER FIRE: -%d hull / s" % int(inc), 16, UiTheme.RED, UiTheme.font_bold())
	else:
		_text(Vector2(8, y + 24), "Repairs in orbit over friendly worlds." if str(s["state"]) == "orbit" else "In hyperspace.", 15, UiTheme.DIM)
	_text(Vector2(8, size.y - 10), "J: hyperspace   B: bombard   R / U: rings down / up   L: launch fighters", 14, UiTheme.DIM)

func _draw_planet() -> void:
	var z: PlanetZone = world.active_zone
	_text(Vector2(8, 26), str(z.def["name"]).to_upper(), 26, UiTheme.YELLOW, UiTheme.font_stencil())
	_text(Vector2(8, 50), str(z.def.get("subtitle", "")), 17, UiTheme.DIM)
	draw_multiline_string(UiTheme.font_regular(), Vector2(8, 78), str(z.def.get("summary", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 17, 3, UiTheme.TEXT)
	_text(Vector2(8, size.y - 10), "Left-drag: select   Right-click: order   M: form team   Alt+click: select team   G: Stargate   Tab: galaxy map", 14, UiTheme.DIM)

func _draw_gate() -> void:
	var z: PlanetZone = world.active_zone
	var g: Stargate = z.gate
	_icon("dial", Rect2(8, 8, 84, 84), UiTheme.BLUE)
	_text(Vector2(104, 30), "STARGATE", 26, UiTheme.YELLOW, UiTheme.font_stencil())
	_text(Vector2(104, 54), "%s  -  %s" % [str(z.def["name"]), g.status_text()], 18)
	var addr: Array = z.def["address"]
	for i: int in addr.size():
		var r: Rect2 = Rect2(104 + i * 46, 64, 40, 40)
		draw_rect(r, Color(0.02, 0.03, 0.05, 0.8))
		UiTheme.draw_glyph(self, r, int(addr[i]), UiTheme.BLUE)
	var r7: Rect2 = Rect2(104 + 6 * 46, 64, 40, 40)
	draw_rect(r7, Color(0.02, 0.03, 0.05, 0.8))
	UiTheme.draw_glyph(self, r7, 1, UiTheme.GOLD)
	_text(Vector2(8, 128), "Outgoing wormholes are one-way. Keep clear of the vortex when the gate opens.", 15, UiTheme.DIM)
	if not controller.can_use_gate(z):
		_text(Vector2(8, 150), "You need units near the gate (or a Forward Operating Base here) to dial out.", 15, UiTheme.RED)

func _status(u: Unit) -> String:
	if u.in_transit:
		return "In the wormhole"
	match u.state:
		Unit.S.MOVE: return "Attack-moving" if u.attack_moving else "Moving"
		Unit.S.ATTACK: return "Engaging"
		Unit.S.GATHER: return "Gathering %s" % u.gather_kind.capitalize()
		Unit.S.RETURN: return "Hauling %d %s" % [int(u.carry_amt), u.carry_kind.capitalize()]
		Unit.S.BUILD: return "Constructing"
		Unit.S.PICKUP: return "Picking up the %s" % u.art_target.display_name() if u.art_target != null and is_instance_valid(u.art_target) else "Picking up an artifact"
		Unit.S.DELIVER: return "Carrying the %s to %s" % [u.carrying.display_name(), "the Research Lab" if u.faction == "tauri" else "its site"] if u.carrying != null else "Delivering"
		Unit.S.SALVAGE: return "Salvaging the wreck (%d%%)" % int(100.0 * u.art_target.salvage_done / Artifact.SALVAGE_TIME) if u.art_target != null and is_instance_valid(u.art_target) else "Salvaging"
		Unit.S.STAFF: return "Working at the %s" % str(u.staff_at.def["name"]) if u.staff_at != null and is_instance_valid(u.staff_at) else "Working"
		Unit.S.GATE: return "Heading for the Stargate (%s)" % str(DataDB.planets[u.gate_dest]["name"]) if DataDB.planets.has(u.gate_dest) else "Heading for the Stargate"
	return "Holding position" if u.hold else "Idle"

func _draw_unit(u: Unit) -> void:
	_icon(str(u.def.get("icon", "rifleman")), Rect2(8, 8, 84, 84), _fcol(u.faction))
	_text(Vector2(104, 30), (u.team_name() + "  " if u.team > 0 else "") + u.display_name().to_upper() + ("  " + "^".repeat(u.rank) if u.rank > 0 else ""), 26, UiTheme.YELLOW if u.faction == "tauri" else UiTheme.GOLD, UiTheme.font_stencil())
	var f: float = u.hp / u.max_hp
	_bar(Rect2(104, 40, 300, 14), f, _hp_col(f))
	_text(Vector2(412, 53), "%d / %d" % [int(ceil(u.hp)), int(u.max_hp)], 16)
	if u.dmg > 0.0:
		_text(Vector2(104, 80), "Damage %d    Range %d    Reload %.1fs    Armor: %s" % [int(u.dmg), int(u.atk_range), u.cooldown, u.armor.capitalize()], 16)
	else:
		_text(Vector2(104, 80), "Unarmed    Armor: %s    Speed %.1f" % [u.armor.capitalize(), u.speed], 16)
	var st: String = _status(u)
	if u.carrying != null and u.state != Unit.S.DELIVER:
		st += "   [carrying the %s]" % u.carrying.display_name()
	if u.stun_t > 0.0:
		st = "Stunned"
	_text(Vector2(104, 104), st, 17, UiTheme.BLUE)
	draw_multiline_string(UiTheme.font_regular(), Vector2(8, 128), str(u.def.get("desc", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 15, 2, UiTheme.DIM)

func _draw_building(b: Building) -> void:
	_icon(str(b.def.get("icon", "hq")), Rect2(8, 8, 84, 84), _fcol(b.faction))
	_text(Vector2(104, 30), str(b.def["name"]).to_upper(), 26, UiTheme.YELLOW if b.faction == "tauri" else UiTheme.GOLD, UiTheme.font_stencil())
	var f: float = b.hp / b.max_hp
	_bar(Rect2(104, 40, 300, 14), f, _hp_col(f))
	_text(Vector2(412, 53), "%d / %d" % [int(ceil(b.hp)), int(b.max_hp)], 16)
	if not b.built:
		_text(Vector2(104, 80), "Under construction  %d%%" % int(b.progress * 100.0), 17, UiTheme.BLUE)
		_bar(Rect2(104, 88, 300, 10), b.progress, UiTheme.BLUE)
		_text(Vector2(8, 128), "Engineers must work on the site to finish it. Right-click it with Engineers selected.", 15, UiTheme.DIM)
		return
	if b.faction != "tauri":
		draw_multiline_string(UiTheme.font_regular(), Vector2(104, 80), str(b.def.get("desc", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 112, 16, 3, UiTheme.DIM)
		return
	if b.queue.is_empty():
		draw_multiline_string(UiTheme.font_regular(), Vector2(104, 80), str(b.def.get("desc", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 112, 16, 3, UiTheme.DIM)
	else:
		for i: int in b.queue.size():
			var q: Dictionary = b.queue[i]
			var ic: String = "research"
			match str(q["kind"]):
				"unit": ic = str(DataDB.units[str(q["id"])]["icon"])
				"upgrade": ic = str(DataDB.upgrades[str(q["id"])]["icon"])
				"research": ic = str(DataDB.research[str(q["id"])]["icon"])
				"level": ic = "upgrade"
				"age": ic = "age"
			var r: Rect2 = Rect2(104 + i * 58, 66, 52, 52)
			_icon(ic, r, Color.WHITE if i == 0 else Color(0.7, 0.75, 0.8))
			if i == 0:
				_bar(Rect2(104, 124, 5 * 58 - 6, 10), float(q["t"]) / maxf(0.01, float(q["time"])), UiTheme.BLUE)
		if b.blocked_pop:
			_text(Vector2(104, 154), "POPULATION CAP REACHED - build Crew Quarters", 16, UiTheme.RED, UiTheme.font_bold())
	if b.rally_set:
		_text(Vector2(430, 80), "Rally point set", 15, UiTheme.DIM)
	if b.def.has("production") or b.def.has("levels"):
		var line: String = "Level %d / %d" % [b.level, (b.def.get("levels", [{}]) as Array).size()]
		if b.def.has("production"):
			line += "    +%d %s/min" % [int(round(b.production_rate())), str(b.def["production"]["res"]).capitalize()]
		if b.staff_slots() > 0:
			line += "    Staff %d / %d" % [b.staff_working(), b.staff_slots()]
		_text(Vector2(104, 156 if not b.queue.is_empty() else 150), line, 17, UiTheme.BLUE)

func _draw_multi(sel: Array) -> void:
	var cols: int = 12
	var s: float = 50.0
	var n: int = mini(sel.size(), 36)
	for i: int in n:
		var e: Entity = sel[i]
		var r: Rect2 = Rect2(8 + (i % cols) * (s + 2), 6 + (i / cols) * (s + 4), s, s - 6)
		_icon(str(e.def.get("icon", "rifleman")), r, _fcol(e.faction))
		var f: float = e.hp / e.max_hp
		draw_rect(Rect2(r.position.x, r.end.y, s * f, 4), _hp_col(f))
		_slots.append([r, e])
	if sel.size() > n:
		_text(Vector2(8, size.y - 6), "+%d more" % (sel.size() - n), 15, UiTheme.DIM)
	else:
		_text(Vector2(size.x - 150, size.y - 6), "%d units selected" % sel.size(), 15, UiTheme.DIM)

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		for s: Array in _slots:
			if (s[0] as Rect2).has_point((ev as InputEventMouseButton).position) and is_instance_valid(s[1]):
				if (ev as InputEventMouseButton).shift_pressed:
					var rest: Array = controller.selection.duplicate()
					rest.erase(s[1])
					controller.select(rest)
				else:
					controller.select([s[1]])
				break
		accept_event()
