extends Node3D
## Inbound activation. The red light runs around the casting, then the
## pressure front crosses the ramp when the incoming connection stabilises.
var _wash: OmniLight3D
var _wave: ShaderMaterial
var _vapour: CPUParticles3D

static func seen(z: PlanetZone, p: Vector3) -> bool:
	return not GameState.headless and z.active and (z.reveal_all or z.is_visible_at(p))

func setup(rig: Node3D) -> void:
	name = "Inbound"
	rig.add_child(self)
	_wash = Kit.omni(self,Vector3(0,4.4,2.1),Color("#ff3d18"),1.,13.)
	var corona := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(13.,13.)
	corona.mesh = plane
	corona.position = Vector3(0,4.7,.52)
	corona.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wave = ShaderMaterial.new()
	_wave.shader = preload("res://scripts/fx/incoming.gdshader")
	corona.material_override = _wave
	add_child(corona)
	_vapour = CPUParticles3D.new()
	add_child(_vapour)
	_vapour.emitting = false
	_vapour.position = Vector3(0,2.6,.77)
	_vapour.one_shot = true
	_vapour.amount = 36 if Settings.graphics>=1 else 16
	_vapour.lifetime = 2.35
	_vapour.explosiveness = .78
	_vapour.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_vapour.emission_box_extents = Vector3(2.3,.7,.3)
	_vapour.direction = Vector3(0,-.14,1)
	_vapour.spread = 31.
	_vapour.initial_velocity_min = 2.8
	_vapour.initial_velocity_max = 6.8
	_vapour.gravity = Vector3(0,-.26,0)
	_vapour.damping_min = 1.6
	_vapour.damping_max = 2.1
	_vapour.scale_amount_min = 1.7
	_vapour.scale_amount_max = 3.5
	var puff := QuadMesh.new()
	var mist := ShaderMaterial.new()
	mist.shader = preload("res://scripts/fx/condensation.gdshader")
	puff.material = mist
	_vapour.mesh = puff
	_vapour.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.,.12,.56,1.])
	gradient.colors = PackedColorArray([Color(1.,1.,1.,0.),Color(1.,1.,1.,.42),Color(.42,.78,.95,.22),Color(.25,.65,1.,0.)])
	_vapour.color_ramp = gradient

func advance(elapsed: float, phase: float, intensity: float) -> void:
	_wave.set_shader_parameter("phase",phase)
	_wave.set_shader_parameter("elapsed",elapsed)
	_wave.set_shader_parameter("power",intensity)
	_wash.light_energy = (4.9 + 4.3*sin(elapsed*8.73)) * intensity

func burst() -> void:
	if not _vapour.emitting:
		_vapour.restart()
		_vapour.emitting = true
