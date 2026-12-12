extends Node3D
## One overlay per affected opaque batch. Reuse the same three materials
## across all structures. The base materials and gameplay sizes never change.
const Plume := preload("res://scripts/buildings/plume.gd")
static var stages: Dictionary = {}
var stage := 0
var welding := 0.
var fire: Node3D
var ash: Array[MeshInstance3D] = []

static func grade(ratio: float) -> int:
	if ratio<=.25:
		return 3
	if ratio<=.5:
		return 2
	if ratio<=.8:
		return 1
	return 0

func update(b: Building, dt: float, sight: bool) -> void:
	welding = maxf(0.,welding-dt)
	if is_instance_valid(fire):
		fire.visible = sight
	# Don't broadcast damage to an enemy structure behind the fog.
	if not sight:
		return
	var next := grade(b.hp/b.max_hp)
	if stage == next:
		return
	stage = next
	if is_instance_valid(fire):
		fire.hide()
		fire.queue_free()
		fire = null
	for part: MeshInstance3D in ash:
		if is_instance_valid(part):
			part.material_overlay = null
	ash.clear()
	if stage == 0:
		return
	if not stages.has(stage):
		var scorch := ShaderMaterial.new()
		scorch.shader = preload("res://shaders/breach_soot.gdshader")
		scorch.set_shader_parameter("severity",[0.,.43,.65,.89][stage])
		stages[stage] = scorch
	var p := b.global_position
	var radius := float(maxi(b.size.x,b.size.y))*PlanetZone.CELL*.5
	_coat(b.vis,Vector4(p.x,p.y,p.z,radius))
	if stage<2:
		return
	fire = Node3D.new()
	add_child(fire)
	var h := clampf(radius,2.7,6.4)
	var roof := minf(b.height,7.)*.66
	Plume.add(fire,Vector3(b.size.x*.24,roof,b.size.y*.17),h*1.99,.33 if stage==2 else 1.1)
	if stage==3:
		Plume.add(fire,Vector3(-b.size.x*.35,roof*.71,-b.size.y*.25),h*2.74,1.08)
		Plume.add(fire,Vector3(-b.size.x*.43,.19,b.size.y*.67),h*2.08,1.12)
		Kit.omni(fire,Vector3(.21,roof+.67,.16),Color("#ff6a21"),2.42,radius*1.53)

func _coat(root: Node, basis_size: Vector4) -> void:
	for child: Node in root.get_children():
		if child.get_child_count():
			_coat(child,basis_size)
		if not child is MeshInstance3D:
			continue
		var part := child as MeshInstance3D
		if not part.mesh or part.material_overlay:
			continue
		if part.material_override is StandardMaterial3D and part.material_override.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		if (part.get_aabb().size*part.scale).length_squared()<.63:
			continue
		part.material_overlay = stages[stage]
		part.set_instance_shader_parameter("footprint",basis_size)
		ash.append(part)

## A short weld with three falling sparks marks actual repair work.
func weld(b: Building) -> void:
	if welding>0. or not b.zone.active or not b.zone.is_visible_at(b.position):
		return
	welding = .42
	var at := Vector3(sin(GameState.time*2.)*b.size.x*.54,minf(b.height*.56,2.4),b.size.y*1.035)
	var bead := Kit.sphere(self,.14,at,Kit.unshaded("weld_arc",Color("#b7efff"),5.))
	var pulse := bead.create_tween()
	pulse.tween_property(bead,"scale",Vector3.ZERO,.23)
	pulse.tween_callback(bead.queue_free)
	var arc := Kit.omni(self,at,Color("#72beff"),5.5,3.8)
	var flash := arc.create_tween()
	flash.tween_property(arc,"light_energy",0.,.18)
	flash.tween_callback(arc.queue_free)
	for i in 3:
		var c := Kit.unshaded("weld",Color("#ffc979"),3.9)
		var spark := Kit.box(self,Vector3(.056,.22,.056),at,c)
		spark.rotation.z = (i-1)*.64
		var t := spark.create_tween().set_parallel(true)
		t.tween_property(spark,"position:x",at.x+(i-1)*.84,.31)
		t.tween_property(spark,"position:z",at.z+.72,.31)
		t.tween_property(spark,"position:y",at.y-.92,.31).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_property(spark,"scale",Vector3.ZERO,.37)
		t.chain().tween_callback(spark.queue_free)

## One-shot collapse. Temporary fragments travel in ballistic arcs and fade
## into the permanent ruin. No script-side process or physics bodies.
static func collapse(b: Building) -> void:
	var z := b.zone
	if z.fx_root.get_child_count()>=FX.MAX_FX:
		return
	var burst := Node3D.new()
	burst.position = b.position
	z.fx_root.add_child(burst)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([b.type_id,b.cell])
	var r := b.radius
	var light := Kit.omni(burst,Vector3.UP*b.height*.65,Color("#ff923e"),r*4.,r*3.)
	var flash := light.create_tween()
	flash.tween_property(light,"light_energy",0.,.65)
	for i in 5:
		var fire := Node3D.new()
		var radius := rng.randf_range(.4,.86)*r
		fire.position = Vector3(sin(i*TAU/5.),0,cos(i*TAU/5.))*radius
		burst.add_child(fire)
		Plume.add(fire,Vector3.ZERO,r*(2.8+rng.randf()),1.38)
		fire.scale = Vector3.ONE*.1
		var t := fire.create_tween()
		t.tween_property(fire,"scale",Vector3.ONE,rng.randf_range(.18,.42)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_property(fire,"scale",Vector3.ONE*.01,rng.randf_range(1.3,1.82)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var slag := Kit.mat("ruin_slag",Color("#3e3836"),.77,.46)
	var ember := Kit.unshaded("ruin_ember",Color("#ff8c28"),2.6)
	for i in 14:
		var a := rng.randf()*TAU
		var start := Vector3.UP*b.height*.5
		var delta := Vector3(cos(a),0,sin(a))*rng.randf_range(.64,1.36)*r
		var hot := i%3!=0
		var piece := Kit.box(burst,Vector3(.076,.116,.25) if hot else Vector3(.38,.21,.5),start,ember if hot else slag)
		var peak := rng.randf_range(.85,2.8)
		var rise := sqrt(2.*peak/9.8)
		var fall := sqrt(2.*(start.y+peak)/9.8)
		var flight := piece.create_tween().set_parallel(true)
		flight.tween_property(piece,"position:x",delta.x,rise+fall)
		flight.tween_property(piece,"position:z",delta.z,rise+fall)
		flight.tween_property(piece,"rotation",Vector3(a*3.,1.6,7.),rise+fall)
		flight.tween_property(piece,"position:y",start.y+peak,rise).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		flight.tween_property(piece,"position:y",0.,fall).from(start.y+peak).set_delay(rise).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		flight.tween_property(piece,"scale",Vector3.ZERO,.22).set_delay(fall+rise-.22)
	var remove := burst.create_tween()
	remove.tween_interval(2.3)
	remove.tween_callback(burst.queue_free)
