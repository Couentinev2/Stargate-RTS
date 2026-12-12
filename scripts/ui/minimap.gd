class_name Minimap
extends Control
## Minimap of the active planet: shaded terrain, fog, entities, camera view, pings.

const FOG_SHADER: String = "shader_type canvas_item;
uniform sampler2D fog_tex : filter_linear, repeat_disable;
void fragment() {
	vec2 f = texture(fog_tex, UV).rg;
	float dark = mix(0.96, 0.36, f.g);
	dark = mix(dark, 0.0, f.r);
	COLOR = vec4(0.026, 0.044, 0.068, dark);
}"

const BIOME_COL: Dictionary = {
	"desert": [Color("60493a"), Color("c29b62")],
	"forest": [Color("263e3a"), Color("75906f")],
	"volcanic": [Color("382c32"), Color("9b776c")],
	"storm": [Color("254653"), Color("839e94")],
	"bunker": [Color("2c4554"), Color("64838a")],
	"nevada": [Color("625445"), Color("b6a584")],
}

const CHART_INK: Color = Color("091521")
const ORE: Color = Color("92f9df")
const KNOWN_RESOURCE: Color = Color("efc87f")

var world: World
var terrain_tex: Dictionary = {}
var fog_rect: ColorRect
var fog_mat: ShaderMaterial
var _overlay: Control
var pings: Array = []      # [zone_id, pos, color, t]
var _down: bool = false

func setup(w: World) -> void:
	world = w
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	fog_rect = ColorRect.new()
	fog_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh: Shader = Shader.new()
	sh.code = FOG_SHADER
	fog_mat = ShaderMaterial.new()
	fog_mat.shader = sh
	fog_rect.material = fog_mat
	fog_rect.show_behind_parent = false
	add_child(fog_rect)
	resized.connect(_layout_chart)
	_layout_chart()
	_overlay = Overlay.new()
	(_overlay as Overlay).mm = self
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	EventBus.active_zone_changed.connect(func(_id: String) -> void: queue_redraw())
	EventBus.ping.connect(func(zid: String, p: Vector3, c: Color) -> void: pings.append([zid, p, c, 2.5]))
	EventBus.alert.connect(func(_t: String, kind: String, zid: String, p: Vector3) -> void:
		if zid != "" and kind == "danger":
			pings.append([zid, p, UiTheme.RED, 4.0]))

func chart() -> Rect2:
	var span: float = maxf(1.0, minf(size.x - 16.0, size.y - 36.0))
	return Rect2(Vector2(floorf((size.x - span) * 0.5), 27.0), Vector2.ONE * span)

func _layout_chart() -> void:
	var rect: Rect2 = chart()
	fog_rect.position = rect.position
	fog_rect.size = rect.size
	queue_redraw()

func _terrain(z: PlanetZone) -> Texture2D:
	if terrain_tex.has(z.id):
		return terrain_tex[z.id]
	var n: int = 160
	var img: Image = Image.create(n, n, false, Image.FORMAT_RGB8)
	var cols: Array = BIOME_COL.get(z.biome, BIOME_COL["bunker"])
	var step: float = z.size / float(n)
	for j: int in n:
		for i: int in n:
			var x: float = -z.half + (float(i) + 0.5) * step
			var y: float = -z.half + (float(j) + 0.5) * step
			var h: float = z.height_at(x, y)
			var hx: float = z.height_at(x + step, y) - h
			var hz: float = z.height_at(x, y - step) - h
			var shade: float = clampf(0.45 + (hx + hz) * 0.19 + h * 0.045, 0.0, 1.0)
			var c: Color = (cols[0] as Color).lerp(cols[1], shade)
			if z.biome == "bunker":
				c = CHART_INK.lightened(0.026) if h > 2.0 else c
			elif h < z.water_level:
				var shore: float = clampf(1.0 - (z.water_level - h) * 0.21, 0.0, 1.0)
				if z.biome == "volcanic":
					c = Color("752c23").lerp(Color("ee8440"), shore)
				else:
					c = Color("173042").lerp(Color("367488"), shore)
			else:
				var contour: float = floorf(h / 1.8)
				if contour != floorf((h + hx) / 1.8) or contour != floorf((h + hz) / 1.8):
					c = c.lerp(UiTheme.DIM if posmod(int(contour), 3) == 0 else CHART_INK, 0.26)
			img.set_pixel(i, j, c)
	var t: ImageTexture = ImageTexture.create_from_image(img)
	terrain_tex[z.id] = t
	return t

func to_map(z: PlanetZone, p: Vector3) -> Vector2:
	var rect: Rect2 = chart()
	return rect.position + Vector2((p.x + z.half) / z.size, (p.z + z.half) / z.size) * rect.size

func to_world(z: PlanetZone, m: Vector2) -> Vector3:
	var rect: Rect2 = chart()
	var point: Vector2 = ((m - rect.position) / rect.size).clamp(Vector2.ZERO, Vector2.ONE)
	return Vector3(point.x * z.size - z.half, 0.0, point.y * z.size - z.half)

func _get_tooltip(at_position: Vector2) -> String:
	var z: PlanetZone = world.active_zone
	if z == null:
		return ""
	for entry: Dictionary in _landmarks(z):
		if at_position.distance_to(to_map(z, entry["target"])) <= 9.0:
			return str(entry["title"])
	return ""

func _landmarks(z: PlanetZone) -> Array[Dictionary]:
	var points: Array[Dictionary] = []
	if world.hud and world.hud.contact:
		var guide: Dictionary=world.hud.contact.waypoint(z.id)
		if not guide.is_empty(): points.append(guide)
	if z.id=="earth" and z.poi.has("north"):
		points.append({"title":"Aile nord · Construction [F12]","target":z.poi.north,"icon":"north"})
	for point: Dictionary in [GalaxyCampaign.suggested_base(world, z.id), GalaxyCampaign.world_lead(world, z.id)]:
		if point.has("target"):
			points.append(point)
	if world.living():
		var id := z.id
		points.append_array(world.operations.landmarks(id))
		if world.echoes.stage in [1,2,3,4,5] and world.echoes.destination()==id:
			var lead := world.echoes.lead(id)
			lead.icon = "signal"
			points.append(lead)
		if world.relief.pending(id):
			points.append({"title":world.relief.dossier(id).title,"target":world.relief.target(id),"icon":"call"})
		var post := world.rivalry.target(id)
		if post != Vector3.ZERO and z.is_explored_at(post):
			points.append({"title":world.rivalry.report(id),"target":post,"icon":"mine"})
		if world.trade.routes.has(id):
			var wagon := world.trade.target(id)
			if z.is_visible_at(wagon):
				points.append({"title":world.trade.report(id),"target":wagon,"icon":"wagon"})
	return points

func _process(delta: float) -> void:
	var i: int = pings.size() - 1
	while i >= 0:
		pings[i][3] = float(pings[i][3]) - delta
		if float(pings[i][3]) <= 0.0:
			pings.remove_at(i)
		i -= 1
	_overlay.queue_redraw()

func _draw() -> void:
	var z: PlanetZone = world.active_zone
	if z == null:
		return
	var rect: Rect2 = chart()
	draw_rect(Rect2(Vector2.ZERO, size), UiTheme.NAVY)
	draw_texture_rect(_terrain(z), rect, false)
	fog_mat.set_shader_parameter("fog_tex", z.fog_tex)
	draw_string(UiTheme.font_bold(), Vector2(rect.position.x, 19), tr(UiTheme.world_name(z.id)).to_upper(),
		HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 40.0, 17, UiTheme.TEXT)
	draw_string(UiTheme.font_bold(), Vector2(rect.end.x - 14.0, 19), "N",
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, UiTheme.BLUE)
	var compass: Vector2 = Vector2(rect.end.x - 25.0, 14)
	draw_colored_polygon(PackedVector2Array([compass + Vector2(0, -4), compass + Vector2(3, 3), compass + Vector2(-3, 3)]), UiTheme.BLUE)

func _gui_input(ev: InputEvent) -> void:
	var z: PlanetZone = world.active_zone
	if z == null:
		return
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev
		var in_chart: bool = chart().has_point(mb.position)
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and in_chart and world.controller.mode=="patrol":
				world.controller._patrol(to_world(z,mb.position),mb.shift_pressed)
				accept_event()
				return
			_down = mb.pressed and in_chart
			if _down:
				world.cam.focus_on(to_world(z, mb.position))
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and in_chart:
			var c: PlayerController = world.controller
			if c.mode=="patrol": c.cancel_mode()
			elif not c.own_units().is_empty():
				c._order_move(z.clamp_pos(to_world(z, mb.position)), mb.shift_pressed, false)
		accept_event()
	elif ev is InputEventMouseMotion and _down:
		world.cam.focus_on(to_world(z, (ev as InputEventMouseMotion).position))


class Overlay extends Control:
	var mm: Minimap

	func _ready() -> void:
		mm.resized.connect(_layout)
		_layout()

	func _layout() -> void:
		var rect: Rect2 = mm.chart()
		position = rect.position
		size = rect.size
		clip_contents = true

	func _point(z: PlanetZone, p: Vector3) -> Vector2:
		return mm.to_map(z, p) - position

	func _diamond(p: Vector2, r: float, c: Color) -> void:
		var pts: PackedVector2Array = PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
		draw_colored_polygon(pts, c)
		pts.append(pts[0])
		draw_polyline(pts, CHART_INK, 1.0, true)

	func _draw() -> void:
		var z: PlanetZone = mm.world.active_zone
		if z == null:
			return
		var grid: Color = Color(UiTheme.BLUE, 0.12)
		for i: int in range(1, 6):
			var px: float = floorf(size.x * i / 6.0)
			var py: float = floorf(size.y * i / 6.0)
			draw_line(Vector2(px, 0.0), Vector2(px, size.y), grid, 1.0)
			draw_line(Vector2(0.0, py), Vector2(size.x, py), grid, 1.0)
		for r: Node3D in z.resources:
			if r.seen and r.amount > 0.0 and r.kind == "naquadah":
				_diamond(_point(z, r.position), 3.0, ORE)
			elif r.seen and r.amount > 0.0 and r.kind != "materials":
				draw_circle(_point(z, r.position), 1.7, KNOWN_RESOURCE, true, -1.0, true)
		for b: Building in z.buildings:
			if not b.alive or not (b.seen or b.faction == "tauri"):
				continue
			var extent: Vector2 = (Vector2(b.size) * 0.65 + Vector2.ONE * 3.0).clamp(Vector2.ONE * 5.0, Vector2.ONE * 10.0)
			var marker: Rect2 = Rect2(_point(z, b.position) - extent * 0.5, extent)
			var color: Color = _col(b.faction)
			draw_rect(marker.grow(1.0), CHART_INK)
			draw_rect(marker, Color(color, 0.48))
			draw_rect(marker, color, false)
		for u: Unit in z.units:
			if not u.alive or not (u.faction == "tauri" or z.is_visible_at(u.position)):
				continue
			var pos: Vector2 = _point(z, u.position)
			draw_circle(pos, 3.0, CHART_INK, true, -1.0, true)
			draw_circle(pos, 2.0, _col(u.faction), true, -1.0, true)
			if u.def.get("hero",false): _diamond(pos,3.6,UiTheme.YELLOW)
			if u.selected and u.cur.has("patrol"):
				draw_line(_point(z,u.cur.origin),_point(z,u.cur.pos),Color(UiTheme.BLUE,.75),1.4,true)
			if u.selected:
				draw_arc(pos, 4.4, 0.0, TAU, 12, UiTheme.TEXT, 1.0, true)
		# artifacts: gold diamonds once the spot has been explored (always while we carry one)
		for a: Artifact in z.artifacts:
			if not a.alive:
				continue
			var mine: bool = a.carrier != null and is_instance_valid(a.carrier) and a.carrier.faction == "tauri"
			if not mine and not z.is_explored_at(a.position):
				continue
			var ap: Vector2 = _point(z, a.position)
			var col: Color = Color(0.6, 0.6, 0.6) if a.wreck else a.color().lightened(0.2)
			var pulse: float = 3.2 + sin(float(Time.get_ticks_msec()) * 0.006) * 0.8
			_diamond(ap, pulse, col)
		for entry: Dictionary in mm._landmarks(z):
			var location: Vector2 = _point(z, entry["target"])
			match entry.get("icon",""):
				"guide":
					_diamond(location,8.,UiTheme.GOLD)
					_diamond(location,4.,CHART_INK)
					continue
				"north":
					draw_rect(Rect2(location-Vector2(11,5),Vector2(22,10)),UiTheme.GOLD,false,1.5)
					continue
				"signal":
					draw_circle(location,7.,CHART_INK)
					draw_circle(location,3.,Color("#79eaf2"))
					draw_circle(location,6.,Color("#79eaf2"),false,1.35,true)
					continue
				"call":
					_diamond(location,8.5,UiTheme.GOLD)
					draw_line(location+Vector2(0,-4),location+Vector2(0,1),CHART_INK,2.)
					draw_circle(location+Vector2(0,3),1.1,CHART_INK)
					continue
				"mine":
					draw_line(location,location-Vector2(0,11),CHART_INK,3.)
					draw_colored_polygon(PackedVector2Array([location+Vector2(1,-11),location+Vector2(9,-8),location+Vector2(1,-5)]),ORE)
					continue
				"hostile":
					_diamond(location,9.,CHART_INK)
					_diamond(location,7.,UiTheme.RED)
					_diamond(location,3.,CHART_INK)
					continue
				"wagon":
					draw_rect(Rect2(location-Vector2(5,3),Vector2(10,6)),CHART_INK)
					draw_rect(Rect2(location-Vector2(4,2),Vector2(8,4)),UiTheme.GOLD)
					for offset: int in [-3,3]:
						draw_circle(location+Vector2(offset,3),1.3,UiTheme.TEXT)
					continue
			draw_circle(location, 7.0, Color(CHART_INK, 0.85), true, -1.0, true)
			draw_circle(location, 6.0, UiTheme.GOLD, false, 1.5, true)
			draw_circle(location, 2.0, UiTheme.GOLD, true, -1.0, true)
		# gate
		var g: Vector2 = _point(z, z.gate_pos)
		var gate: Stargate = z.gate
		if gate != null:
			var gc: Color = UiTheme.BLUE if gate.is_open() else UiTheme.GOLD
			if gate.state == Stargate.ST_INCOMING or gate.state == Stargate.ST_OPEN_IN:
				gc = UiTheme.RED
			draw_circle(g, 6.5, Color(CHART_INK, 0.85), true, -1.0, true)
			draw_arc(g, 5.2, 0.0, TAU, 22, gc, 1.8, true)
			var tick: Vector2 = Vector2(z.gate_dir.x, z.gate_dir.z)
			draw_line(g + tick * 7, g + tick * 10, gc, 1.5, true)
		else:
			draw_rect(Rect2(g - Vector2(4, 4), Vector2(8, 8)), Color(0.95, 0.78, 0.15), false, 2.0)   # transport pad
		# camera footprint
		var vp: Vector2 = get_viewport_rect().size
		var pts: PackedVector2Array = PackedVector2Array()
		for corner: Vector2 in [Vector2(0, 0), Vector2(vp.x, 0), Vector2(vp.x, vp.y), Vector2(0, vp.y)]:
			pts.append(_point(z, mm.world.cam.ground_at(corner)))
		for outline: PackedVector2Array in Geometry2D.intersect_polygons(pts, PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])):
			draw_colored_polygon(outline, Color(UiTheme.BLUE, 0.095))
			outline.append(outline[0])
			draw_polyline(outline, Color(UiTheme.BLUE, 0.92), 1.0, true)
		for p: Array in mm.pings:
			if str(p[0]) == z.id:
				var t: float = float(p[3])
				var rad: float = 5.0 + fmod(t, 0.8) * 16.0
				var pc: Color = p[2]
				pc.a = clampf(t, 0.0, 1.0)
				draw_arc(_point(z, p[1]), rad, 0.0, TAU, 20, pc, 2.0, true)
		draw_rect(Rect2(Vector2.ZERO, size), UiTheme.LINE, false, 1.0)

	func _col(f: String) -> Color:
		match f:
			"tauri": return UiTheme.BLUE
			"goauld": return UiTheme.RED
			"allied": return UiTheme.GREEN
		return Color(0.9, 0.85, 0.6)
