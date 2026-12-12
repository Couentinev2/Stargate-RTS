extends RefCounted
## The gate order carries a single-use phase charge. All clocks use campaign time.
const WINDOW := 22.0
const DELAY := 80.0
const NEXT := "phase_next"
var world: World
var _members: Array[Unit] = []

func setup(w: World) -> void:
	world = w
	_members.clear()
	if not world.living(): return
	for z: PlanetZone in world.zone_list:
		var index := 0
		for u: Unit in z.units:
			# Restore relocates in-flight gate arrivals before this service is built.
			# Only finish the tagged route if it actually reached its destination.
			if u.state == Unit.S.GATE and u.cur.get("phase_route", false) and u.cur.get("dest", "") == z.id:
				u.arrived(z, z.gate.rally_point(index))
				world.on_unit_arrived(u, z, "earth")
				index += 1
			elif active(u):
				_track(u)
			elif u.phase_until > 0.0:
				break_phase(u)

func cooldown() -> int:
	return maxi(0, ceili(float(GameState.flags.get(NEXT, 0.0)) - GameState.time))

func blocked(troops: Array, dest: String) -> String:
	if not world.living() or not world.zones.has(dest) or dest == "earth":
		return "Choisissez un monde hostile depuis la Terre."
	if GameState.stage(dest) < GameState.STAGE_SCOUTED:
		return "Envoyez d’abord un MALP en reconnaissance."
	if GameState.owner_of(dest) not in ["goauld", "contested"]:
		return "Réservé aux mondes occupés ou disputés."
	if troops.is_empty() or troops.size() > 4:
		return "Sélectionnez de 1 à 4 personnes à pied au SGC."
	for u in troops:
		if not is_instance_valid(u) or not u is Unit or not u.alive or u.faction != "tauri" or u.in_transit or u.zone != world.zones.earth or troops.count(u) > 1:
			return "Sélectionnez de 1 à 4 personnes à pied au SGC."
		if u.probe or u.flying or u.def.get("no_gate", false) or u.def.get("capital", false) or u.carrying != null:
			return "Seul le personnel à pied sans artefact peut se déphaser."
	if cooldown() > 0:
		return "Recharge du passage discret · %d s" % cooldown()
	return world.can_dial("earth", dest, "tauri")

func dispatch(troops: Array, dest: String) -> String:
	var reason := blocked(troops, dest)
	if not reason.is_empty(): return reason
	for u: Unit in troops:
		u.order_gate(dest)
		u.cur["phase_route"] = true
	GameState.flags[NEXT] = GameState.time + DELAY
	return ""

func on_arrival(u: Unit, z: PlanetZone) -> void:
	if not u.phase_arrival: return
	u.phase_arrival = false
	# A Shift-queued action may already have replaced the rally walk.
	if u.state not in [Unit.S.IDLE, Unit.S.MOVE] or u.attack_moving: return
	u.phase_zone = z.id
	u.phase_until = GameState.time + WINDOW
	_track(u)
	if GameState.flags.get("phase_announced", 0.0) != GameState.flags[NEXT]:
		GameState.flags["phase_announced"] = GameState.flags[NEXT]
		EventBus.alert.emit("Passage discret · 22 s. Marchez sans engager le combat.", "info", z.id, u.position)

func active(u: Unit) -> bool:
	return is_instance_valid(u) and u.in_phase()

func break_phase(u: Unit) -> void:
	if not is_instance_valid(u) or u.phase_until <= 0.0: return
	u.phase_until = 0.0
	u.phase_zone = ""
	_members.erase(u)
	var marker := u.get_node_or_null("PhaseMarker")
	if marker: marker.queue_free()

func _track(u: Unit) -> void:
	_members.append(u)
	if GameState.headless: return
	var marker := Node3D.new()
	marker.name = "PhaseMarker"
	u.add_child(marker)
	var glow := Kit.unshaded("phase_glow", Color("#60dcff"), 1.4)
	Kit.torus(marker, 0.76, 0.83, Vector3.UP * 0.13, glow)
	var label := Label3D.new()
	label.name = "Countdown"
	label.fixed_size = true
	label.pixel_size = 0.0012
	label.font = UiTheme.font_bold()
	label.font_size = 18
	label.outline_size = 7
	label.outline_modulate = Color("#061a32")
	label.modulate = Color("#90f5ff")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3.UP * 3.0
	label.offset.y = 24
	label.no_depth_test = true
	label.render_priority = 8
	marker.add_child(label)

func tick(_dt: float) -> void:
	# One clock above the group. The first visible arrival expires first.
	var shown := false
	for i in range(_members.size() - 1, -1, -1):
		var u := _members[i]
		if not is_instance_valid(u):
			_members.remove_at(i)
		elif not active(u):
			break_phase(u)
	if GameState.headless: return
	for u: Unit in _members:
		var marker: Node3D = u.get_node("PhaseMarker")
		var label: Label3D = marker.get_node("Countdown")
		marker.position.y = 0.08 + 0.08 * sin(GameState.time * 4.0)
		label.visible = not shown and u.zone.active and world.cam.is_on_screen(u.position)
		if label.visible:
			shown = true
			label.text = "PHASE  %d s" % ceili(u.phase_until - GameState.time)
