extends RefCounted
## Tailored attachments. Construction coordinates are centimetres from the rig's bind pose.
## The finished surfaces are merged onto the existing skeleton once per unit type and tier.

const BLACK := Color("161d23")
const STRAP := Color("252e32")
const WEB := Color("3a433b")
const STEEL := Color("8a9aa8")
const OCHRE := Color("cc7828")
const CERULEAN := Color("49879b")
const BONE := Color("e0dec7")
const BRASS := Color("bd8b45")
const BRONZE := Color("94602f")
const SLATE := Color("39404f")
const GARNET := Color("71242a")
const SIDES := [-1.0, 1.0]

static func _paint(c: Color, metal: bool) -> Material:
	return Kit.mat("uniform_" + c.to_html() + ("_metal" if metal else ""), c, 0.36 if metal else 0.77, 0.71 if metal else 0.02)

static func _box(n: Node3D, size: Vector3, p: Vector3, c: Color, rot := Vector3.ZERO, metal := false) -> MeshInstance3D:
	return Kit.box(n, size * 0.01, p * 0.01, _paint(c, metal), rot)

static func _rod(n: Node3D, a: Vector3, b: Vector3, radius: float, c: Color, metal := false) -> void:
	var rod := Kit.cyl(n, radius * 0.01, a.distance_to(b) * 0.01, (a + b) * 0.005, _paint(c, metal), 6)
	rod.quaternion = Quaternion(Vector3.UP, (b - a).normalized())

static func _disc(n: Node3D, pos: Vector3, radius: float, depth: float, c: Color, metal := false, rot := Vector3(90, 0, 0)) -> MeshInstance3D:
	return Kit.cyl(n, radius * 0.01, depth * 0.01, pos * 0.01, _paint(c, metal), 6 if radius < 1.3 else 12, 1.0, rot)

## A continuous surface through elliptical or rounded rectangular sections. Each row describes
## height, half width, half depth, then optional forward shift, side shift and two slopes.
## Slopes tilt only that ring, allowing shaped brows, collars, hems and asymmetric headdresses.
static func _shell(n: Node3D, c: Color, sections: Array, metal := false, segments := 12, power := 1.0, center := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for section: Array in sections:
		var z: float = section[3] if section.size() > 3 else 0.0
		var x: float = section[4] if section.size() > 4 else 0.0
		var pitch: float = section[5] if section.size() > 5 else 0.0
		var roll: float = section[6] if section.size() > 6 else 0.0
		for j: int in segments:
			var angle := TAU * float(j) / segments
			var sn := sin(angle)
			var cs := cos(angle)
			var dx := signf(sn) * pow(absf(sn), power)
			var dz := signf(cs) * pow(absf(cs), power)
			verts.append(Vector3(x + dx * section[1], section[0] + pitch * dz + roll * dx, z + dz * section[2]) * 0.01)
	var last := (sections.size() - 1) * segments
	for i: int in sections.size():
		var start := i * segments
		for j: int in segments:
			var k := start + j
			var next := start + (j + 1) % segments
			var u := verts[next] - verts[start + (j + segments - 1) % segments]
			var v := verts[mini(last, start + segments) + j] - verts[maxi(0, start - segments) + j]
			normals.append(u.cross(v).normalized())
			if start < last:
				indices.append_array([k, k + segments, next, next, k + segments, next + segments])
	for top: bool in [false, true]:
		var cap := verts.size()
		for i: int in segments:
			verts.append(verts[(last if top else 0) + i])
			normals.append(Vector3.UP if top else Vector3.DOWN)
			if i > 1:
				indices.append_array([cap, cap + i, cap + i - 1] if top else [cap, cap + i - 1, cap + i])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_INDEX] = indices
	# This piece only exists during the bake. Keep the raw vertex buffers on
	# the local CPU until the complete, skinned surface is uploaded in one go.
	var item := MeshInstance3D.new()
	item.set_meta(&"sections", a)
	item.position = center * 0.01
	item.rotation_degrees = rot
	item.material_override = _paint(c, metal)
	n.add_child(item)
	return item

static func _pad(n: Node3D, size: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO, metal := false) -> MeshInstance3D:
	var h := size * 0.5
	var rim := minf(h.y * 0.36, minf(h.x, h.z) * 0.4)
	return _shell(n, c, [[-h.y, h.x-rim, h.z-rim], [-h.y+rim, h.x, h.z], [h.y-rim, h.x, h.z], [h.y, h.x-rim, h.z-rim]], metal, 8, 0.26, pos, rot)

static func _limb(mount: Callable, bone: String, side: float) -> Node3D:
	return mount.call(bone + ("_l" if side > 0.0 else "_r"))

static func outfit(mount: Callable, kind: String, tier: int) -> void:
	if kind in ["jaffa", "free_jaffa", "serpent", "horus_guard"]:
		_guard(mount, kind, tier)
	elif kind in ["slave", "civilian", "militia"]:
		_settler(mount, kind, tier)
	else:
		_patrol(mount, kind, tier)

## Lower legs are integral to the silhouette. The boot is attached to the foot, the cuff
## to the calf and the thigh pocket to the thigh so each part follows the walking cycle.
static func _boots(mount: Callable, cloth: Color, guard: bool, trim: Color) -> void:
	for s: float in SIDES:
		var foot := _limb(mount, "foot", s)
		var calf := _limb(mount, "calf", s)
		_shell(foot, BLACK, [[-6.5, 6.2, 14.7, 7], [-5.8, 7.2, 15.2, 7], [-3.3, 7.2, 15.2, 7]], false, 10, 0.66)
		_shell(foot, STRAP, [[-3.3, 7, 15, 7], [0, 6.9, 15, 7], [3, 6.6, 14, 6.5], [4, 6.4, 12.4, 5.2], [7, 6.1, 7.8, 0], [10, 5.5, 7, 0]], false, 10, 0.68)
		_shell(calf, BLACK, [[-40, 6.1, 7.2, -2.2], [-36, 6.3, 7.3, -2.2], [-27, 7, 8.8, -2.8]], false, 10)
		_shell(calf, cloth, [[-30, 6.9, 7.9, -2.8], [-28, 8, 9, -3], [-25, 7.5, 8.6, -2.8], [-17, 9.1, 10.8, -3.4], [-11, 9.6, 10.9, -3.4], [-4, 9.6, 10, -2], [2, 8.2, 9, -1]], guard, 10)
		if guard:
			_shell(calf, trim, [[-28, 8, 9, -3], [-26.5, 8.2, 9.3, -3]], true, 10)
			_shell(calf, trim, [[-9, 9.7, 11, -3], [-7, 9.9, 11.2, -3]], true, 10)
			_pad(calf, Vector3(2.5, 20, 2.4), Vector3(0, -16, 6.9), trim, Vector3(6, 0, 0), true)
		else:
			_shell(calf, BLACK, [[-11, 9.6, 11.1, -3], [-7.5, 9.8, 11.3, -3]], false, 10)
			for y: float in [-36, -33, -30]:
				_box(calf, Vector3(8, 1.1, 0.9), Vector3(0, y, 5.3), WEB)
		_shell(calf, SLATE if guard else STRAP, [[-8, 4.1, 2], [-5, 7.3, 3.4], [4, 7.8, 3.6], [8, 5.1, 1.6]], guard, 10, 0.62, Vector3(0, 0, 8), Vector3(8, 0, 0))
		_shell(calf, trim, [[-6, 3, 1], [-2, 6, 2], [3, 6, 2], [6, 3.2, 1]], guard, 10, 0.72, Vector3(0, 0, 10.7), Vector3(8, 0, 0))
		for j: int in 3:
			_box(calf, Vector3(7.7, 0.73, 1.1), Vector3(0, j*2-1, 12.4+j*.22), trim.darkened(0.31), Vector3(8, 0, 0), guard)

## Field cap, service helmet and ear defenders. Keep the eyes clear of the brow at every tier.
static func _headgear(head: Node3D, kind: String, tier: int, cloth: Color) -> void:
	var engineer := kind == "engineer"
	var heavy := kind == "heavy"
	var colour := OCHRE if engineer else (STRAP if heavy else (Color("344c70") if kind == "missile" else cloth))
	if engineer or heavy or tier == 3:
		_shell(head, colour, [[10.1, 12.3, 13.8, 0, 0, 3.8], [11.4, 12.6, 13.7, 0, 0, 3.1], [17, 12.1, 13.1, 0, 0, 1.6], [21.2, 10.4, 11.3], [24.8, 6.8, 7.5], [25.7, 2.8, 3.4]], false, 16)
		_shell(head, BLACK, [[9.5, 12.35, 13.9, 0, 0, 3.8], [10.7, 12.8, 14.1, 0, 0, 3.3]], false, 16)
		_shell(head, BONE if engineer else WEB, [[13.6, 12.65, 13.9, 0, 0, 2], [15.6, 12.55, 13.75, 0, 0, 1.7]], false, 16)
		if engineer:
			_pad(head, Vector3(7, 3.6, 3), Vector3(0, 17, 13.3), BLACK)
			_box(head, Vector3(5.8, 2.4, 1.3), Vector3(0, 17, 14.5), BONE)
			for s: float in SIDES:
				_rod(head, Vector3(s*3, 25.3, -5), Vector3(s*3, 25.5, 5), 0.8, colour)
		else:
			_pad(head, Vector3(6, 6, 3), Vector3(0, 19, 12.3), STRAP, Vector3(-19, 0, 0))
			_box(head, Vector3(3, 3, 1), Vector3(0, 19, 13.8), STEEL)
	else:
		_shell(head, colour, [[14.2, 10, 11.9, 0.2], [18.8, 10.3, 12.1, 0.2], [22, 8.3, 10], [23.1, 4.8, 6.8]], false, 14, 0.90)
		_shell(head, colour.darkened(0.17), [[13.1, 10.4, 12.1, 0.2], [14.9, 10.4, 12.3, 0.2]], false, 16)
		_shell(head, colour, [[13, 9.4, 6.6, 12.4, 0, -0.7], [13.9, 9.5, 6.7, 12.4, 0, -0.7]], false, 14, 0.72)
		for s: float in SIDES:
			_rod(head, Vector3(0, 23.1, 0), Vector3(5.9*s, 21.5, 7.9), 0.32, colour.darkened(0.22))
			_rod(head, Vector3(5.9*s, 21.5, 7.9), Vector3(6.9*s, 14, 9.3), 0.32, colour.darkened(0.22))
			_rod(head, Vector3(0, 23.1, 0), Vector3(6.8*s, 21.5, -6.8), 0.32, colour.darkened(0.22))
			_rod(head, Vector3(6.8*s, 21.5, -6.8), Vector3(6.9*s, 14, -9.3), 0.32, colour.darkened(0.22))
		_disc(head, Vector3(0, 17.6, 12.2), 2.4, 0.5, BONE)
		_disc(head, Vector3(0, 17.6, 12.6), 1.7, 0.5, STRAP)
		_disc(head, Vector3(0, 23.2, 0), 1.5, 0.8, colour.darkened(0.25), false, Vector3.ZERO)
	for s: float in SIDES:
		_pad(head, Vector3(4.8, 9.2, 7.5), Vector3(s*9.8, 7.5, -0.4), BLACK)
		_pad(head, Vector3(3.7, 7.5, 6.4), Vector3(s*11.5, 7.8, -0.4), WEB)
		_box(head, Vector3(1.8, 10, 1.6), Vector3(s*10.5, 12, -1.3), STRAP, Vector3(-9, 0, 0))
		if heavy or tier > 1:
			_pad(head, Vector3(9.6, 5.9, 3.7), Vector3(s*4.3, 9.9, 9.8), BLACK, Vector3(-3, s*19, 0))
			_pad(head, Vector3(8.3, 4.6, 2.2), Vector3(s*4.6, 10, 11.3), Color("516676") if not heavy else Color("b78040"), Vector3(-3, s*19, 0), true)
	_rod(head, Vector3(11, 6, 2), Vector3(7, 2, 12), 0.54, BLACK)
	_pad(head, Vector3(3.8, 1.8, 1.8), Vector3(6, 2, 12), BLACK)

static func _patrol(mount: Callable, kind: String, tier: int) -> void:
	var engineer := kind == "engineer"
	var heavy := kind == "heavy"
	var cloth := Color("747958") if engineer else (Color("535c45") if not heavy else Color("424d42"))
	if tier == 2:
		cloth = Color("746c51")
	if tier == 3:
		cloth = Color("384047")
	var mark := OCHRE if engineer else (BONE if kind == "missile" else CERULEAN)
	var chest: Node3D = mount.call("spine_03")
	var pelvis: Node3D = mount.call("pelvis")
	_headgear(mount.call("Head"), kind, tier, cloth)
	_boots(mount, cloth, false, WEB if tier < 3 else BLACK)
	_shell(chest, BLACK, [[-21, 16.8, 13.9], [-11, 17.2, 14], [1, 19.5, 15.4, -1], [10, 20, 15.5, -2.4], [17, 17.8, 13.1, -3.1], [22, 10, 9.7, -3.1]], false, 12, 0.72)
	_shell(chest, WEB, [[-18, 17.4, 14.5], [-15, 17.4, 14.5]], false, 12, 0.72)
	_shell(chest, cloth, [[17, 11.8, 10.7, -2], [22.8, 10.9, 10.3, -2, 0, -2], [25, 10, 9.3, -2, 0, -2]], false, 12)
	_shell(pelvis, BLACK, [[5, 18.1, 13.9], [12, 17.5, 13.6]], false, 12, 0.81)
	_shell(mount.call("spine_01"), STRAP, [[-2, 16.9, 12.7], [9, 16.1, 13.8], [15, 16.6, 13.7]], false, 12, 0.76)
	for a: float in [-2.5, -1.76, -0.64, 0.64, 1.76, 2.5]:
		_box(pelvis, Vector3(2.4, 7.5, 2.4), Vector3(sin(a)*18.1, 8.5, cos(a)*14.2), WEB, Vector3(0, rad_to_deg(a), 0))
	_pad(pelvis, Vector3(7, 5, 2.2), Vector3(0, 8.4, 14.2), STEEL, Vector3.ZERO, true)
	_box(pelvis, Vector3(4.6, 3, 1.3), Vector3(0, 8.4, 15), BLACK)
	for s: float in SIDES:
		# Harness webbing, shoulder mic and non-rigid cargo pockets.
		_pad(chest, Vector3(5.8, 21, 4.5), Vector3(s*10.5, 9, 10.7), STRAP, Vector3(-13, 0, 0))
		_pad(chest, Vector3(6.2, 5.5, 21), Vector3(s*11.7, 18.6, -1.4), STRAP, Vector3(4, 0, 0))
		_box(chest, Vector3(6, 2.3, 1), Vector3(s*10.5, 11.5, 12.4), mark)
		_pad(pelvis, Vector3(6.5, 11, 10), Vector3(s*17, 7, 0), WEB)
		var thigh := _limb(mount, "thigh", s)
		_pad(thigh, Vector3(6, 16, 14), Vector3(s*10, -20, 0), cloth)
		_pad(thigh, Vector3(6, 4, 14.4), Vector3(s*10.6, -14, 0), cloth.lightened(0.07))
		_box(thigh, Vector3(0.9, 5, 2.6), Vector3(s*13.5, -16, 0), STRAP)
		var arm := _limb(mount, "upperarm", s)
		_shell(arm, cloth, [[-9, 6.8, 7.7], [-7.5, 8.4, 8], [1, 9.5, 9.4], [8, 9.7, 9.4], [12, 7.1, 7.3]], false, 12, 0.9, Vector3(s*8.5, 0, 0), Vector3(0, 0, 90*s))
		_shell(arm, cloth.darkened(0.19), [[-9, 7.5, 7.6], [-7.8, 8.6, 8.3]], false, 12, 0.9, Vector3(s*8.5, 0, 0), Vector3(0, 0, 90*s))
		# The circular shoulder emblem faces the outside of the sleeve in bind pose.
		_disc(arm, Vector3(s*9, 8.7, 0), 5.4, 1.3, BLACK, false, Vector3.ZERO)
		_disc(arm, Vector3(s*9, 9.5, 0), 4.4, 0.8, mark, false, Vector3.ZERO)
		_disc(arm, Vector3(s*9, 10, 0), 3.3, 0.6, STRAP, false, Vector3.ZERO)
		_box(arm, Vector3(1.7, 1.1, 4.8), Vector3(s*9, 10, 0), BONE, Vector3(0, 35, 0))
		_shell(arm, mark, [[-1.5, 6.6, 6.8], [1.5, 6.6, 6.8]], false, 10, 1, Vector3(s*19, -0.4, -0.4), Vector3(0, 0, 90))
		var cuff := _limb(mount, "lowerarm", s)
		_pad(cuff, Vector3(14, 5.6, 9.5), Vector3(s*6.5, 4.4, 0), STRAP, Vector3(0, -s*9, -s*5))
		_pad(cuff, Vector3(10, 3.4, 7.8), Vector3(s*6.5, 6, 0), WEB, Vector3(0, -s*9, -s*5))
		for k: int in 2:
			_box(thigh, Vector3(1, 10, 0.85), Vector3(13*s, -21, 4.7*(2*k-1)), cloth.darkened(0.19))
		_shell(cuff, BLACK, [[-2.1, 4.5, 4.9], [2.1, 4.8, 5.2]], false, 10, 1, Vector3(s*24, 0.4, 2.4), Vector3(0, 0, 90))
		if heavy or tier == 3:
			_pad(arm, Vector3(13.7, 5.3, 15.3), Vector3(s*4, 8.7, 0), STRAP, Vector3(0, 0, -10*s))
			_box(arm, Vector3(8.8, 1.1, 2.1), Vector3(s*4, 11, 0), mark)
	_pad(chest, Vector3(28, 21, 4.8), Vector3(0, -4, 13), STRAP)
	for i: int in 3:
		var x := float(i - 1) * 9
		_pad(chest, Vector3(8.6, 13.5, 5.3), Vector3(x, -9, 16.8), WEB)
		_pad(chest, Vector3(8.7, 4, 3.8), Vector3(x, -5.2, 18.8), STRAP)
		_box(chest, Vector3(2.2, 7.3, 1), Vector3(x, -7.8, 20), BLACK)
		_box(chest, Vector3(2.4, 1.1, 1.2), Vector3(x, -10.5, 20.2), STEEL)
		for side: float in SIDES:
			_box(chest, Vector3(0.54, 7.7, 0.72), Vector3(x+2.95*side, -11.1, 19.5), STRAP)
	_pad(chest, Vector3(5.2, 7.6, 2.8), Vector3(-10.7, 5.7, 14.6), BLACK)
	for i: int in 3:
		_box(chest, Vector3(3.8, 0.55, 0.5), Vector3(-10.7, 6.7-i*1.3, 16), WEB)
	_box(chest, Vector3(10, 2.9, 0.8), Vector3(4, 3.5, 15.6), mark)
	if tier > 1:
		for i: int in tier:
			_box(chest, Vector3(0.9, 3.2, 1.1), Vector3(2+i*2, 3.5, 16), BLACK, Vector3(0, 0, 17))
	_pack(chest, kind, tier, cloth, mark)

static func _pack(chest: Node3D, kind: String, tier: int, cloth: Color, mark: Color) -> void:
	var engineer := kind == "engineer"
	var large := engineer or kind == "heavy"
	var colour := Color("b7ae86") if engineer else cloth
	var w := 32.0 if large else 26.0
	var h := 40.0 if large else 32.0
	var z := -25.0 if large else -23.0
	_pad(chest, Vector3(w, h, 17), Vector3(0, 0, z), colour)
	_pad(chest, Vector3(w+1, 10, 17.8), Vector3(0, h*0.37, z), colour.lightened(0.07))
	_pad(chest, Vector3(w*0.82, 14, 6), Vector3(0, -7, z-9.5), WEB)
	_pad(chest, Vector3(w*0.82, 4, 4), Vector3(0, -3, z-11), colour)
	for s: float in SIDES:
		_box(chest, Vector3(2.6, h*0.85, 1.4), Vector3(s*w*0.26, 0, z-9), STRAP)
		_box(chest, Vector3(2.6, 9, 1.5), Vector3(s*w*0.26, -8, z-12.6), STRAP)
		_box(chest, Vector3(3.6, 2.8, 1.7), Vector3(s*w*0.26, 6, z-9.6), BLACK)
		_pad(chest, Vector3(7, 16, 11), Vector3(s*(w*0.5+2), -7, z), WEB)
		_box(chest, Vector3(2.8, 1.8, 11.6), Vector3(s*(w*0.5+4.5), -3, z), mark)
		_box(chest, Vector3(1.3, 11, 3), Vector3(s*(w*0.5+5.5), -8, z), STRAP)
		for i: int in 3:
			_box(chest, Vector3(1.3, 1, 14), Vector3(s*w*0.5, 2+i*2.6, z), WEB)
	_box(chest, Vector3(w*0.42, 5.8, 1.3), Vector3(0, 9, z-9), mark)
	# Top-facing tabs remain visible at the campaign camera angle.
	for i: int in tier:
		_box(chest, Vector3(3, 1.1, 12), Vector3((float(i)-float(tier-1)*0.5)*5, h*0.37+5, z), mark)
	if kind in ["heavy", "missile"] or tier > 1:
		_rod(chest, Vector3(w*0.4, 11, z), Vector3(w*0.51, 44, z-4), 0.55, BLACK)
		_rod(chest, Vector3(w*0.51, 44, z-4), Vector3(w*0.52, 46, z-4.2), 0.8, mark)
	if engineer:
		_pad(chest, Vector3(38, 9, 9), Vector3(0, 20, z), OCHRE)
		for s: float in SIDES:
			_box(chest, Vector3(3, 9.5, 9.5), Vector3(s*12, 20, z), STRAP)

## Ribbed metal corselet, broad segmented gorget and articulated skirt. A green scarf
## distinguishes the defectors from the imperial guard at long range.
static func _guard(mount: Callable, kind: String, tier: int) -> void:
	var free := kind == "free_jaffa"
	var elite := kind in ["serpent", "horus_guard"]
	var accent := Color("247f76") if free else GARNET
	var alloy := Color("a5b1bf") if not free else Color("7c887b")
	var plate := Color("425067")
	if elite:
		plate = BRONZE if kind == "horus_guard" else Color("252e3b")
		alloy = BRASS if kind == "horus_guard" else Color("758592")
	var trim := BRASS if elite or tier >= 2 else alloy
	var chest: Node3D = mount.call("spine_03")
	var waist: Node3D = mount.call("spine_01")
	var pelvis: Node3D = mount.call("pelvis")
	var head: Node3D = mount.call("Head")
	_boots(mount, plate, true, trim)
	_shell(chest, plate, [[-18, 16, 13.7], [-9, 17.5, 14], [2, 20, 16, -1], [8, 21, 16, -1.5], [13, 21, 15.5, -2], [19, 15.6, 13, -2]], true, 14, 0.84)
	_shell(waist, SLATE, [[0, 17.8, 13.9], [8, 17.4, 13.6], [19, 16.5, 13.3]], true)
	for i: int in 4:
		var y := float(i)*3.7
		_shell(waist, alloy, [[y, 17.8, 14.1, 0, 0, -2.7], [y+2.7, 18.3, 14.8, 0, 0, -2.7]], true, 12, 0.78)
	for i: int in 4:
		var radius := 25.0 - float(i)*3.9
		var y := 13.0 + float(i)*3.7
		_shell(chest, trim if i%2==0 else plate, [[y-2, radius, radius*0.83, -3, 0, -7+i], [y+2, radius-1, radius*0.8, -3, 0, -7+i]], true, 16)
	_shell(chest, accent, [[19, 12.5, 10.2, -2], [23, 13, 12, -2], [26, 11.5, 9.7, -1]], false, 12)
	_disc(chest, Vector3(0, 7, 16.5), 6.5, 1.7, BRASS, true)
	_disc(chest, Vector3(0, 7, 17.6), 5.1, 1.2, BLACK, true)
	_disc(chest, Vector3(0, 7, 18.5), 3.3, 1.3, accent, true)
	_shell(pelvis, accent, [[1, 19.4, 15.2], [9, 18.9, 15], [14, 17.8, 14.6]], false, 14)
	_shell(pelvis, BRASS, [[8, 19.2, 15.2], [10, 19, 15.2]], true, 14)
	_disc(pelvis, Vector3(0, 6, 15), 6.3, 2.3, trim, true)
	_disc(pelvis, Vector3(0, 6, 16.3), 4.6, 1.0, plate, true)
	_disc(pelvis, Vector3(0, 6, 17.0), 2.3, 0.9, BRASS, true)
	for i: int in 8:
		var a := TAU*float(i)/8.0
		_disc(pelvis, Vector3(3.9*sin(a), 6+3.9*cos(a), 17.1), 0.52, 0.9, trim, true)
	for s: float in SIDES:
		var shoulder := _limb(mount, "upperarm", s)
		for i: int in 3:
			var x := 12.5 - float(i)*6.8
			var size := 8.3 + float(i)*1.56
			var p := Vector3(s*x, 0.9, 0)
			_shell(shoulder, plate, [[-4, size, size-1], [-2, size+1, size], [5, size-2, size-3]], true, 12, 0.89, p, Vector3(0, 0, s*90))
			_shell(shoulder, trim, [[-4.3, size+0.45, size-0.4], [-2, size+1.3, size+0.3]], true, 12, 0.89, p, Vector3(0, 0, s*90))
			for a: float in [-1.22, -0.48, 0.26, 1.0]:
				_disc(shoulder, Vector3(s*x, size*cos(a)+1.0, size*sin(a)), 1.15, 1.7, BRASS, true, Vector3(rad_to_deg(a), 0, 0))
		var forearm := _limb(mount, "lowerarm", s)
		var roll := Vector3(0, 0, s*90)
		_shell(forearm, plate, [[-24, 5.9, 6.1], [-16, 6.5, 6.7], [-9, 7.4, 7], [-5, 6.6, 6.9]], true, 10, 1, Vector3(0, 0.4, 1.6), roll)
		for x: int in [8, 15, 22]:
			_disc(forearm, Vector3(x*s, 0.4, 1.6), 8.2-float(x)*0.075, 1.6, trim, true, roll)
		# Separate thigh panels stay clear of the other leg in a running pose.
		var thigh := _limb(mount, "thigh", s)
		for i: int in 4:
			var a := -0.71 + float(i)*0.66
			var h := 32.0 if i == 0 else 23.0 - float(i)
			var pos := Vector3(s*(4+9*sin(a)), 2-h*0.5, 15*cos(a))
			var rot := Vector3(-5, s*rad_to_deg(a), 0)
			_pad(thigh, Vector3(7.2, h, 2.2), pos, accent if i==0 else plate, rot, i>0)
			var tangent := Basis.from_euler(rot * (PI / 180.0))
			_box(thigh, Vector3(7.4, 2.6, 2.7), pos+tangent*Vector3(0, -h*0.5+2, 0.32), trim, rot, true)
			_box(thigh, Vector3(1.4, h-8, 1.2), pos+tangent*Vector3(0, 0.3, 0.93), trim if i==0 else alloy, rot, true)
		if tier >= 2:
			_disc(shoulder, Vector3(0, 13.4, 0), 5.9, 1.4, trim, true, Vector3.ZERO)
			_disc(shoulder, Vector3(0, 14.2, 0), 4.4, 1.4, accent, true, Vector3.ZERO)
		if tier == 3:
			_pad(chest, Vector3(5.5, 39, 4.7), Vector3(s*12, 3, -14.5), BRASS, Vector3(-6, 0, s*-8), true)
	if elite:
		_mask(head, kind == "horus_guard", tier)
	else:
		# Cut-out signet on the temple, with an open centre.
		_disc(head, Vector3(0, 15.1, 10.5), 2.35, 0.86, BRASS, true, Vector3(102, 0, 0))
		_disc(head, Vector3(0, 15.1, 11), 1.38, 0.52, SLATE, true, Vector3(102, 0, 0))
		_rod(head, Vector3(0, 11.5, 11.4), Vector3(0, 14, 11.2), 0.36, BRASS, true)
		if free or tier > 1:
			_shell(head, accent if free else BRASS, [[15.3, 8.2, 10.6, 0, 0, 2.1], [17.5, 7.8, 10.2, 0, 0, 1.8], [19, 7.1, 9.2, 0, 0, 1.3]], not free, 14)

## The falcon has a short recurved bill and swept crown feathers. The cobra has a
## taller hood, overlapping side ribs and an elongated snout. Both enclose the real head.
static func _mask(head: Node3D, falcon: bool, tier: int) -> void:
	var metal := BRONZE if falcon else Color("485669")
	var edge := BRASS if falcon else STEEL
	_shell(head, metal, [[-3, 9.3, 10.2, 0], [2, 11, 12.6, 0], [12, 12.7, 15.5, 0], [24, 13, 14.5, 0], [31, 10, 11, -3], [34, 6, 8, -4]], true, 12, 0.86)
	_shell(head, SLATE, [[0, 10, 8.2, 6], [5, 11, 10, 6], [15, 12, 11.6, 6], [20, 10.7, 13, 6]], true, 12, 0.82)
	_shell(head, edge, [[16.2, 14, 18, 2, 0, -1.5], [19, 14.8, 17.7, 2], [21, 13.8, 15.2, 2]], true, 12, 0.81)
	if falcon:
		_shell(head, BRASS, [[3, 0.8, 1, 27], [8, 3.8, 4, 24], [13, 5.8, 8.4, 19], [19, 6.2, 8.2, 17], [23, 3.6, 6.3, 14]], true, 10, 0.83)
		_shell(head, BRASS, [[23, 4.5, 16, 0], [35, 3.6, 15, -6], [42, 1.2, 10, -16], [43, 0.6, 6, -21]], true, 8)
	else:
		_shell(head, metal, [[6, 7.8, 10, 15], [9, 10, 12, 16], [16, 10.5, 13, 16], [20, 9.2, 10.6, 14], [25, 6.4, 9.4, 9]], true, 12, 0.67)
		_shell(head, BRASS, [[5.5, 7, 9, 16], [7.3, 9.3, 11.6, 16]], true, 12, 0.71)
		_shell(head, SLATE, [[-6, 14, 6, -10], [10, 22, 8, -11], [28, 26, 10, -9], [39, 22, 10, -7], [46, 11, 8, -5], [47, 5, 6, -5]], true, 16, 0.81)
		_shell(head, BRASS, [[24, 2.8, 9, 4], [39, 4.2, 8, 1], [48, 2.3, 6, -4]], true, 8)
	for s: float in SIDES:
		if falcon:
			for i: int in 4:
				var y := float(i)*6.0
				_shell(head, edge if i%2==0 else metal, [[0, 3, 5, 2], [7, 5, 12, -4], [13, 4, 10, -13], [18, 1.3, 4, -24]], true, 8, 0.73, Vector3(12.5*s, y, 0), Vector3(0, 14*-s, -7*s))
		else:
			for i: int in 6:
				var y := float(i)*6.7
				var reach := (18.0+7.0*sin(float(i)*PI/5.0))
				_rod(head, Vector3(9*s, y, 0), Vector3(reach*s, y+4, -6), 1.8, edge, true)
				_rod(head, Vector3(reach*s, y+4, -6), Vector3((reach-1)*s, y+4, -14), 1.8, edge, true)
			_rod(head, Vector3(8*s, 15, 26), Vector3(8*s, 16, 27), 1.2, BLACK)
		var p := Vector3(s*8.2, 13.3, 16 if falcon else 22)
		var r := Vector3(0, 30*s, 16*s)
		_pad(head, Vector3(9.5, 5.3, 4.3), p, BLACK, r)
		var eye := _pad(head, Vector3(7.3, 2.3, 1.4), p+Vector3(s, 0, 1.9), OCHRE, r)
		eye.material_override = Kit.mat("guard_eyes", Color("ff9d49"), 0.26, 0, Color("ff551f"), 3.8)
	if tier >= 2:
		_disc(head, Vector3(0, 27, 11.6), 4.8, 3, BRASS, true)
		_disc(head, Vector3(0, 27, 13.4), 3.6, 1.7, GARNET, true)

static func _settler(mount: Callable, kind: String, tier: int) -> void:
	var militia := kind == "militia"
	var civilian := kind == "civilian"
	var shawl := Color("3d6468") if militia else (Color("b85e36") if civilian else Color("8b6848"))
	var head: Node3D = mount.call("Head")
	var chest: Node3D = mount.call("spine_03")
	var waist: Node3D = mount.call("spine_01")
	for i: int in 3:
		var y := float(i)*4.0
		_shell(chest, shawl.lightened(float(i)*0.06), [[9+y, 22-i*3, 18-i*2, -1, 0, -6, 3-i], [15+y, 20-i*3, 16-i*2, -1, 0, -5, -3+i]], false, 14)
	_shell(waist, shawl, [[0, 17.2, 13.4, 0, 0, 1], [7, 17.9, 14.3, 0, 0, -1, 2], [11, 16.6, 13.5]], false, 12)
	_shell(waist, Color("603d27"), [[4, 18.1, 14.8], [7, 18.1, 14.8]], false, 12)
	_pad(waist, Vector3(14, 15, 8), Vector3(-15, -1, 10), Color("735038"), Vector3(0, -34, -11))
	if militia:
		_shell(head, shawl, [[14.1, 11.3, 14.3, -1, 0, 2.2], [16.2, 11.1, 13.7, -1, 0, 1.8], [18.7, 10.2, 12.1, -1, 0, 1.6], [21, 7.5, 8.2, -1], [22.3, 4.5, 4.6, -1]], false, 14)
		for s: float in SIDES:
			_disc(_limb(mount, "lowerarm", s), Vector3(s*18, 0, 1.8), 5.7, 11, Color("643e2d"), false, Vector3(0, 0, 90))
	elif not civilian:
		var linen := BONE if tier==1 else Color("a27858")
		_shell(head, linen, [[10.5, 11.1, 12.7, 0, 0, 3], [18, 13.8, 14.3], [24, 10.6, 12], [26, 6, 8]], false, 14)
		_shell(head, linen.darkened(0.1), [[12, 12, 13.2, 0, 0, 3, -1], [17, 14.1, 15.1, 0, 0, 1, 2]], false, 14)
		_shell(head, linen, [[16, 14, 14.8, 0, 0, 1, 3.1], [20.5, 13.3, 14.4, 0, 0, 0, -1]], false, 14)
		_shell(chest, shawl, [[-20, 9.3, 8], [-16, 11, 10], [11, 15, 14]], false, 12, 1, Vector3(0, 0, -26))
		for i: int in 6:
			_disc(chest, Vector3(0, -15+i*5, -26), 11.5+i*0.84, 1.2, Color("b99464"), false, Vector3.ZERO)
		_disc(chest, Vector3(0, 11.2, -26), 13.4, 0.6, Color("473629"), false, Vector3.ZERO)