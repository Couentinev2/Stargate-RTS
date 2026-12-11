class_name Orbital
extends Node
## The orbital layer: capital ships (Prometheus, Ha'tak) in orbit or in hyperspace, bombardment,
## ring transport, fighter launch and docking, ship-to-ship battles, anti-orbit fire and repair.
## Pure logic lives here; each ship gets a big procedural model above the planet being viewed.

const HYPER_MIN: float = 30.0
const HYPER_MAX: float = 60.0
const BOMB_RADIUS: float = 12.0
const BOMB_DAMAGE: float = 340.0
const BOMB_WARN: float = 3.0
const BOMB_CD: float = 60.0
const RING_CD: float = 8.0
const RING_POP: int = 20
const RING_RADIUS: float = 10.0
const REPAIR: float = 14.0
const FIGHTER_REBUILD: float = 60.0
const SHIP_ALT: float = 72.0
const FIGHTER_CAPITAL_FACTOR: float = 0.15

var world: World
var ships: Array = []        # one Dictionary per capital ship
var bombs: Array = []        # pending strikes {s, z, pos, t, marker}
var _uid: int = 0
var _views: Dictionary = {}  # ship uid -> Node3D (only for ships over the viewed planet)
var _view_zone: String = ""
var _fx_t: float = 0.0

func setup(w: World) -> void:
	world = w
	EventBus.active_zone_changed.connect(func(_id: String) -> void: refresh_views())

# ------------------------------------------------------------------ queries

## Orbit id for a zone: Earth's orbit hangs over Area 51 (the SGC is too deep under the mountain).
static func orbit_of(zone_id: String) -> String:
	return "earth" if zone_id == "area51" else zone_id

## The ground a ship in this orbit can see, bombard and ring to.
func view_zone(loc: String) -> PlanetZone:
	if loc == "earth":
		return world.zones["area51"]
	return world.zones.get(loc, null)

func ships_of(faction: String) -> Array:
	return ships.filter(func(s: Dictionary) -> bool: return str(s["faction"]) == faction)

func ships_over(loc: String, faction: String = "") -> Array:
	return ships.filter(func(s: Dictionary) -> bool: return str(s["state"]) == "orbit" and str(s["loc"]) == loc and (faction == "" or str(s["faction"]) == faction))

func count_type(faction: String, type: String) -> int:
	var n: int = 0
	for s: Dictionary in ships:
		if str(s["faction"]) == faction and str(s["type"]) == type:
			n += 1
	return n

func ship_limit(type: String) -> int:
	var d: Dictionary = DataDB.units[type]
	if GameState.difficulty >= 2 and d.has("limit_hard"):
		return int(d["limit_hard"])
	return int(d.get("limit", 1))

func dps(s: Dictionary) -> float:
	return float(DataDB.units[str(s["type"])].get("dps", 30.0)) * (0.55 + 0.45 * float(s["hp"]) / float(s["max_hp"]))

func status_text(s: Dictionary) -> String:
	if str(s["state"]) == "hyper":
		return "Hyperspace to %s, %d s" % [str(DataDB.planets[str(s["dest"])]["name"]), int(ceil(float(s["eta"])))]
	return "Orbiting %s" % str(DataDB.planets[str(s["loc"])]["name"])

func troop_pop(s: Dictionary) -> int:
	var n: int = 0
	for u: Unit in s["troops"]:
		if is_instance_valid(u) and u.alive:
			n += u.pop
	return n

# ------------------------------------------------------------------ lifecycle

func spawn_ship(type: String, faction: String, loc: String) -> Dictionary:
	var d: Dictionary = DataDB.units[type]
	_uid += 1
	var s: Dictionary = {"uid": _uid, "type": type, "faction": faction, "name": str(d["name"]), "hp": float(d["hp"]), "max_hp": float(d["hp"]),
		"loc": loc, "state": "orbit", "dest": "", "eta": 0.0, "total": 0.0, "bomb_cd": 0.0, "ring_cd": 0.0,
		"fighters": int(d.get("free_gliders", 0)), "fighter_t": 0.0, "troops": [], "docked": [], "drift": randf() * TAU,
		"under_fire": 0.0, "pop": int(d["pop"])}
	ships.append(s)
	GameState.factions[faction]["pop"] = int(GameState.factions[faction]["pop"]) + int(d["pop"])
	EventBus.resources_changed.emit(faction)
	if faction == "tauri":
		EventBus.alert.emit("The %s is launched and holds orbit over %s." % [str(d["name"]), str(DataDB.planets[loc]["name"])], "discovery", orbit_zone_id(loc), Vector3.ZERO)
		Audio.play_ui("fanfare", 0.5)
	refresh_views()
	return s

func orbit_zone_id(loc: String) -> String:
	return orbit_zone_id_static(loc)

static func orbit_zone_id_static(loc: String) -> String:
	return "area51" if loc == "earth" else loc

func _destroy(s: Dictionary) -> void:
	ships.erase(s)
	var f: String = str(s["faction"])
	GameState.factions[f]["pop"] = int(GameState.factions[f]["pop"]) - int(s["pop"])
	GameState.stat_add(f, "lost")
	for u: Unit in s["troops"] + s["docked"]:
		if is_instance_valid(u) and u.alive:
			u.zone.units.append(u)
			u.die(null)
	var z: PlanetZone = view_zone(str(s["loc"]))
	var v: Node3D = _views.get(int(s["uid"]), null)
	if v != null and z != null and z.active and not GameState.headless:
		for i: int in 8:
			FX.explosion(z, v.global_position - z.global_position + Vector3(randf_range(-25, 25), randf_range(-6, 6), randf_range(-25, 25)), 6.0)
		Audio.play("explosion", z.id, v.position, 1.0)
	if f == "tauri":
		EventBus.alert.emit("The %s has been destroyed!" % str(s["name"]), "danger", orbit_zone_id(str(s["loc"])), Vector3.ZERO)
	else:
		EventBus.alert.emit("The %s breaks apart in orbit!" % str(s["name"]), "discovery", orbit_zone_id(str(s["loc"])), Vector3.ZERO)
		if str(s["type"]) == "hatak" and z != null:
			# a hyperdrive core survives the fall
			world.spawn_artifact("hyperdrive_core", z, z.nearest_free_pos(z.gate_pos + Vector3(randf_range(-30, 30), 0, randf_range(10, 40))), {}, true)
	refresh_views()

# ------------------------------------------------------------------ orders

func hyperspace(s: Dictionary, dest: String) -> String:
	if str(s["state"]) != "orbit":
		return "Already in hyperspace"
	if dest == str(s["loc"]):
		return "Already in orbit there"
	if not DataDB.planets.has(dest) or GameState.is_sub(dest):
		return "No such world"
	if str(s["faction"]) == "tauri" and GameState.stage(dest) < GameState.STAGE_KNOWN:
		return "We have no coordinates for that world"
	var a: Array = DataDB.planets[str(s["loc"])]["map_pos"]
	var b: Array = DataDB.planets[dest]["map_pos"]
	var dist: float = Vector2(float(a[0]), float(a[1])).distance_to(Vector2(float(b[0]), float(b[1])))
	var t: float = clampf(HYPER_MIN + dist * 45.0, HYPER_MIN, HYPER_MAX)
	_window_fx(s)
	s["state"] = "hyper"
	s["dest"] = dest
	s["eta"] = t
	s["total"] = t
	refresh_views()
	return ""

func bombard(s: Dictionary, pos: Vector3) -> String:
	if str(s["state"]) != "orbit":
		return "Not in orbit"
	if float(s["bomb_cd"]) > 0.0:
		return "Weapons recharging (%d s)" % int(ceil(float(s["bomb_cd"])))
	var z: PlanetZone = view_zone(str(s["loc"]))
	if z == null:
		return "Nothing below"
	pos = z.snap(z.clamp_pos(pos, 6.0))
	var marker: Node3D = null
	if z.active and not GameState.headless:
		marker = Node3D.new()
		marker.position = Vector3(pos.x, 0, pos.z)
		z.fx_root.add_child(marker)
		var col: Color = Color(1.0, 0.7, 0.15) if str(s["faction"]) == "goauld" else Color(0.3, 0.7, 1.0)
		marker.add_child(ground_ring(BOMB_RADIUS, Kit.unshaded("fx_bomb_ring_%s" % str(s["faction"]), col, 2.5)))
		fit_ring(marker.get_child(0) as Node3D, z, pos)
		Kit.cyl(marker, 0.6, 0.05, Vector3(0, pos.y + 0.2, 0), Kit.unshaded("fx_bomb_dot_%s" % str(s["faction"]), col, 3.0), 10)
	bombs.append({"s": s, "z": z, "pos": pos, "t": BOMB_WARN, "marker": marker})
	s["bomb_cd"] = BOMB_CD
	var enemy: String = "tauri" if str(s["faction"]) == "goauld" else "goauld"
	if enemy == "tauri" and _has_presence(z, "tauri"):
		EventBus.alert.emit("Orbital bombardment incoming on %s! Clear the marked area!" % str(z.def["name"]), "danger", z.id, pos)
	return ""

func _detonate(b: Dictionary) -> void:
	var s: Dictionary = b["s"]
	var z: PlanetZone = b["z"]
	var pos: Vector3 = b["pos"]
	if b["marker"] != null and is_instance_valid(b["marker"]):
		(b["marker"] as Node3D).queue_free()
	var f: String = str(s["faction"])
	var victims: Array = []
	for u: Unit in z.units:
		if u.alive and u.faction != f and not u.flying:
			victims.append(u)
	for bl: Building in z.buildings:
		if bl.alive and bl.faction != f and bl.faction != "neutral":
			victims.append(bl)
	for e: Entity in victims:
		var d: float = maxf(0.0, Vector2(e.position.x - pos.x, e.position.z - pos.z).length() - e.radius)
		if d <= BOMB_RADIUS:
			e.take_damage(BOMB_DAMAGE * (1.0 - 0.6 * d / BOMB_RADIUS), null)
	if z.active and not GameState.headless:
		var v: Node3D = _views.get(int(s["uid"]), null)
		var from: Vector3 = (v.global_position - z.global_position) if v != null else pos + Vector3(0, SHIP_ALT, -40)
		for i: int in 6:
			var hit: Vector3 = z.snap(pos + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * BOMB_RADIUS * 0.7)
			FX.shot(z, "glider" if f == "goauld" else "missile", from + Vector3(randf_range(-8, 8), -4, randf_range(-8, 8)), hit + Vector3(0, 0.5, 0), 0.5 + float(i) * 0.08)
		for i: int in 5:
			var p2: Vector3 = z.snap(pos + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * BOMB_RADIUS * 0.6)
			FX.explosion(z, p2 + Vector3(0, 0.6, 0), randf_range(2.5, 4.0))
		FX.explosion(z, pos + Vector3(0, 1.0, 0), 5.5)
		world.cam.shake(0.8, 1.0)
	Audio.play("explosion", z.id, pos, 1.0)

## Ring infantry down from the ship to `pos`.
func ring_down(s: Dictionary, pos: Vector3) -> String:
	if str(s["state"]) != "orbit":
		return "Not in orbit"
	if (s["troops"] as Array).is_empty():
		return "No troops aboard"
	if float(s["ring_cd"]) > 0.0:
		return "Rings cycling (%d s)" % int(ceil(float(s["ring_cd"])))
	var z: PlanetZone = view_zone(str(s["loc"]))
	pos = z.clamp_pos(pos, 6.0)
	var i: int = 0
	for u: Unit in s["troops"]:
		if not is_instance_valid(u) or not u.alive:
			continue
		var a: float = TAU * float(i) / 7.0 + float(i / 7) * 0.4
		var r: float = 1.6 + float(i / 7) * 2.2
		var p: Vector3 = pos + Vector3(cos(a) * r, 0, sin(a) * r)
		world.relocate(u, z, p)
		u.arrived(z, p)
		i += 1
	s["troops"] = []
	s["ring_cd"] = RING_CD
	_ring_fx(z, pos)
	return ""

## Ring infantry up from a 10 m circle (up to 20 pop aboard).
func ring_up(s: Dictionary, pos: Vector3) -> String:
	if str(s["state"]) != "orbit":
		return "Not in orbit"
	if float(s["ring_cd"]) > 0.0:
		return "Rings cycling (%d s)" % int(ceil(float(s["ring_cd"])))
	var z: PlanetZone = view_zone(str(s["loc"]))
	var pop: int = troop_pop(s)
	var n: int = 0
	for u: Unit in z.units_near(pos, RING_RADIUS):
		if u.faction != str(s["faction"]) or u.flying or not u.alive or u.in_transit or u.is_guard or u.carrying != null:
			continue
		if pop + u.pop > RING_POP:
			continue
		pop += u.pop
		u.set_selected(false)
		u.zone.units.erase(u)
		u.in_transit = true
		u.visible = false
		u.path = PackedVector3Array()
		(s["troops"] as Array).append(u)
		n += 1
	if n == 0:
		return "No infantry inside the ring circle" if pop < RING_POP else "Ship is full (20 pop)"
	s["ring_cd"] = RING_CD
	_ring_fx(z, pos)
	return ""

## Prometheus: launch docked X-302s. Ha'tak: launch its free Death Gliders.
func launch_fighters(s: Dictionary) -> String:
	if str(s["state"]) != "orbit":
		return "Not in orbit"
	var z: PlanetZone = view_zone(str(s["loc"]))
	var base: Vector3 = _ship_ground_pos(s, z)
	if str(s["faction"]) == "goauld":
		var n: int = int(s["fighters"])
		if n <= 0:
			return "No gliders ready"
		for i: int in n:
			var g: Unit = world.spawn_unit("glider", "goauld", z, base + Vector3(float(i) * 4.0 - 6.0, 0, 6.0))
			GameState.factions["goauld"]["pop"] = int(GameState.factions["goauld"]["pop"]) - g.pop
			g.pop = 0
			g.is_guard = false
			g.set_meta("from_hatak", true)
		s["fighters"] = 0
		s["fighter_t"] = 0.0
		return ""
	var docked: Array = s["docked"]
	if docked.is_empty():
		return "No X-302s aboard"
	var k: int = 0
	for u: Unit in docked:
		if is_instance_valid(u) and u.alive:
			world.relocate(u, z, base + Vector3(float(k) * 4.0 - 10.0, 0, 6.0))
			u.arrived(z, base + Vector3(float(k) * 4.0 - 10.0, 0, 14.0))
			k += 1
	s["docked"] = []
	return ""

## X-302s in the ship's orbit fly up into its hangar bay (6 at most).
func dock(s: Dictionary, us: Array) -> String:
	if str(s["state"]) != "orbit":
		return "Not in orbit"
	var cap: int = int(DataDB.units[str(s["type"])].get("carry_fighters", 0))
	var z: PlanetZone = view_zone(str(s["loc"]))
	var n: int = 0
	for u: Unit in us:
		if not is_instance_valid(u) or not u.alive or u.type_id != "x302" or u.zone != z or u.in_transit:
			continue
		if (s["docked"] as Array).size() >= cap:
			break
		u.set_selected(false)
		z.units.erase(u)
		u.in_transit = true
		u.visible = false
		(s["docked"] as Array).append(u)
		n += 1
	if n == 0:
		return "No X-302s here to dock" if (s["docked"] as Array).size() < cap else "Hangar bay full (%d)" % cap
	return ""

# ------------------------------------------------------------------ simulation

func tick(dt: float) -> void:
	for b: Dictionary in bombs.duplicate():
		b["t"] = float(b["t"]) - dt
		if float(b["t"]) <= 0.0:
			bombs.erase(b)
			_detonate(b)
	for s: Dictionary in ships.duplicate():
		if not ships.has(s):
			continue
		s["bomb_cd"] = maxf(0.0, float(s["bomb_cd"]) - dt)
		s["ring_cd"] = maxf(0.0, float(s["ring_cd"]) - dt)
		s["under_fire"] = maxf(0.0, float(s["under_fire"]) - dt)
		if str(s["state"]) == "hyper":
			s["eta"] = float(s["eta"]) - dt
			if float(s["eta"]) <= 0.0:
				_arrive(s)
			continue
		var dmg: float = incoming_dps(s)
		if dmg > 0.0:
			s["hp"] = float(s["hp"]) - dmg * dt
			s["under_fire"] = 2.0
			if float(s["hp"]) <= 0.0:
				_destroy(s)
				continue
		elif _can_repair(s):
			s["hp"] = minf(float(s["max_hp"]), float(s["hp"]) + REPAIR * dt)
		if str(s["faction"]) == "goauld" and int(s["fighters"]) < int(DataDB.units[str(s["type"])].get("free_gliders", 0)):
			s["fighter_t"] = float(s["fighter_t"]) + dt
			if float(s["fighter_t"]) >= FIGHTER_REBUILD:
				s["fighter_t"] = 0.0
				s["fighters"] = int(s["fighters"]) + 1
	_fx_t += dt
	if _fx_t >= 0.25:
		_fx_t = 0.0
		_battle_fx()

## Damage per second a ship in orbit is taking: enemy capital ships, fighters in the sky, anti-orbit guns.
func incoming_dps(s: Dictionary) -> float:
	var f: String = str(s["faction"])
	var dmg: float = 0.0
	for e: Dictionary in ships_over(str(s["loc"])):
		if str(e["faction"]) != f:
			dmg += dps(e)
	var z: PlanetZone = view_zone(str(s["loc"]))
	if z == null:
		return dmg
	for u: Unit in z.units:
		if u.alive and u.flying and u.faction != f and not u.in_transit and u.dmg > 0.0:
			dmg += u.dmg / maxf(0.2, u.cooldown) * FIGHTER_CAPITAL_FACTOR * float(u.def.get("vs_capital", 1.0))
	for b: Building in z.buildings:
		if b.alive and b.built and b.faction != f and b.def.has("anti_orbit"):
			dmg += float(b.def["anti_orbit"])
	return dmg

func _can_repair(s: Dictionary) -> bool:
	var loc: String = str(s["loc"])
	var f: String = str(s["faction"])
	if f == "tauri":
		return loc == "earth" or GameState.owner_of(loc) == "tauri" or GameState.owner_of(loc) == "allied"
	return loc == "chulak" or GameState.owner_of(loc) == "goauld"

func _has_presence(z: PlanetZone, f: String) -> bool:
	return z.count_units(f) > 0 or z.buildings.any(func(b: Building) -> bool: return b.alive and b.faction == f)

func _arrive(s: Dictionary) -> void:
	s["state"] = "orbit"
	s["loc"] = str(s["dest"])
	s["dest"] = ""
	var loc: String = str(s["loc"])
	var z: PlanetZone = view_zone(loc)
	refresh_views()
	_window_fx(s)
	var pname: String = str(DataDB.planets[loc]["name"])
	if str(s["faction"]) == "goauld":
		if loc == "earth":
			EventBus.alert.emit("Goa'uld mothership in Earth orbit! Area 51 is exposed.", "danger", "area51", Vector3.ZERO)
		elif z != null and _has_presence(z, "tauri"):
			EventBus.alert.emit("A %s drops out of hyperspace over %s!" % [str(s["name"]), pname], "danger", z.id, Vector3.ZERO)
	else:
		if GameState.stage(loc) < GameState.STAGE_SCOUTED:
			GameState.discover(loc, GameState.STAGE_SCOUTED, "the %s's sensors" % str(s["name"]))
		EventBus.alert.emit("The %s is in orbit over %s." % [str(s["name"]), pname], "info", orbit_zone_id(loc), Vector3.ZERO)

# ------------------------------------------------------------------ visuals

## A thin ring of short segments that follows the ground (a flat torus would sink into dunes).
static func ground_ring(r: float, m: Material) -> Node3D:
	var n: Node3D = Node3D.new()
	var segs: int = 40
	var seg_len: float = TAU * r / float(segs) * 1.08
	for i: int in segs:
		var a: float = TAU * (float(i) + 0.5) / float(segs)
		var b: MeshInstance3D = Kit.box(n, Vector3(seg_len, 0.12, 0.35), Vector3(cos(a) * r, 0, sin(a) * r), m, Vector3(0, -rad_to_deg(a) + 90.0, 0))
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta("r", r)
	return n

## Put each segment of a ground ring on the terrain around `center` (ring's parent sits at center).
static func fit_ring(n: Node3D, z: PlanetZone, center: Vector3) -> void:
	var base_y: float = n.get_parent().position.y if n.get_parent() is Node3D else 0.0
	for c: Node in n.get_children():
		var b: Node3D = c as Node3D
		var wx: float = center.x + b.position.x
		var wz: float = center.z + b.position.z
		b.position.y = z.height_at(wx, wz) + 0.25 - base_y

func refresh_views() -> void:
	for k: int in _views.keys():
		var v: Node3D = _views[k]
		if is_instance_valid(v):
			v.queue_free()
	_views.clear()
	if GameState.headless or world.active_zone == null:
		return
	var z: PlanetZone = world.active_zone
	if z.id == "earth":
		return   # nothing to see from inside the mountain
	var loc: String = orbit_of(z.id)
	var i: int = 0
	for s: Dictionary in ships_over(loc):
		var v2: Node3D = ShipModels.build(str(s["type"]))
		for mi: Node in v2.find_children("*", "GeometryInstance3D", true, false):
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		v2.name = "Ship_%d" % int(s["uid"])
		z.fx_root.add_child(v2)
		v2.position = _anchor(z, i)
		v2.set_meta("index", i)
		v2.set_meta("phase", float(s["drift"]))
		_views[int(s["uid"])] = v2
		i += 1

## Where ship number `i` hangs in the sky: on a camera ray near the top of the screen, well above the ground.
func _anchor(z: PlanetZone, i: int) -> Vector3:
	var c: RtsCamera = world.cam
	if c == null or c.camera == null or not c.camera.is_inside_tree():
		return Vector3(0, SHIP_ALT, -z.half * 0.35)
	var vp: Vector2 = c.camera.get_viewport().get_visible_rect().size
	var sp: Vector2 = Vector2(vp.x * (0.5 + (0.0 if i == 0 else (0.33 if i % 2 == 1 else -0.33))), vp.y * 0.16)
	var org: Vector3 = c.camera.project_ray_origin(sp) - z.global_position
	var dir: Vector3 = c.camera.project_ray_normal(sp)
	var t_ground: float = org.y / maxf(0.05, -dir.y)
	return org + dir * minf(c.dist * 0.6 + 10.0, t_ground * 0.5)

func _ship_ground_pos(s: Dictionary, z: PlanetZone) -> Vector3:
	var v: Node3D = _views.get(int(s["uid"]), null)
	if v != null:
		return z.snap(Vector3(v.position.x, 0, v.position.z + 20.0))
	return z.snap(world.cam.focus + Vector3(0, 0, -10.0))

func _process(delta: float) -> void:
	if GameState.headless:
		return
	var t: float = float(Time.get_ticks_msec()) * 0.001
	for k: int in _views:
		var v: Node3D = _views[k]
		if not is_instance_valid(v):
			continue
		var ph: float = float(v.get_meta("phase"))
		var idx: int = int(v.get_meta("index"))
		# capital ships hang in the sky at the top of the view, so they stay visible while the camera moves
		var c: RtsCamera = world.cam
		var fwd: Vector3 = Vector3(-sin(c.yaw), 0, -cos(c.yaw))
		var a: Vector3 = _anchor(world.active_zone, idx)
		a += Vector3(sin(t * 0.05 + ph) * 1.0, sin(t * 0.25 + ph) * 0.4, cos(t * 0.04 + ph) * 0.7)
		v.scale = Vector3.ONE * (0.05 + c.dist * 0.0021)
		if not v.has_meta("placed"):
			v.set_meta("placed", true)
			v.position = a
		v.position = v.position.lerp(a, 1.0 - exp(-delta * 0.8))
		v.rotation.y = atan2(fwd.x, fwd.z) + PI * 0.5 + sin(t * 0.02 + ph) * 0.12
		v.rotation.z = sin(t * 0.18 + ph) * 0.01


## Beams and missiles between enemy capital ships over the viewed planet.
func _battle_fx() -> void:
	if GameState.headless or world.active_zone == null:
		return
	var z: PlanetZone = world.active_zone
	var loc: String = orbit_of(z.id)
	if z.id == "earth":
		return
	var here: Array = ships_over(loc)
	for s: Dictionary in here:
		for e: Dictionary in here:
			if str(e["faction"]) == str(s["faction"]) or randf() > 0.5:
				continue
			var a: Node3D = _views.get(int(s["uid"]), null)
			var b: Node3D = _views.get(int(e["uid"]), null)
			if a == null or b == null:
				continue
			var from: Vector3 = a.position + Vector3(randf_range(-12, 12), randf_range(-3, 3), randf_range(-12, 12))
			var to: Vector3 = b.position + Vector3(randf_range(-15, 15), randf_range(-4, 4), randf_range(-15, 15))
			FX.shot(z, "glider" if str(s["faction"]) == "goauld" else "missile", from, to, 0.6)
			if randf() < 0.3:
				Audio.play_ui("capital_beam" if str(s["faction"]) == "goauld" else "x302", 0.25)
			if randf() < 0.35:
				FX.spark(z, to, Color(1.0, 0.7, 0.3), 3.0)

func _window_fx(s: Dictionary) -> void:
	if GameState.headless or world.active_zone == null:
		return
	var z: PlanetZone = view_zone(str(s["loc"]) if str(s["state"]) == "orbit" else str(s["dest"]))
	if z == null or not z.active:
		return
	var col: Color = Color(1.0, 0.45, 0.15) if str(s["faction"]) == "goauld" else Color(0.6, 0.85, 1.0)
	var p: Vector3 = _anchor(z, 0)
	var win: MeshInstance3D = Kit.torus(z.fx_root, 15.0, 18.0, p, Kit.unshaded("fx_hyper_%s" % str(s["faction"]), col, 3.5, true), Vector3(90, 0, 0), 40)
	win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	win.scale = Vector3(0.1, 0.1, 0.1)
	var core: MeshInstance3D = Kit.sphere(win, 15.5, Vector3.ZERO, Kit.unshaded("fx_hyper_core_%s" % str(s["faction"]), Color(col.r * 0.25, col.g * 0.35, col.b * 0.6, 0.55), 0.8, true), Vector3(1, 0.08, 1))
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw: Tween = win.create_tween()
	tw.tween_property(win, "scale", Vector3.ONE * (0.12 + world.cam.dist * 0.0032), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(1.4)
	tw.tween_property(win, "scale", Vector3(0.01, 0.01, 0.01), 0.5).set_ease(Tween.EASE_IN)
	tw.tween_callback(win.queue_free)
	Audio.play("hyperspace", z.id, p, 0.7)
	Audio.play_ui("hyperspace_rec", 0.45)

func _ring_fx(z: PlanetZone, pos: Vector3) -> void:
	if GameState.headless or not z.active:
		return
	var gold: Material = Kit.mat("fx_ring_gold", Color(0.95, 0.72, 0.25), 0.25, 1.0, Color(1.0, 0.8, 0.4), 0.6)
	var light: Material = Kit.unshaded("fx_ring_light", Color(1.0, 0.95, 0.8), 2.5, true)
	var g: Vector3 = z.snap(pos)
	for i: int in 5:
		var r: MeshInstance3D = Kit.torus(z.fx_root, 2.6, 3.1, g + Vector3(0, 30.0 + float(i) * 2.0, 0), gold, Vector3.ZERO, 32)
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tw: Tween = r.create_tween()
		tw.tween_property(r, "position:y", g.y + 0.4 + float(i) * 0.7, 0.35 + float(i) * 0.07).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_interval(1.0)
		tw.tween_property(r, "position:y", g.y + 30.0, 0.45).set_ease(Tween.EASE_IN)
		tw.tween_callback(r.queue_free)
	var col: MeshInstance3D = Kit.cyl(z.fx_root, 2.5, 4.5, g + Vector3(0, 2.4, 0), light, 20)
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	col.scale = Vector3(1, 0.05, 1)
	var tw2: Tween = col.create_tween()
	tw2.tween_interval(0.7)
	tw2.tween_property(col, "scale", Vector3(1, 1, 1), 0.12)
	tw2.tween_property(col, "scale", Vector3(0.05, 1, 0.05), 0.35)
	tw2.tween_callback(col.queue_free)
	var lt: OmniLight3D = Kit.omni(z.fx_root, g + Vector3(0, 2, 0), Color(1.0, 0.9, 0.7), 6.0, 14.0)
	var tw3: Tween = lt.create_tween()
	tw3.tween_interval(0.8)
	tw3.tween_property(lt, "light_energy", 0.0, 0.5)
	tw3.tween_callback(lt.queue_free)
	Audio.play("rings", z.id, g, 0.8)
