class_name Minimap
extends Control
## Minimap of the active planet: shaded terrain, fog, entities, camera view, pings.

const FOG_SHADER: String = "shader_type canvas_item;
uniform sampler2D fog_tex : filter_linear, repeat_disable;
void fragment() {
	vec2 f = texture(fog_tex, UV).rg;
	float dark = mix(0.96, 0.45, f.g);
	dark = mix(dark, 0.0, f.r);
	COLOR = vec4(0.01, 0.015, 0.03, dark);
}"

const BIOME_COL: Dictionary = {
	"desert": [Color(0.62, 0.5, 0.3), Color(0.86, 0.72, 0.46)],
	"forest": [Color(0.16, 0.27, 0.13), Color(0.4, 0.5, 0.26)],
	"volcanic": [Color(0.13, 0.11, 0.11), Color(0.42, 0.34, 0.3)],
	"storm": [Color(0.14, 0.2, 0.2), Color(0.4, 0.5, 0.46)],
	"bunker": [Color(0.2, 0.21, 0.22), Color(0.42, 0.43, 0.44)],
	"nevada": [Color(0.6, 0.52, 0.4), Color(0.86, 0.78, 0.64)],
}

var world: World
var terrain_tex: Dictionary = {}
var fog_rect: ColorRect
var fog_mat: ShaderMaterial
var pings: Array = []      # [zone_id, pos, color, t]
var _down: bool = false

func setup(w: World) -> void:
	world = w
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	fog_rect = ColorRect.new()
	fog_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fog_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh: Shader = Shader.new()
	sh.code = FOG_SHADER
	fog_mat = ShaderMaterial.new()
	fog_mat.shader = sh
	fog_rect.material = fog_mat
	fog_rect.show_behind_parent = false
	add_child(fog_rect)
	var over: Control = Overlay.new()
	(over as Overlay).mm = self
	over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(over)
	EventBus.ping.connect(func(zid: String, p: Vector3, c: Color) -> void: pings.append([zid, p, c, 2.5]))
	EventBus.alert.connect(func(_t: String, kind: String, zid: String, p: Vector3) -> void:
		if zid != "" and kind == "danger":
			pings.append([zid, p, UiTheme.RED, 4.0]))

func _terrain(z: PlanetZone) -> Texture2D:
	if terrain_tex.has(z.id):
		return terrain_tex[z.id]
	var n: int = 128
	var img: Image = Image.create(n, n, false, Image.FORMAT_RGB8)
	var cols: Array = BIOME_COL.get(z.biome, BIOME_COL["bunker"])
	var step: float = z.size / float(n)
	for j: int in n:
		for i: int in n:
			var x: float = -z.half + (float(i) + 0.5) * step
			var y: float = -z.half + (float(j) + 0.5) * step
			var h: float = z.height_at(x, y)
			var hx: float = z.height_at(x + step, y) - h
			var hz: float = z.height_at(x, y + step) - h
			var shade: float = clampf(0.55 + (hx - hz) * 0.35 + h * 0.02, 0.0, 1.0)
			var c: Color = (cols[0] as Color).lerp(cols[1], shade)
			if h < z.water_level:
				c = Color(0.9, 0.35, 0.08) if z.biome == "volcanic" else Color(0.12, 0.26, 0.36)
			elif z.cell_blocked(z.cell_of(Vector3(x, 0, y))) and z.biome == "bunker":
				c = Color(0.09, 0.09, 0.1)
			img.set_pixel(i, j, c)
	var t: ImageTexture = ImageTexture.create_from_image(img)
	terrain_tex[z.id] = t
	return t

func to_map(z: PlanetZone, p: Vector3) -> Vector2:
	return Vector2((p.x + z.half) / z.size, (p.z + z.half) / z.size) * size

func to_world(z: PlanetZone, m: Vector2) -> Vector3:
	return Vector3(m.x / size.x * z.size - z.half, 0.0, m.y / size.y * z.size - z.half)

func _process(delta: float) -> void:
	var i: int = pings.size() - 1
	while i >= 0:
		pings[i][3] = float(pings[i][3]) - delta
		if float(pings[i][3]) <= 0.0:
			pings.remove_at(i)
		i -= 1
	queue_redraw()
	for c: Node in get_children():
		(c as CanvasItem).queue_redraw()

func _draw() -> void:
	var z: PlanetZone = world.active_zone
	if z == null:
		return
	draw_texture_rect(_terrain(z), Rect2(Vector2.ZERO, size), false)
	fog_mat.set_shader_parameter("fog_tex", z.fog_tex)

func _gui_input(ev: InputEvent) -> void:
	var z: PlanetZone = world.active_zone
	if z == null:
		return
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_down = mb.pressed
			if mb.pressed:
				world.cam.focus_on(to_world(z, mb.position))
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var c: PlayerController = world.controller
			if not c.own_units().is_empty():
				c._order_move(z.clamp_pos(to_world(z, mb.position)), mb.shift_pressed, false)
		accept_event()
	elif ev is InputEventMouseMotion and _down:
		world.cam.focus_on(to_world(z, (ev as InputEventMouseMotion).position))


class Overlay extends Control:
	var mm: Minimap
	func _draw() -> void:
		var z: PlanetZone = mm.world.active_zone
		if z == null:
			return
		for r: Node3D in z.resources:
			if r.seen and r.amount > 0.0 and r.kind != "materials":
				var col: Color = Color(0.3, 0.95, 0.8) if r.kind == "naquadah" else Color(0.95, 0.85, 0.4)
				draw_rect(Rect2(mm.to_map(z, r.position) - Vector2(1.5, 1.5), Vector2(3, 3)), col)
		for b: Building in z.buildings:
			if not b.alive or not (b.seen or b.faction == "tauri"):
				continue
			var s: float = 3.0 + float(b.size.x)
			draw_rect(Rect2(mm.to_map(z, b.position) - Vector2(s, s) * 0.5, Vector2(s, s)), _col(b.faction))
		for u: Unit in z.units:
			if not u.alive or not (u.faction == "tauri" or z.is_visible_at(u.position)):
				continue
			draw_circle(mm.to_map(z, u.position), 2.0, _col(u.faction))
		# artifacts: gold diamonds once the spot has been explored (always while we carry one)
		for a: Artifact in z.artifacts:
			if not a.alive:
				continue
			var mine: bool = a.carrier != null and is_instance_valid(a.carrier) and a.carrier.faction == "tauri"
			if not mine and not z.is_explored_at(a.position):
				continue
			var ap: Vector2 = mm.to_map(z, a.position)
			var col: Color = Color(0.6, 0.6, 0.6) if a.wreck else a.color().lightened(0.2)
			var pulse: float = 3.2 + sin(float(Time.get_ticks_msec()) * 0.006) * 0.8
			draw_colored_polygon(PackedVector2Array([ap + Vector2(0, -pulse), ap + Vector2(pulse, 0), ap + Vector2(0, pulse), ap + Vector2(-pulse, 0)]), col)
			draw_polyline(PackedVector2Array([ap + Vector2(0, -pulse - 1), ap + Vector2(pulse + 1, 0), ap + Vector2(0, pulse + 1), ap + Vector2(-pulse - 1, 0), ap + Vector2(0, -pulse - 1)]), Color(0, 0, 0, 0.7), 1.0)
		# gate
		var g: Vector2 = mm.to_map(z, z.gate_pos)
		var gate: Stargate = z.gate
		if gate != null:
			var gc: Color = Color(0.5, 0.8, 1.0) if gate.is_open() else Color(0.85, 0.88, 0.92)
			if gate.state == Stargate.ST_INCOMING or gate.state == Stargate.ST_OPEN_IN:
				gc = UiTheme.RED
			draw_arc(g, 5.0, 0.0, TAU, 16, gc, 2.0, true)
		else:
			draw_rect(Rect2(g - Vector2(4, 4), Vector2(8, 8)), Color(0.95, 0.78, 0.15), false, 2.0)   # transport pad
		# camera footprint
		var vp: Vector2 = get_viewport_rect().size
		var pts: PackedVector2Array = PackedVector2Array()
		for corner: Vector2 in [Vector2(0, 0), Vector2(vp.x, 0), Vector2(vp.x, vp.y), Vector2(0, vp.y)]:
			pts.append(mm.to_map(z, mm.world.cam.ground_at(corner)))
		pts.append(pts[0])
		draw_polyline(pts, Color(1, 1, 1, 0.85), 1.2, true)
		for p: Array in mm.pings:
			if str(p[0]) == z.id:
				var t: float = float(p[3])
				var rad: float = 5.0 + fmod(t, 0.8) * 16.0
				var pc: Color = p[2]
				pc.a = clampf(t, 0.0, 1.0)
				draw_arc(mm.to_map(z, p[1]), rad, 0.0, TAU, 20, pc, 2.0, true)
		draw_rect(Rect2(Vector2.ZERO, size), UiTheme.LINE, false, 1.0)

	func _col(f: String) -> Color:
		match f:
			"tauri": return Color(0.35, 0.75, 1.0)
			"goauld": return Color(1.0, 0.35, 0.2)
			"allied": return UiTheme.GREEN
		return Color(0.9, 0.85, 0.6)
