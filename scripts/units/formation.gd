class_name Formation
extends RefCounted
## Group move slots, AoE-style: sturdy melee/heavy units in front, ranged behind, workers and support in the
## centre-rear. Slots face the travel direction and are assigned left-to-right by each unit's current lateral
## position so paths do not cross.

const SPACING: float = 2.1

static func rank(u: Node3D) -> int:
	var t: String = str(u.type_id)
	if t in ["heavy", "serpent", "militia"]:
		return 0
	if u.worker or u.probe:
		return 3
	if t in ["missile"]:
		return 2
	return 1

## Returns one destination per unit (same order as `units`), plus the shared facing and group speed.
static func plan(units: Array, p: Vector3, fwd_hint: Vector3 = Vector3.ZERO) -> Dictionary:
	var n: int = units.size()
	var centroid: Vector3 = Vector3.ZERO
	var slowest: float = 1e9
	for u: Node3D in units:
		centroid += u.position
		slowest = minf(slowest, float(u.speed))
	centroid /= maxf(1.0, float(n))
	var fwd: Vector3 = fwd_hint if fwd_hint.length() > 0.1 else (p - centroid)
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.5 else Vector3(0, 0, 1)
	var right: Vector3 = Vector3(fwd.z, 0, -fwd.x)
	var face: float = atan2(fwd.x, fwd.z)
	var dests: Array = []
	dests.resize(n)
	if n == 1:
		dests[0] = p
		return {"dests": dests, "face": face, "speed": slowest}
	var cols: int = clampi(int(ceil(sqrt(float(n) * 1.8))), 2, 14)
	# order: by rank (front first), then fill rows; each row sorted by lateral position
	var order: Array = units.duplicate()
	order.sort_custom(func(a: Node3D, b: Node3D) -> bool: return rank(a) < rank(b) if rank(a) != rank(b) else (a.position - centroid).dot(fwd) > (b.position - centroid).dot(fwd))
	var rows: int = int(ceil(float(n) / float(cols)))
	var depth: float = float(rows - 1) * SPACING
	for r: int in rows:
		var row: Array = order.slice(r * cols, mini(n, (r + 1) * cols))
		row.sort_custom(func(a: Node3D, b: Node3D) -> bool: return (a.position - centroid).dot(right) < (b.position - centroid).dot(right))
		var w: int = row.size()
		for c: int in w:
			var stagger: float = 0.5 * SPACING if r % 2 == 1 and w == cols else 0.0
			var off: Vector3 = right * ((float(c) - float(w - 1) * 0.5) * SPACING + stagger * 0.0) - fwd * (float(r) * SPACING - depth * 0.5)
			dests[units.find(row[c])] = p + off
	return {"dests": dests, "face": face, "speed": slowest}
