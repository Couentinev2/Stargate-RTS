class_name EarthSectors
extends RefCounted
## Stargate Command's underground levels: the starting gate-room sector plus three sealed sectors
## behind blast doors. Everything outside the sectors is solid bedrock; inside, mineable rock walls.

const Covers := preload("res://scripts/world/sgc_covers.gd")
const BEDROCK_H: float = 7.0
# Independent of B/C/D. A formerly solid part of the mountain, with two
# corridors through the starter sector. North is negative Z.
const NORTH := Rect2(-40,-92,80,44)
const NORTH_CENTER := Vector3(0,0,-70)
const NORTH_DOORS := [Rect2(-40,-48.2,12,.4),Rect2(-20,-48.2,40,.4),Rect2(28,-48.2,12,.4)]
const NORTH_ROUTES := [Rect2(-28,-48,8,48),Rect2(20,-48,8,48)]
const WALL_AMOUNT: Dictionary = {"A": 110.0, "B": 140.0, "C": 170.0, "D": 200.0}

## region: area that holds floor + mineable walls. floor: open floor from the start.
## corridor: pre-cut tunnel from the gate-room floor through the door into the sector.
const SECTORS: Dictionary = {
	"A": {"region": Rect2(-48, -48, 96, 96), "floor": Rect2(-24, -24, 48, 48)},
	"B": {"name": "Sector B", "region": Rect2(56, -44, 40, 88), "floor": Rect2(64, -20, 24, 40),
		"corridor": Rect2(24, -4, 40, 8), "door": Vector3(52, 0, 0), "axis": "x",
		"age": 1, "cost": {"supplies": 0, "materials": 150, "naquadah": 0},
		"desc": "Storage level east of the gate room: new floor space and fresh rock to mine."},
	"C": {"name": "Sector C", "region": Rect2(-96, -44, 40, 88), "floor": Rect2(-88, -20, 24, 40),
		"corridor": Rect2(-64, -4, 40, 8), "door": Vector3(-52, 0, 0), "axis": "x",
		"age": 2, "cost": {"supplies": 100, "materials": 300, "naquadah": 0},
		"desc": "Deep west level: room for the infirmary and more workshops, with richer rock."},
	"D": {"name": "Sector D", "region": Rect2(-44, 56, 88, 40), "floor": Rect2(-20, 64, 40, 24),
		"corridor": Rect2(-4, 24, 8, 40), "door": Vector3(0, 0, 52), "axis": "z",
		"age": 3, "cost": {"supplies": 200, "materials": 500, "naquadah": 50},
		"desc": "The lowest level, sealed since the base was built. Largest floor and the richest rock."},
}
const DOOR_W: float = 8.0
const DOOR_T: float = 2.0
const OPEN_TIME: float = 4.5

static func _in(r: Rect2, x: float, z: float) -> bool:
	return x >= r.position.x and x <= r.end.x and z >= r.position.y and z <= r.end.y

static func is_open_space(x: float, z: float) -> bool:
	if z <= -48. and _in(NORTH,x,z) and GameState.flags.has("sgc_visit_v1"):
		return true
	for id: String in SECTORS:
		var s: Dictionary = SECTORS[id]
		if _in(s["region"], x, z) or (s.has("corridor") and _in(s["corridor"], x, z)):
			return true
	return false

static func height(x: float, z: float) -> float:
	return 0.0 if is_open_space(x, z) else BEDROCK_H

static func sector_at(x: float, z: float) -> String:
	for id: String in SECTORS:
		if _in(SECTORS[id]["region"], x, z):
			return id
	return ""

static func is_open(id: String) -> bool:
	return id == "A" or GameState.flags.has("sector_" + id)

## Why the sector can't be opened now ("" if it can, ignoring cost).
static func locked_reason(id: String) -> String:
	if is_open(id) or GameState.flags.has("sector_opening_" + id):
		return "Already open"
	var s: Dictionary = SECTORS[id]
	if GameState.age("tauri") < int(s["age"]):
		return "Requires Age %s" % GameState.AGE_ROMAN[int(s["age"])]
	return ""

## Rock walls on 4 m blocks over every sector region, except the floor and the corridors.
static func populate(z: PlanetZone) -> void:
	z.sealed_rects.clear()
	for id: String in SECTORS:
		var s: Dictionary = SECTORS[id]
		var r: Rect2 = s["region"]
		for bz: int in range(int(r.position.y) / 4, int(r.end.y) / 4):
			for bx: int in range(int(r.position.x) / 4, int(r.end.x) / 4):
				var cx: float = float(bx) * 4.0 + 2.0
				var cz: float = float(bz) * 4.0 + 2.0
				if id == "A" and GameState.flags.has("sgc_visit_v1") and absf(cx)<36. and cz > -28. and cz < 36.:
					continue
				if id=="A" and GameState.flags.has("sgc_visit_v1") and cz<0. and absf(cx)>20. and absf(cx)<28.:
					continue
				if _in(s["floor"], cx, cz) or _corridor_at(cx, cz):
					continue
				ZoneGen.add_resource(z, "materials", "wall", Vector3(cx, 0, cz), WALL_AMOUNT[id], true)
		if s.has("corridor"):
			# keep the corridors clear: no building may block a sector
			var cr: Rect2 = s["corridor"]
			var c0: Vector2i = z.cell_of(Vector3(cr.position.x - 2.0, 0, cr.position.y))
			var c1: Vector2i = z.cell_of(Vector3(cr.end.x + 2.0, 0, cr.end.y - 0.01))
			for cy: int in range(c0.y, c1.y + 1):
				for cx2: int in range(c0.x, c1.x + 1):
					z.nobuild[cy * z.n + cx2] = 1
		if id != "A":
			z.sealed_rects.append(r)
			_build_door(z, id)

static func _corridor_at(x: float, z: float) -> bool:
	for id: String in SECTORS:
		if SECTORS[id].has("corridor") and _in(SECTORS[id]["corridor"], x, z):
			return true
	return false

static func _door_dims(id: String) -> Vector2:
	return Vector2(DOOR_T, DOOR_W) if str(SECTORS[id]["axis"]) == "x" else Vector2(DOOR_W, DOOR_T)

static func _build_door(z: PlanetZone, id: String) -> void:
	var s: Dictionary = SECTORS[id]
	var p: Vector3 = s["door"]
	var dd: Vector2 = _door_dims(id)
	_set_solid(z, p, dd, true)
	if GameState.headless:
		return
	var root: Node3D = Node3D.new()
	root.name = "BlastDoor_" + id
	root.position = p
	if str(s["axis"]) == "x":
		root.rotation.y = PI * 0.5
	z.decor.add_child(root)
	preload("res://scripts/world/sgc_interior.gd").new().sector_door(root, id, DOOR_W)
	if not is_open(id):
		Covers.fit(z,id,s.floor)

static func _set_solid(z: PlanetZone, p: Vector3, dd: Vector2, on: bool) -> void:
	z.set_solid_rect(p, dd.x, dd.y, on)
	var c0: Vector2i = z.cell_of(p - Vector3(dd.x * 0.5 - 0.01, 0, dd.y * 0.5 - 0.01))
	var c1: Vector2i = z.cell_of(p + Vector3(dd.x * 0.5 - 0.01, 0, dd.y * 0.5 - 0.01))
	if z.astar.region.size.x == 0:
		return
	for y: int in range(c0.y, c1.y + 1):
		for x: int in range(c0.x, c1.x + 1):
			var i: int = y * z.n + x
			z.astar.set_point_solid(Vector2i(x, y), z.solid[i] != 0 or z.occ[i] != 0)

## Pay and start opening a sector. Returns "" or the reason it failed.
static func open_sector(world: Node, id: String, free: bool = false) -> String:
	var why: String = locked_reason(id)
	if why != "":
		return why
	var s: Dictionary = SECTORS[id]
	if not free and not GameState.spend("tauri", s["cost"]):
		return "Not enough resources (%s)" % DataDB.cost_text(s["cost"])
	GameState.flags["sector_opening_" + id] = true
	var z: PlanetZone = world.zones["earth"]
	var center: Vector2 = s["floor"].get_center()
	EventBus.alert.emit("Secteur %s · Cliquez pour voir l’ouverture du sas." % id, "info", "earth", Vector3(center.x, 0., center.y))
	if GameState.headless:
		_finish_open(z, id)
		return ""
	Audio.play("klaxon", "earth", s["door"], 1.0)
	var root: Node3D = z.decor.get_node_or_null("BlastDoor_" + id)
	if root == null:
		_finish_open(z, id)
		return ""
	var on_m: Material = Kit.mat("e_beacon_on", Color(1.0, 0.2, 0.05), 0.3, 0.0, Color(1.0, 0.15, 0.03), 6.0)
	for bm: MeshInstance3D in root.get_meta("beacons"):
		bm.material_override = on_m
	var tw: Tween = root.create_tween()
	tw.set_parallel(true)
	Covers.retract(z,id,1.2,OPEN_TIME)
	for l: Node in root.get_children():
		if l is OmniLight3D:
			var ol: OmniLight3D = l
			var lt: Tween = root.create_tween().set_loops(5)
			lt.tween_property(ol, "light_energy", 5.0, 0.35)
			lt.tween_property(ol, "light_energy", 0.4, 0.35)
	var leaves: Array = root.get_meta("leaves")
	for i: int in leaves.size():
		var leaf: Node3D = leaves[i]
		var sx: float = -1.0 if i == 0 else 1.0
		tw.tween_property(leaf, "position:x", sx * (DOOR_W * 0.75 + 0.3), OPEN_TIME).set_delay(1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Bind every delayed effect to the door. Changing saves mid-animation
	# must not let an old timer open the sector in a different campaign.
	tw.tween_callback(func() -> void:
		Audio.play("grind", "earth", s["door"], 1.0)
		Audio.play("blast_door", "earth", s["door"], 0.9)).set_delay(1.2)
	tw.tween_callback(func() -> void:
		Audio.play("klaxon", "earth", s["door"], 0.8)).set_delay(2.4)
	tw.tween_callback(func() -> void:
		_finish_open(z, id)
		Audio.play("thud", "earth", s["door"], 1.0)
		for bm2: MeshInstance3D in root.get_meta("beacons"):
			bm2.material_override = null).set_delay(OPEN_TIME + 1.2)
	return ""

## Loading a save: put an already-open sector back in its open state, with no alerts or animation.
static func restore_open(z: PlanetZone, id: String) -> void:
	var s: Dictionary = SECTORS[id]
	GameState.flags["sector_" + id] = true
	GameState.flags.erase("sector_opening_" + id)
	if not GameState.headless:
		Covers.remove(z,id)
	_set_solid(z, s["door"], _door_dims(id), false)
	z.sealed_rects.erase(s["region"])
	var root: Node3D = z.decor.get_node_or_null("BlastDoor_" + id) if z.decor != null else null
	if root != null and root.has_meta("leaves"):
		var leaves: Array = root.get_meta("leaves")
		for i: int in leaves.size():
			(leaves[i] as Node3D).position.x = (-1.0 if i == 0 else 1.0) * (DOOR_W * 0.75 + 0.3)

static func _finish_open(z: PlanetZone, id: String) -> void:
	var s: Dictionary = SECTORS[id]
	if not GameState.headless:
		Covers.remove(z,id)
	GameState.flags.erase("sector_opening_" + id)
	GameState.flags["sector_" + id] = true
	_set_solid(z, s["door"], _door_dims(id), false)
	z.sealed_rects.erase(s["region"])
	# light up the new level: reveal the corridor and the sector floor briefly
	var r: Rect2 = s["floor"]
	z.add_temp_reveal(Vector3(r.get_center().x, 0, r.get_center().y), maxf(r.size.x, r.size.y) * 0.7, 20.0)
	z.add_temp_reveal(s["door"], 14.0, 20.0)
	EventBus.alert.emit("Secteur %s ouvert · Vous pouvez y construire et creuser." % id, "info", "earth", s["door"])
	EventBus.sector_opened.emit(id)

## Number of free, unsealed floor cells (for tests and the economy screen).
static func buildable_cells(z: PlanetZone) -> int:
	var count: int = 0
	for y: int in z.n:
		for x: int in z.n:
			var i: int = y * z.n + x
			if z.solid[i] == 0 and z.occ[i] == 0 and z.nobuild[i] == 0 and not z.in_sealed(z.cell_center(Vector2i(x, y))):
				count += 1
	return count
