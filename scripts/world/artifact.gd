class_name Artifact
extends Node3D
## A unique pickup (or a Death Glider wreck waiting to be salvaged). Carried by one unit at a time,
## follows its carrier through the Stargate, dropped where the carrier dies.

const PICKUP_RANGE: float = 2.0
const WRECK_LIFE: float = 180.0
const SALVAGE_TIME: float = 20.0

var type: String = ""
var def: Dictionary = {}
var zone: PlanetZone
var site: Dictionary = {}          # fixed site it belongs to; empty for salvage drops
var home_zone: String = ""
var home_pos: Vector3 = Vector3.ZERO
var carrier: Node3D = null
var alive: bool = true
var is_artifact: bool = true
var radius: float = 0.9
var wreck: bool = false
var wreck_t: float = WRECK_LIFE
var salvage_done: float = 0.0
var vis: Node3D
var beam: MeshInstance3D
var glow: OmniLight3D
var _t: float = 0.0

func setup(z: PlanetZone, t: String, p: Vector3, site_def: Dictionary = {}, as_wreck: bool = false) -> void:
	type = t
	def = DataDB.artifacts["types"][t]
	site = site_def
	wreck = as_wreck
	z.ent_root.add_child(self)
	_enter(z)
	position = z.ground(p.x, p.z)
	home_zone = z.id
	home_pos = position
	name = "Artifact_" + t
	if not GameState.headless:
		_build_visual()

func _enter(z: PlanetZone) -> void:
	if zone != null:
		zone.artifacts.erase(self)
	zone = z
	z.artifacts.append(self)

func display_name() -> String:
	return "Death Glider Wreck" if wreck else str(def["name"])

func color() -> Color:
	var c: Array = def["color"]
	return Color(float(c[0]), float(c[1]), float(c[2]))

func on_ground() -> bool:
	return alive and carrier == null and not wreck

func at_home() -> bool:
	return not site.is_empty() and zone.id == home_zone and Vector2(position.x - home_pos.x, position.z - home_pos.z).length() < 4.0

# ------------------------------------------------------------------ carry

func can_pick(u: Node3D) -> bool:
	return on_ground() and u != null and u.alive and u.carrying == null and u.can_carry()

func attach(u: Node3D) -> bool:
	if not can_pick(u):
		return false
	carrier = u
	u.carrying = self
	u.speed_mult *= 0.7
	if u.faction == "tauri":
		EventBus.alert.emit("%s picked up. Bring it through the gate to the Research Lab." % display_name(), "info", zone.id, position)
	return true

## Put it down where it is (carrier died, or ordered to drop).
func drop(at: Vector3 = Vector3.INF) -> void:
	var u: Node3D = carrier
	if u != null and is_instance_valid(u):
		if u.carrying == self:
			u.carrying = null
			u.speed_mult /= 0.7
		if at == Vector3.INF:
			at = u.position
	carrier = null
	visible = true
	if at != Vector3.INF:
		position = zone.ground(at.x, at.z)
	if u != null and u.faction == "tauri" and alive:
		EventBus.alert.emit("%s dropped!" % display_name(), "danger", zone.id, position)

func remove() -> void:
	if carrier != null and is_instance_valid(carrier) and carrier.carrying == self:
		carrier.carrying = null
		carrier.speed_mult /= 0.7
	carrier = null
	alive = false
	zone.artifacts.erase(self)
	if GameState.world != null:
		GameState.world.artifacts.erase(self)
	queue_free()

## Engineers work on a wreck; returns true when the salvage is finished.
func add_salvage(dt: float) -> bool:
	if not wreck:
		return true
	salvage_done += dt
	if vis != null and zone.active and randf() < dt * 3.0:
		FX.spark(zone, position + Vector3(randf_range(-1, 1), 0.6, randf_range(-1, 1)), Color(1.0, 0.8, 0.4), 0.5)
	if salvage_done >= SALVAGE_TIME:
		wreck = false
		if vis != null:
			for c: Node in vis.get_children():
				c.queue_free()
			_build_model(vis)
			beam.visible = true
			glow.visible = true
		if zone.id != "" and GameState.world != null:
			EventBus.alert.emit("Salvaged: Death Glider Wreckage", "discovery", zone.id, position)
		return true
	return false

func tick(dt: float) -> void:
	_t += dt
	if wreck:
		wreck_t -= dt
		if vis != null and zone.active and fmod(_t, 0.6) < dt:
			FX.smoke(zone, position + Vector3(0, 1.0, 0), 1.4)
		if wreck_t <= 0.0:
			remove()
		return
	if carrier != null:
		if not is_instance_valid(carrier) or not carrier.alive:
			drop(position)
			return
		if carrier.in_transit:
			visible = false
			return
		visible = true
		if carrier.zone != zone:
			var z2: PlanetZone = carrier.zone
			get_parent().remove_child(self)
			z2.ent_root.add_child(self)
			_enter(z2)
		position = carrier.position + Vector3(0, 0.15, 0)
	if vis != null and zone.active:
		var held: bool = carrier != null
		vis.position = Vector3(0, 2.35 if held else 0.9 + sin(_t * 2.0) * 0.12, -0.45 if held else 0.0)
		vis.rotation.y = _t * (0.0 if held else 0.9)
		vis.scale = Vector3.ONE * (0.6 if held else 1.0)
		beam.scale = Vector3(1.0, 0.45 if held else 1.0, 1.0)
		glow.light_energy = 1.4 + sin(_t * 3.0) * 0.4

# ------------------------------------------------------------------ visuals

func _build_visual() -> void:
	vis = Node3D.new()
	vis.name = "Item"
	add_child(vis)
	if wreck:
		_build_wreck(vis)
		vis.position.y = 0.9
	else:
		_build_model(vis)
	var col: Color = color()
	beam = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.55
	cm.height = 26.0
	cm.radial_segments = 12
	cm.cap_top = false
	cm.cap_bottom = false
	beam.mesh = cm
	var bm: StandardMaterial3D = StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(col.r, col.g, col.b, 0.16)
	bm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	bm.distance_fade_min_distance = 4.0
	bm.distance_fade_max_distance = 22.0
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = Vector3(0, 13.0, 0)
	beam.visible = not wreck
	add_child(beam)
	glow = Kit.omni(self, Vector3(0, 1.6, 0), col, 1.4, 7.0)
	glow.visible = not wreck
	Kit.no_shadow(self)

func _build_model(n: Node3D) -> void:
	var col: Color = color()
	var m: Material = Kit.mat("art_" + type, col.darkened(0.25), 0.3, 0.6, col, 1.6)
	var dark: Material = Kit.mat("art_dark", Color(0.12, 0.1, 0.08), 0.5, 0.6)
	match str(def["model"]):
		"tablet":
			Kit.box(n, Vector3(0.7, 0.9, 0.12), Vector3.ZERO, m, Vector3(-15, 0, 0))
			Kit.box(n, Vector3(0.5, 0.06, 0.14), Vector3(0, 0.2, 0.02), dark, Vector3(-15, 0, 0))
			Kit.box(n, Vector3(0.5, 0.06, 0.14), Vector3(0, -0.05, -0.04), dark, Vector3(-15, 0, 0))
		"staff":
			Kit.cyl(n, 0.05, 1.6, Vector3.ZERO, dark, 6, 1.0, Vector3(0, 0, 70))
			Kit.sphere(n, 0.14, Vector3(0.75, 0.27, 0), m, Vector3(1.6, 1, 1))
		"zat":
			Kit.box(n, Vector3(0.18, 0.4, 0.12), Vector3(0, -0.1, 0), dark)
			Kit.sphere(n, 0.16, Vector3(0, 0.18, 0.12), m, Vector3(1, 0.6, 2.2))
		"hand":
			Kit.box(n, Vector3(0.36, 0.08, 0.42), Vector3.ZERO, m)
			for i: int in 4:
				Kit.box(n, Vector3(0.06, 0.06, 0.28), Vector3(-0.13 + float(i) * 0.086, 0, 0.34), m)
			Kit.sphere(n, 0.09, Vector3(0, 0.07, 0), Kit.mat("art_red", Color(0.8, 0.1, 0.1), 0.2, 0.0, Color(1.0, 0.15, 0.1), 2.0))
		"crystal":
			Kit.cyl(n, 0.2, 0.7, Vector3.ZERO, m, 6, 0.1)
			Kit.cyl(n, 0.14, 0.45, Vector3(0.18, -0.1, 0.08), m, 6, 0.1, Vector3(0, 0, -25))
		"wreck":
			Kit.box(n, Vector3(0.9, 0.35, 0.6), Vector3.ZERO, Kit.mat("art_hull", Color(0.55, 0.48, 0.36), 0.5, 0.7))
			Kit.sphere(n, 0.18, Vector3(0, 0.2, 0), m)
		"core":
			Kit.cyl(n, 0.32, 0.5, Vector3.ZERO, Kit.mat("art_hull", Color(0.55, 0.48, 0.36), 0.5, 0.7), 10)
			Kit.sphere(n, 0.22, Vector3(0, 0.3, 0), m)
			Kit.torus(n, 0.3, 0.38, Vector3(0, 0.05, 0), m)
		_:
			Kit.sphere(n, 0.3, Vector3.ZERO, m)

func _build_wreck(n: Node3D) -> void:
	var hull: Material = Kit.mat("glider_hull", Color(0.58, 0.5, 0.36), 0.45, 0.8)
	var burnt: Material = Kit.mat("wreck_burnt", Color(0.12, 0.1, 0.09), 0.9)
	Kit.box(n, Vector3(1.6, 0.6, 2.4), Vector3(0, -0.6, 0), hull, Vector3(8, 20, -14))
	Kit.box(n, Vector3(4.2, 0.12, 1.2), Vector3(0.6, -0.75, -0.4), hull, Vector3(0, 35, 12))
	Kit.box(n, Vector3(2.0, 0.1, 1.0), Vector3(-1.6, -0.82, 0.8), burnt, Vector3(0, -20, -6))
	Kit.sphere(n, 0.5, Vector3(0, -0.4, 0.8), burnt, Vector3(1, 0.5, 1))
