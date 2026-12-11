class_name AISquad
extends RefCounted
## A group of Goa'uld units acting together under the AI director.

var id: int = 0
var role: String = "raid"       # raid | assault | scout | earth | expand | reinforce
var units: Array = []
var target: String = ""
var state: String = "muster"    # muster | travel | attack | hold | retreat | done
var t: float = 0.0
var start_count: int = 0
var start_strength: float = 0.0
var objective: Node3D = null
var obj_pos: Vector3 = Vector3.ZERO
var order_t: float = 0.0
var clear_t: float = 0.0
var failed: bool = false
var poi_i: int = 0
var resting: Dictionary = {}

func set_state(s: String) -> void:
	state = s
	t = 0.0
	order_t = 0.0

func alive_units() -> Array:
	var out: Array = []
	for u: Unit in units:
		if is_instance_valid(u) and u.alive:
			out.append(u)
	units = out
	return out

func strength() -> float:
	var s: float = 0.0
	for u: Unit in alive_units():
		s += AIDirector.value_of(u)
	return s

func units_in(zone_id: String) -> Array:
	var out: Array = []
	for u: Unit in alive_units():
		if u.zone.id == zone_id and not u.in_transit:
			out.append(u)
	return out

func center(list: Array) -> Vector3:
	var c: Vector3 = Vector3.ZERO
	if list.is_empty():
		return c
	for u: Unit in list:
		c += u.position
	return c / float(list.size())

func release() -> void:
	for u: Unit in alive_units():
		u.squad = null
		u.anchor = u.position
	units.clear()
	state = "done"

func describe() -> String:
	return "#%d %s -> %s [%s %ds] %d/%d units" % [id, role, target, state, int(t), alive_units().size(), start_count]
