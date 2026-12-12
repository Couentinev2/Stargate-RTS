extends RefCounted
## One shared mesh and shader for every plume. The rising smoke and embers
## animate on the GPU. No new particles or timers are spawned per tick.
static var quad: QuadMesh
static var paint: ShaderMaterial

static func add(parent: Node3D, base: Vector3, height: float, burn: float) -> void:
	if not quad:
		quad = QuadMesh.new()
		paint = ShaderMaterial.new()
		paint.shader = preload("res://shaders/breach_plume.gdshader")
	var m := MeshInstance3D.new()
	m.mesh = quad
	m.material_override = paint
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = base+Vector3.UP*height*.5
	m.scale = Vector3(height*.56,height,1.)
	m.extra_cull_margin = height*.54
	m.visibility_range_end = 166.
	m.set_instance_shader_parameter("burn",burn)
	parent.add_child(m)
