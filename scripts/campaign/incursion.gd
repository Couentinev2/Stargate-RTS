extends Node3D
## Sékhem is an invulnerable story actor. Only his three escorts participate
## in the simulation, so the garrison never spends an attack on his shield.
const Interior := preload("res://scripts/world/sgc_interior.gd")
const ARRIVAL := "sekhem_arrival"
const ESCAPE := "sekhem_escape"
const RUN_TIME := 1.76
const STAND := 5.8
var gate: Stargate
var model: UnitVisual
var title: Label3D
var shield: MeshInstance3D

func setup(g: Stargate) -> void:
	name = "Sekhem"
	gate = g
	gate.add_child(self)
	gate.visitor = self
	if not GameState.headless:
		_build()
	advance(0.0)

func advance(dt: float) -> void:
	var t := GameState.time - float(GameState.flags[ARRIVAL])
	var fleeing := GameState.flags.has(ESCAPE)
	var path_t := smoothstep(-0.2, 2.3, t)
	var angle := sin(t * 0.9) * 0.15
	if fleeing:
		var retreat := GameState.time - float(GameState.flags[ESCAPE])
		# Turn on the platform, then disappear into the event horizon.
		var start := smoothstep(-0.2, 2.3, t - retreat)
		path_t = start * (1.0 - clampf((retreat - 0.31) / (RUN_TIME - 0.31), 0.0, 1.0))
		angle = lerpf(angle, PI, smoothstep(0.0, 0.46, retreat))
		if retreat >= RUN_TIME and visible:
			visible = false
			gate.splash_at(gate.zone.gate_pos + Vector3.UP * 3.6)
			Audio.play("splash", gate.zone.id, gate.zone.gate_pos, 1.0)
	position.z = lerpf(-0.24, STAND, path_t)
	position.y = Interior.ramp_elevation(position)
	if model == null or not visible: return
	model.rotation.y = angle
	model.animate(dt, path_t < 1.0, false)
	title.visible = position.z > 1.25
	shield.scale = Vector3(1.54, 2.23, 1.54) * (1.0 + sin(t * 4.2) * 0.025)

func _build() -> void:
	model = UnitVisual.new()
	add_child(model)
	model.build("horus_guard", "goauld")
	model.set_tier(3)
	model.scale *= 1.27
	var gold := Kit.unshaded("sekhem_ring", Color("#ffb342"), 1.75)
	Kit.torus(self, 1.13, 1.18, Vector3.UP * 0.10, gold)
	Kit.omni(self, Vector3(0, 2.4, 0.75), Color("#ffba67"), 2.5, 4.4)
	shield = MeshInstance3D.new()
	var bubble := SphereMesh.new()
	bubble.radius = 1.0
	bubble.height = 2.0
	shield.mesh = bubble
	shield.position = Vector3.UP * 1.84
	shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
void fragment(){
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.0);
	float ripple = pow(0.5 + 0.5 * cos(UV.y * 70.0 + TIME * 3.6), 10.0);
	ALBEDO = vec3(1.9, 0.94, 0.22);
	ALPHA = 0.028 + rim * 0.88 + ripple * 0.074;
}
"""
	shield.material_override = mat
	add_child(shield)
	title = Label3D.new()
	title.text = "SÉKHEM  ·  GRAND MAÎTRE"
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.fixed_size = true
	title.pixel_size = 0.0011
	title.font = UiTheme.font_bold()
	title.font_size = 21
	title.outline_size = 9
	title.outline_render_priority = 10
	title.render_priority = 11
	title.outline_modulate = Color("#251007")
	title.modulate = Color("#ffdc92")
	title.position = Vector3.UP * 4.65
	title.no_depth_test = true
	add_child(title)
