class_name Formation
extends RefCounted
## A formation affects move destinations, never the combat stats or orders of
## the units. Normal pathfinding handles the journey, including bridge queues.
enum Shape { GROUP, LINE, COLUMN, LOOSE }
const LABELS := ["Groupe", "Ligne", "Colonne", "Dispersé"]
const SPACING := 2.1
static var _icons := {}

static func rank(u: Node3D) -> int:
	var t := str(u.type_id)
	if t in ["heavy","serpent","militia"]:
		return 0
	if u.worker or u.probe:
		return 3
	if t == "missile":
		return 2
	return 1

static func icon(shape: int) -> Texture2D:
	if not _icons.has(shape):
		var img := Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
		var size: Vector2i = [Vector2i(3,3),Vector2i(5,1),Vector2i(2,4),Vector2i(3,2)][shape]
		var gap: Vector2i = [Vector2i(15,15),Vector2i(13,13),Vector2i(16,15),Vector2i(23,29)][shape]
		for y in size.y:
			for x in size.x:
				var p := Vector2i(32,32)+(Vector2i(x,y)*2-size+Vector2i.ONE)*gap/2
				if shape==Shape.LOOSE:
					p.x += 3 if y==0 else -3
				img.fill_rect(Rect2i(p-Vector2i(6,6),Vector2i(12,12)),Color("20374f"))
				img.fill_rect(Rect2i(p-Vector2i(5,5),Vector2i(10,10)),Color.WHITE)
		_icons[shape] = ImageTexture.create_from_image(img)
	return _icons[shape]

static func _columns(n: int,shape: int) -> int:
	match shape:
		Shape.LINE: return mini(n,18)
		Shape.COLUMN: return 1 if n<=6 else (2 if n<=26 else 3)
	return clampi(ceili(sqrt(n*1.65)),2,14)

# Do not scatter a row across water, a cliff or a wall. Shorten the front
# symmetrically, then place excess units in additional rows behind it.
static func _fit(z: PlanetZone,p: Vector3,right: Vector3,width: int,gap: float) -> int:
	for cols in range(width,1,-1):
		var off := right*((cols-1)*gap*.5)
		if _open(z,p,p-off) and _open(z,p,p+off):
			return cols
	return 1

static func _open(z: PlanetZone,anchor: Vector3,slot: Vector3) -> bool:
	return z.in_bounds(slot,3.) and not z.pos_blocked(slot) and z.line_clear(anchor,slot)

static func _slot(z: PlanetZone,anchor: Vector3,ideal: Vector3,taken: Dictionary) -> Vector3:
	var cell := z.cell_of(ideal)
	if not taken.has(cell) and _open(z,anchor,ideal):
		taken[cell] = true
		return z.snap(ideal)
	# Reserve each fallback only once. Keep units on the accessible side of
	# the obstruction even when the click is right next to the edge.
	var best := Vector2i(-1,-1)
	var score := INF
	for radius in range(0,10):
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(y)) != radius:
					continue
				var q := cell+Vector2i(x,y)
				if taken.has(q) or z.cell_blocked(q):
					continue
				var pos := z.cell_center(q)
				var d := pos.distance_squared_to(ideal)
				if d<score and _open(z,anchor,pos):
					best = q
					score = d
		if best.x>=0:
			taken[best] = true
			return z.cell_center(best)
	return z.nearest_free_pos(z.clamp_pos(ideal))

## One destination per unit in selection order, a shared facing and group speed.
static func plan(units: Array,p: Vector3,fwd_hint: Vector3 = Vector3.ZERO,shape: int = Shape.GROUP) -> Dictionary:
	var n := units.size()
	var centroid := Vector3.ZERO
	var slowest := INF
	var z: PlanetZone = null
	for u: Unit in units:
		centroid += u.position
		slowest = minf(slowest,u.speed)
		if not u.flying:
			z = u.zone
	centroid /= maxf(1.,n)
	var fwd := fwd_hint if fwd_hint.length()>.1 else (p-centroid)
	fwd.y = 0.
	fwd = fwd.normalized() if fwd.length()>.5 else Vector3.BACK
	var right := Vector3(fwd.z,0,-fwd.x)
	var face := atan2(fwd.x,fwd.z)
	if n<=1:
		return {"dests":[p] if n else [],"face":face,"speed":slowest if n else 0.}
	var gap := 3.62 if shape==Shape.LOOSE else SPACING
	var cols := _columns(n,shape)
	if z!=null:
		p = z.nearest_free_pos(z.clamp_pos(p))
		cols = _fit(z,p,right,cols,gap)
		if cols==1 and shape==Shape.LOOSE:
			gap = SPACING
	var rows := ceili(float(n)/cols)
	var depth := (rows-1)*gap
	var order := units.duplicate()
	order.sort_custom(func(a: Unit,b: Unit) -> bool:
		if rank(a)!=rank(b):
			return rank(a)<rank(b)
		return a.position.dot(fwd)>b.position.dot(fwd))
	var index := {}
	for i in n:
		index[units[i]] = i
	var dests := []
	dests.resize(n)
	var taken := {}
	for row_id in rows:
		var row := order.slice(row_id*cols,mini(n,(row_id+1)*cols))
		row.sort_custom(func(a: Unit,b: Unit) -> bool: return a.position.dot(right)<b.position.dot(right))
		for c in row.size():
			var side := (c-(row.size()-1)*.5)*gap
			if shape==Shape.LOOSE and rows>1 and cols>1:
				side += .23*gap if row_id%2 else -.23*gap
			var slot := p+right*side-fwd*(row_id*gap-depth*.5)
			var u: Unit = row[c]
			dests[index[u]] = _slot(z,p,slot,taken) if z!=null and not u.flying else slot
	return {"dests":dests,"face":face,"speed":slowest}
