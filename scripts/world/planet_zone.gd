class_name PlanetZone
extends Node3D
## One planet: terrain, navigation grid, fog of war, entities and its Stargate.

const CELL: float = 2.0
const FOG_CELL: float = 4.0
const HASH_CELL: float = 8.0

var id: String = ""
var def: Dictionary = {}
var biome: String = ""
var size: float = 300.0
var half: float = 150.0
var n: int = 150
var heights: PackedFloat32Array = PackedFloat32Array()
var solid: PackedByteArray = PackedByteArray()      # terrain / decor blocking
var occ: PackedByteArray = PackedByteArray()        # buildings & resource nodes
const ROAD := 2
var nobuild: PackedByteArray = PackedByteArray()    # walkable but not buildable (gate plaza, roads)
var astar: AStarGrid2D = AStarGrid2D.new()
var water_level: float = -999.0
var flats: Array = []

var units: Array = []
var buildings: Array = []
var resources: Array = []
var gate: Node3D = null
var gate_pos: Vector3 = Vector3.ZERO
var gate_dir: Vector3 = Vector3(0, 0, 1)
var poi: Dictionary = {}
var sealed_rects: Array = []
var artifacts: Array = []      # Artifact nodes on this planet (on the ground or carried)   # Earth sectors still behind blast doors
var env_preset: Dictionary = {}
var decor: Node3D
var ent_root: Node3D
var fx_root: Node3D
var terrain_mi: MeshInstance3D

var fog_n: int = 75
var fog_vis: PackedByteArray = PackedByteArray()
var fog_exp: PackedByteArray = PackedByteArray()
var fog_img: Image
var fog_tex: ImageTexture
var reveal_all: bool = false
var temp_reveals: Array = []  # [pos, radius, time_left]

var hits: Array = []           # [time_left, attacker, attacker_faction, target, amount, splash, mods, base]
var _hash: Dictionary = {}
var _hash_t: float = 0.0
var _fog_t: float = 0.0
var active: bool = false
var combat_timer: float = 0.0   # >0 while fighting happens here
var last_attack_pos: Vector3 = Vector3.ZERO

func setup(zone_id: String, index: int) -> void:
	id = zone_id
	name = "Zone_" + zone_id
	def = DataDB.planets[zone_id]
	biome = str(def["biome"])
	size = float(def["size"])
	half = size * 0.5
	n = int(size / CELL)
	position = Vector3(float(index) * 5000.0, 0, 0)
	heights.resize((n + 1) * (n + 1))
	solid.resize(n * n)
	occ.resize(n * n)
	nobuild.resize(n * n)
	fog_n = int(ceil(size / FOG_CELL))
	fog_vis.resize(fog_n * fog_n)
	fog_exp.resize(fog_n * fog_n)
	decor = Node3D.new(); decor.name = "Decor"; add_child(decor)
	ent_root = Node3D.new(); ent_root.name = "Entities"; add_child(ent_root)
	fx_root = Node3D.new(); fx_root.name = "FX"; add_child(fx_root)
	ZoneGen.generate(self)
	_build_astar()
	if GameState.is_sub(id):
		fog_exp.fill(1)   # home soil: the base layout is known, units still need sight
	fog_img = Image.create(fog_n, fog_n, false, Image.FORMAT_RG8)
	fog_img.fill(Color(0, 0, 0))
	fog_tex = ImageTexture.create_from_image(fog_img)
	visible = false

# ---------------------------------------------------------------- terrain helpers

func height_at(x: float, z: float) -> float:
	var fx: float = clampf((x + half) / CELL, 0.0, float(n) - 0.001)
	var fz: float = clampf((z + half) / CELL, 0.0, float(n) - 0.001)
	var ix: int = int(fx)
	var iz: int = int(fz)
	var tx: float = fx - float(ix)
	var tz: float = fz - float(iz)
	var w: int = n + 1
	var h00: float = heights[iz * w + ix]
	var h10: float = heights[iz * w + ix + 1]
	var h01: float = heights[(iz + 1) * w + ix]
	var h11: float = heights[(iz + 1) * w + ix + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)

func ground(x: float, z: float) -> Vector3:
	return Vector3(x, height_at(x, z), z)

func snap(p: Vector3) -> Vector3:
	return Vector3(p.x, height_at(p.x, p.z), p.z)

func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(clampi(int(floor((p.x + half) / CELL)), 0, n - 1), clampi(int(floor((p.z + half) / CELL)), 0, n - 1))

func cell_center(c: Vector2i) -> Vector3:
	var x: float = (float(c.x) + 0.5) * CELL - half
	var z: float = (float(c.y) + 0.5) * CELL - half
	return Vector3(x, height_at(x, z), z)

func in_bounds(p: Vector3, margin: float = 2.0) -> bool:
	return absf(p.x) < half - margin and absf(p.z) < half - margin

func clamp_pos(p: Vector3, margin: float = 3.0) -> Vector3:
	return Vector3(clampf(p.x, -half + margin, half - margin), p.y, clampf(p.z, -half + margin, half - margin))

func in_sealed(p: Vector3) -> bool:
	for r: Rect2 in sealed_rects:
		if r.has_point(Vector2(p.x, p.z)):
			return true
	return false

func cell_blocked(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= n or c.y >= n:
		return true
	var i: int = c.y * n + c.x
	return solid[i] != 0 or occ[i] != 0

func pos_blocked(p: Vector3) -> bool:
	return cell_blocked(cell_of(p))

func _build_astar() -> void:
	astar.region = Rect2i(0, 0, n, n)
	astar.cell_size = Vector2(CELL, CELL)
	astar.offset = Vector2(-half + CELL * 0.5, -half + CELL * 0.5)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	for y: int in n:
		for x: int in n:
			var i: int = y * n + x
			if solid[i] != 0 or occ[i] != 0:
				astar.set_point_solid(Vector2i(x, y), true)
	# make the kawoosh zone unattractive for through-traffic
	for c: Vector2i in kawoosh_cells():
		if not astar.is_point_solid(c):
			astar.set_point_weight_scale(c, 6.0)

func set_solid_rect(center: Vector3, w: float, d: float, on: bool = true) -> void:
	var c0: Vector2i = cell_of(center - Vector3(w * 0.5 - 0.01, 0, d * 0.5 - 0.01))
	var c1: Vector2i = cell_of(center + Vector3(w * 0.5 - 0.01, 0, d * 0.5 - 0.01))
	for y: int in range(c0.y, c1.y + 1):
		for x: int in range(c0.x, c1.x + 1):
			solid[y * n + x] = 1 if on else 0

func set_nobuild_disc(center: Vector3, r: float) -> void:
	var c0: Vector2i = cell_of(center - Vector3(r, 0, r))
	var c1: Vector2i = cell_of(center + Vector3(r, 0, r))
	for y: int in range(c0.y, c1.y + 1):
		for x: int in range(c0.x, c1.x + 1):
			if cell_center(Vector2i(x, y)).distance_to(snap(center)) <= r + 1.0:
				nobuild[y * n + x] = 1

## Keep painted roads clear without altering the navigation grid, the placement
## of mineral veins or the scripted initial layouts of neutral and enemy bases.
func reserve_roads(roads: Array) -> void:
	for segment: Array in roads:
		var a: Vector3=segment[0]
		var b: Vector3=segment[1]
		var radius:=float(segment[2])+CELL*.4
		var lo:=cell_of(a.min(b)-Vector3.ONE*radius)
		var hi:=cell_of(a.max(b)+Vector3.ONE*radius)
		var start:=Vector2(a.x,a.z)
		var end:=Vector2(b.x,b.z)
		for y in range(lo.y,hi.y+1):
			for x in range(lo.x,hi.x+1):
				var index:=y*n+x
				if nobuild[index]!=0: continue
				var p:=(Vector2(x,y)+Vector2(.5,.5))*CELL-Vector2.ONE*half
				if Geometry2D.get_closest_point_to_segment(p,start,end).distance_squared_to(p)<radius*radius:
					nobuild[index]=ROAD

## Mark / unmark cells occupied by a building or resource node, updating the pathfinder.
func set_occ(cells: Array, on: bool) -> void:
	for c: Vector2i in cells:
		if c.x < 0 or c.y < 0 or c.x >= n or c.y >= n:
			continue
		var i: int = c.y * n + c.x
		occ[i] = 1 if on else 0
		astar.set_point_solid(c, on or solid[i] != 0)

func set_occ_raw(cells: Array, on: bool) -> void:
	for c: Vector2i in cells:
		if c.x >= 0 and c.y >= 0 and c.x < n and c.y < n:
			occ[c.y * n + c.x] = 1 if on else 0

func on_wall_removed(_node: Node3D) -> void:
	pass

func footprint(cell: Vector2i, sz: Vector2i) -> Array:
	var out: Array = []
	var x0: int = cell.x - sz.x / 2
	var y0: int = cell.y - sz.y / 2
	for y: int in sz.y:
		for x: int in sz.x:
			out.append(Vector2i(x0 + x, y0 + y))
	return out

func footprint_center(cell: Vector2i, sz: Vector2i) -> Vector3:
	var x0: int = cell.x - sz.x / 2
	var y0: int = cell.y - sz.y / 2
	var x: float = (float(x0) + float(sz.x) * 0.5) * CELL - half
	var z: float = (float(y0) + float(sz.y) * 0.5) * CELL - half
	return Vector3(x, height_at(x, z), z)

func kawoosh_cells() -> Array:
	var out: Array = []
	if gate_pos == Vector3.ZERO and id != "earth" and gate == null:
		return out
	for i: int in range(0, 5):
		for j: int in range(-2, 3):
			var p: Vector3 = gate_pos + gate_dir * (float(i) * CELL + 1.0) + Vector3(gate_dir.z, 0, -gate_dir.x) * float(j) * CELL
			out.append(cell_of(p))
	return out

func in_kawoosh_zone(p: Vector3) -> bool:
	var rel: Vector3 = p - gate_pos
	var fwd: float = rel.x * gate_dir.x + rel.z * gate_dir.z
	var side: float = rel.x * gate_dir.z - rel.z * gate_dir.x
	return fwd > -1.0 and fwd < 8.0 and absf(side) < 3.2

func can_place(bdef: Dictionary, cell: Vector2i, faction: String) -> String:
	return can_place_sized(bdef, cell, faction, Vector2i(int(bdef["size"][0]), int(bdef["size"][1])))

func area_explored(cell: Vector2i, sz: Vector2i) -> bool:
	for c: Vector2i in footprint(cell, sz):
		if not is_explored_at(cell_center(c)):
			return false
	return true

func can_place_sized(bdef: Dictionary, cell: Vector2i, faction: String, sz: Vector2i) -> String:
	if bdef.get("earth_only", false) and id != "earth":
		return "Can only be built on Earth"
	if bdef.get("offworld_only", false) and (id == "earth" or GameState.is_sub(id)):
		return "Can only be built offworld"
	if bdef.get("area51_only", false) and id != "area51":
		return "Can only be built at Area 51"
	if GameState.is_sanctuary(id):
		return "Its people will not allow any base here"
	if bdef.get("jaffa_world", false) and not GameState.is_liberated(id):
		return "Only on a liberated Jaffa world"
	if bdef.get("not_sgc", false) and id == "earth":
		return "Cannot be built inside the mountain"
	var hmin: float = 1e9
	var hmax: float = -1e9
	for c: Vector2i in footprint(cell, sz):
		if c.x < 1 or c.y < 1 or c.x >= n - 1 or c.y >= n - 1:
			return "Out of bounds"
		var i: int = c.y * n + c.x
		if nobuild[i]==ROAD and faction=="tauri":
			return "Road"
		if solid[i] != 0 or occ[i] != 0 or nobuild[i] == 1:
			return "Blocked"
		var h: float = cell_center(c).y
		hmin = minf(hmin, h)
		hmax = maxf(hmax, h)
	if hmax - hmin > 2.2:
		return "Ground too uneven"
	var center: Vector3 = footprint_center(cell, sz)
	if in_sealed(center):
		return "Sector sealed"
	if bdef.has("near_res"):
		var nr: Array = bdef["near_res"]
		if res_amount_near(center, str(nr[0]), float(nr[1])) <= 0.0:
			return "Must be built next to %s crystals" % str(nr[0]).capitalize()
	if bdef.has("near_gate") and center.distance_to(gate_pos) > float(bdef["near_gate"]):
		return "Must be within %d m of the Stargate" % int(bdef["near_gate"])
	if bdef.get("one_per_planet", false):
		for b: Node in buildings:
			if b.faction == faction and b.def.get("command", false) and b.alive:
				return "Only one command post per planet"
	# don't let player build on top of units of the enemy; fine otherwise
	return ""

# ---------------------------------------------------------------- pathfinding

func nearest_free_cell(c: Vector2i, max_r: int = 12) -> Vector2i:
	c = Vector2i(clampi(c.x, 0, n - 1), clampi(c.y, 0, n - 1))
	if not astar.is_point_solid(c):
		return c
	for r: int in range(1, max_r + 1):
		var best: Vector2i = Vector2i(-1, -1)
		var best_d: float = 1e9
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var cc: Vector2i = c + Vector2i(dx, dy)
				if cc.x < 0 or cc.y < 0 or cc.x >= n or cc.y >= n:
					continue
				if not astar.is_point_solid(cc):
					var d: float = float(dx * dx + dy * dy)
					if d < best_d:
						best_d = d
						best = cc
		if best.x >= 0:
			return best
	return c

func nearest_free_pos(p: Vector3) -> Vector3:
	var c: Vector2i = cell_of(p)
	if not astar.is_point_solid(c):
		return snap(p)
	return cell_center(nearest_free_cell(c))

func line_clear(a: Vector3, b: Vector3) -> bool:
	var d: float = Vector2(b.x - a.x, b.z - a.z).length()
	var steps: int = int(d / (CELL * 0.5)) + 1
	for i: int in range(1, steps):
		var p: Vector3 = a.lerp(b, float(i) / float(steps))
		if astar.is_point_solid(cell_of(p)):
			return false
	return true

## Returns waypoints (zone-local, y unused) from a to b; ends as close to b as possible.
func find_path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	b = clamp_pos(b)
	var ca: Vector2i = nearest_free_cell(cell_of(a), 6)
	var cb_raw: Vector2i = cell_of(b)
	var cb: Vector2i = nearest_free_cell(cb_raw, 14)
	var exact_end: bool = cb == cb_raw
	if ca == cb:
		out.append(b if exact_end else cell_center(cb))
		return out
	if line_clear(a, b) and exact_end:
		out.append(b)
		return out
	var pts: PackedVector2Array = astar.get_point_path(ca, cb, true)
	if pts.size() == 0:
		return out
	# string-pull the grid path
	var raw: PackedVector3Array = PackedVector3Array()
	for p: Vector2 in pts:
		raw.append(Vector3(p.x, 0, p.y))
	# a partial path (goal unreachable) must end where the grid path ends, not at the goal
	var reached: bool = Vector2(pts[pts.size() - 1]).distance_to(Vector2(cell_center(cb).x, cell_center(cb).z)) < CELL * 0.5
	if exact_end and reached:
		raw[raw.size() - 1] = b
	var cur: Vector3 = a
	var i: int = 0
	while i < raw.size():
		var j: int = mini(raw.size() - 1, i + 24)
		while j > i and not line_clear(cur, raw[j]):
			j -= 1
		out.append(raw[j])
		cur = raw[j]
		i = j + 1
	return out

# ---------------------------------------------------------------- spatial hash

func _hkey(x: float, z: float) -> int:
	return int(floor((x + half) / HASH_CELL)) + int(floor((z + half) / HASH_CELL)) * 512

func rebuild_hash() -> void:
	_hash.clear()
	for u: Node3D in units:
		if not u.alive:
			continue
		var k: int = _hkey(u.position.x, u.position.z)
		if _hash.has(k):
			(_hash[k] as Array).append(u)
		else:
			_hash[k] = [u]

## All living units within r of p (zone-local).
func units_near(p: Vector3, r: float) -> Array:
	var out: Array = []
	var x0: int = int(floor((p.x - r + half) / HASH_CELL))
	var x1: int = int(floor((p.x + r + half) / HASH_CELL))
	var z0: int = int(floor((p.z - r + half) / HASH_CELL))
	var z1: int = int(floor((p.z + r + half) / HASH_CELL))
	var r2: float = r * r
	for zz: int in range(z0, z1 + 1):
		for xx: int in range(x0, x1 + 1):
			var k: int = xx + zz * 512
			if _hash.has(k):
				for u0: Variant in _hash[k]:
					if not is_instance_valid(u0):
						continue
					var u: Node3D = u0
					if u.alive:
						var dx: float = u.position.x - p.x
						var dz: float = u.position.z - p.z
						if dx * dx + dz * dz <= r2:
							out.append(u)
	return out

## Nearest hostile entity (unit or building) to `p` for `faction` within r.
func enemies_near(p: Vector3, r: float, faction: String, include_buildings: bool = true) -> Array:
	var out: Array = []
	for u: Node3D in units_near(p, r):
		if u.faction != faction and u.faction != "neutral" and not u.in_phase():
			out.append(u)
	if include_buildings:
		for b: Node3D in buildings:
			if b.alive and b.faction != faction and b.faction != "neutral":
				var d: float = Vector2(b.position.x - p.x, b.position.z - p.z).length() - b.radius
				if d <= r:
					out.append(b)
	return out

func count_units(faction: String, military_only: bool = false) -> int:
	var c: int = 0
	for u: Node3D in units:
		if u.alive and u.faction == faction and (not military_only or u.is_military()):
			c += 1
	return c

func has_command(faction: String) -> bool:
	for b: Node3D in buildings:
		if b.alive and b.faction == faction and b.def.get("command", false) and b.built:
			return true
	return false

func command_building(faction: String) -> Node3D:
	for b: Node3D in buildings:
		if b.alive and b.faction == faction and b.def.get("command", false):
			return b
	return null

# ---------------------------------------------------------------- fog of war

func _fog_stamp(p: Vector3, r: float) -> void:
	var cx: int = int((p.x + half) / FOG_CELL)
	var cz: int = int((p.z + half) / FOG_CELL)
	var cr: int = int(ceil(r / FOG_CELL))
	var r2: float = (r / FOG_CELL) * (r / FOG_CELL)
	for dz: int in range(-cr, cr + 1):
		var z: int = cz + dz
		if z < 0 or z >= fog_n:
			continue
		for dx: int in range(-cr, cr + 1):
			var x: int = cx + dx
			if x < 0 or x >= fog_n:
				continue
			if float(dx * dx + dz * dz) <= r2:
				var i: int = z * fog_n + x
				fog_vis[i] = 1
				fog_exp[i] = 1

func update_fog(upload: bool) -> void:
	fog_vis.fill(1 if reveal_all else 0)
	if GameState.is_sub(id):
		fog_exp.fill(1)
	if reveal_all:
		fog_exp.fill(1)
	else:
		for u: Node3D in units:
			if u.alive and u.faction == "tauri":
				var bonus := 14. if u.probe and GameState.flags.has("echo_survey") else 0.
				_fog_stamp(u.position, u.sight + bonus)
		for b: Node3D in buildings:
			if b.alive and b.faction == "tauri":
				_fog_stamp(b.position, b.sight)
		if id=="earth" and poi.has("north"):
			# The starter construction hall is surveyed when command is handed over.
			for side: float in [-1.,1.]:
				_fog_stamp(Vector3(side*20.,0.,-70.),33.)
				_fog_stamp(Vector3(side*24.,0.,-32.),22.)
		for tr: Array in temp_reveals:
			_fog_stamp(tr[0], float(tr[1]))
	if upload:
		var data: PackedByteArray = PackedByteArray()
		data.resize(fog_n * fog_n * 2)
		for i: int in fog_n * fog_n:
			data[i * 2] = 255 if fog_vis[i] != 0 else 0
			data[i * 2 + 1] = 255 if fog_exp[i] != 0 else 0
		fog_img.set_data(fog_n, fog_n, false, Image.FORMAT_RG8, data)
		fog_tex.update(fog_img)

func is_visible_at(p: Vector3) -> bool:
	var x: int = clampi(int((p.x + half) / FOG_CELL), 0, fog_n - 1)
	var z: int = clampi(int((p.z + half) / FOG_CELL), 0, fog_n - 1)
	return fog_vis[z * fog_n + x] != 0

func is_explored_at(p: Vector3) -> bool:
	var x: int = clampi(int((p.x + half) / FOG_CELL), 0, fog_n - 1)
	var z: int = clampi(int((p.z + half) / FOG_CELL), 0, fog_n - 1)
	return fog_exp[z * fog_n + x] != 0

func add_temp_reveal(p: Vector3, r: float, t: float) -> void:
	temp_reveals.append([p, r, t])

# ---------------------------------------------------------------- combat hits

## Total amount left in resource nodes of `kind` within r of p.
func res_amount_near(p: Vector3, kind: String, r: float) -> float:
	var t: float = 0.0
	for rn: ResourceNode in resources:
		if rn.alive and rn.kind == kind and rn.amount > 0.0 and Vector2(rn.position.x - p.x, rn.position.z - p.z).length() <= r:
			t += rn.amount
	return t

func schedule_hit(delay: float, attacker: Entity, target: Entity, amount: float, splash: float, mods: Dictionary, base: float) -> void:
	var h: Array = [delay, attacker, attacker.faction, target, amount, splash, mods, base]
	if delay <= 0.0:
		_apply_hit(h)
	else:
		hits.append(h)

func _apply_hit(h: Array) -> void:
	if not is_instance_valid(h[3]):
		return
	var target: Entity = h[3]
	if target.zone != self:
		return
	var attacker: Entity = h[1] if is_instance_valid(h[1]) else null
	var pos: Vector3 = target.position
	if target.alive:
		target.take_damage(float(h[4]), attacker)
		if (h[6] as Dictionary).has("stun") and target.alive and not target.is_building:
			target.stun(float(h[6]["stun"]))
	var splash: float = float(h[5])
	if splash > 0.0:
		for e: Entity in enemies_near(pos, splash, str(h[2]), false):
			if e != target and e.alive:
				e.take_damage(Entity.damage_against(float(h[7]), h[6], e) * 0.5, attacker)

func _tick_hits(dt: float) -> void:
	if hits.is_empty():
		return
	var keep: Array = []
	for h: Array in hits:
		h[0] = float(h[0]) - dt
		if float(h[0]) <= 0.0:
			_apply_hit(h)
		else:
			keep.append(h)
	hits = keep

# ---------------------------------------------------------------- simulation

func tick(dt: float, headless: bool) -> void:
	_hash_t -= dt
	if _hash_t <= 0.0:
		_hash_t = 0.2
		rebuild_hash()
	combat_timer = maxf(0.0, combat_timer - dt)
	if gate != null:
		gate.tick(dt)
	_tick_hits(dt)
	for u: Node3D in units.duplicate():
		if u.alive and u.zone == self:
			u.tick(dt)
	for b: Node3D in buildings.duplicate():
		if b.alive:
			b.tick(dt)
	for tr: Array in temp_reveals:
		tr[2] = float(tr[2]) - dt
	temp_reveals = temp_reveals.filter(func(t: Array) -> bool: return float(t[2]) > 0.0)
	_fog_t -= dt
	if _fog_t <= 0.0:
		_fog_t = 0.25 if active else 1.0
		update_fog(active and not headless)
		if not headless:
			_apply_visibility()

func _apply_visibility() -> void:
	for u: Node3D in units:
		if u.faction != "tauri":
			u.visible = is_visible_at(u.position)
	for b: Node3D in buildings:
		if b.faction != "tauri":
			if not b.seen and is_visible_at(b.position):
				b.seen = true
			b.visible = b.seen
	for r: Node3D in resources:
		if not r.seen and is_explored_at(r.position):
			r.seen = true
			r.visible = true

func set_active(on: bool) -> void:
	active = on
	visible = on
	_fog_t = 0.0
