class_name Entity
extends Node3D
## Shared base for units and buildings: health, faction, selection visuals.

var zone: PlanetZone
var faction: String = "tauri"
var type_id: String = ""
var def: Dictionary = {}
var hp: float = 100.0
var max_hp: float = 100.0
var armor: String = "light"
var radius: float = 0.6
var sight: float = 20.0
var height: float = 2.4
var alive: bool = true
var selected: bool = false
var is_building: bool = false
var is_resource: bool = false
var seen: bool = false
var attackable: bool = true
var last_hit_time: float = -100.0
var last_attacker: Entity = null
var uid: int = 0

var _ring: MeshInstance3D
var _bar: MeshInstance3D
static var _next_uid: int = 1
static var _ring_mesh: QuadMesh
static var _bar_mesh: QuadMesh
static var _ring_shader: Shader
static var _bar_shader: Shader

func _init() -> void:
	uid = _next_uid
	_next_uid += 1

func is_military() -> bool:
	return false

func center() -> Vector3:
	return position + Vector3(0, height * 0.55, 0)

func flat_dist(p: Vector3) -> float:
	return Vector2(position.x - p.x, position.z - p.z).length()

## Distance from this entity's edge to a point.
func edge_dist(p: Vector3) -> float:
	return maxf(0.0, flat_dist(p) - radius)

func stun(_t: float) -> void:
	pass

func take_damage(amount: float, attacker: Entity) -> void:
	if not alive or amount <= 0.0 or not attackable:
		return
	if zone != null and GameState.is_pacifist(zone.id):
		return  # the Nox let no one be harmed on their world
	var dealt: float = minf(amount, hp)
	hp -= amount
	if attacker != null and is_instance_valid(attacker) and attacker.faction != faction and attacker.has_method("gain_xp"):
		attacker.gain_xp(dealt + (max_hp * 0.5 if hp <= 0.0 and not is_building else 0.0))
	last_hit_time = GameState.time
	if attacker != null and is_instance_valid(attacker):
		last_attacker = attacker
	zone.combat_timer = 6.0
	Audio.note_combat(zone.id)
	zone.last_attack_pos = position
	_update_bar()
	if faction == "tauri" and GameState.world != null:
		GameState.world.notify_attacked(self)
	_on_damaged(attacker)
	if hp <= 0.0:
		hp = 0.0
		die(attacker)

func heal(amount: float) -> void:
	if not alive:
		return
	hp = minf(max_hp, hp + amount)
	_update_bar()

func _on_damaged(_attacker: Entity) -> void:
	pass

func die(_attacker: Entity) -> void:
	alive = false

func set_selected(on: bool) -> void:
	selected = on
	if GameState.headless:
		return
	if on and _ring == null:
		_make_ring()
	if _ring != null:
		_ring.visible = on
	_update_bar()

func _faction_color() -> Color:
	match faction:
		"tauri": return Color(0.35, 0.9, 0.45)
		"goauld": return Color(1.0, 0.3, 0.2)
	return Color(0.95, 0.85, 0.4)

func _make_ring() -> void:
	if _ring_mesh == null:
		_ring_mesh = QuadMesh.new()
		_ring_mesh.size = Vector2(1, 1)
		_ring_mesh.orientation = PlaneMesh.FACE_Y
		_ring_shader = load("res://shaders/select_ring.gdshader")
	_ring = MeshInstance3D.new()
	_ring.mesh = _ring_mesh
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = _ring_shader
	sm.set_shader_parameter("color", _faction_color())
	sm.set_shader_parameter("square", 1.0 if is_building else 0.0)
	_ring.material_override = sm
	var d: float = radius * 2.0 + (0.9 if not is_building else 1.2)
	_ring.scale = Vector3(d, 1, d)
	_ring.position = Vector3(0, 0.14, 0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_ring.top_level = false

func _update_bar() -> void:
	if GameState.headless:
		return
	var want: bool = alive and (selected or hp < max_hp - 0.5)
	if not want:
		if _bar != null:
			_bar.visible = false
		return
	if _bar == null:
		if _bar_mesh == null:
			_bar_mesh = QuadMesh.new()
			_bar_mesh.size = Vector2(1, 1)
			_bar_shader = load("res://shaders/health_bar.gdshader")
		_bar = MeshInstance3D.new()
		_bar.mesh = _bar_mesh
		var sm: ShaderMaterial = ShaderMaterial.new()
		sm.shader = _bar_shader
		sm.set_shader_parameter("color", _faction_color())
		_bar.material_override = sm
		_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var w: float = clampf(radius * 2.2, 1.5, 7.0)
		_bar.scale = Vector3(w, 0.2 if not is_building else 0.32, 1)
		_bar.position = Vector3(0, height + 0.7, 0)
		add_child(_bar)
	_bar.visible = true
	(_bar.material_override as ShaderMaterial).set_shader_parameter("hp", clampf(hp / max_hp, 0.0, 1.0))

## Damage this attack profile deals to `target` (0 = cannot hurt it).
static func damage_against(base: float, mods: Dictionary, target: Entity) -> float:
	var key: String = "building" if target.is_building else target.armor
	return base * float(mods.get(key, 1.0))

static func can_hurt(mods: Dictionary, target: Entity) -> bool:
	var key: String = "building" if target.is_building else target.armor
	return float(mods.get(key, 1.0)) > 0.0
