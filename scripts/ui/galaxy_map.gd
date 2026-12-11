class_name GalaxyMap
extends Control
## Full-screen galaxy map: discovered worlds, ownership, gate links, jump-to-planet.

const STAR_SHADER: String = "shader_type canvas_item;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { float a = 0.5; float v = 0.0; for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; } return v; }
float stars(vec2 uv, float scale, float thresh) {
	vec2 g = floor(uv * scale); vec2 f = fract(uv * scale) - 0.5;
	float h = hash(g);
	vec2 o = vec2(hash(g + 3.1), hash(g + 7.7)) - 0.5;
	float d = length(f - o * 0.7);
	float tw = 0.7 + 0.3 * sin(TIME * (1.0 + h * 3.0) + h * 40.0);
	return step(thresh, h) * smoothstep(0.12, 0.0, d) * tw;
}
void fragment() {
	vec2 uv = UV * vec2(1.78, 1.0);
	vec3 col = vec3(0.012, 0.018, 0.035);
	float n = fbm(uv * 2.2 + vec2(TIME * 0.004, 0.0));
	float band = smoothstep(0.55, 0.0, abs((UV.y - 0.5) + (UV.x - 0.5) * 0.35 + (n - 0.5) * 0.25));
	col += vec3(0.10, 0.13, 0.26) * band * n * 1.6;
	col += vec3(0.22, 0.10, 0.20) * band * fbm(uv * 4.0 + 9.0) * 0.5;
	col += vec3(0.9, 0.95, 1.0) * stars(uv, 60.0, 0.86);
	col += vec3(1.0, 0.9, 0.8) * stars(uv + 3.3, 130.0, 0.8) * 0.7;
	col += vec3(0.8, 0.85, 1.0) * stars(uv + 7.1, 260.0, 0.7) * 0.45 * (0.5 + band);
	float vig = smoothstep(1.1, 0.3, length(UV - 0.5));
	COLOR = vec4(col * vig, 0.97);
}"

var hud: Hud
var selected: String = ""
var info_title: Label
var info_sub: Label
var info_body: Label
var info_owner: Label
var view_btn: Button
var dial_btn: Button
var flash: Dictionary = {}
var _t: float = 0.0

func setup(h: Hud) -> void:
	hud = h
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh: Shader = Shader.new()
	sh.code = STAR_SHADER
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = sh
	bg.material = m
	bg.show_behind_parent = true
	add_child(bg)
	var head: Label = UiTheme.heading("GATE NETWORK  -  MILKY WAY", 34)
	head.add_theme_font_override("font", UiTheme.font_stencil())
	head.position = Vector2(40, 64)
	add_child(head)
	var hint: Label = UiTheme.label("Click a world for details. Double-click to view it.  [Tab] or [Esc] closes.", 17, UiTheme.DIM)
	hint.position = Vector2(42, 108)
	add_child(hint)
	var p: PanelContainer = PanelContainer.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	p.offset_left = -440; p.offset_right = -30; p.offset_top = -230; p.offset_bottom = 230
	add_child(p)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	info_title = UiTheme.heading("", 30)
	vb.add_child(info_title)
	info_sub = UiTheme.label("", 16, UiTheme.DIM)
	info_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(info_sub)
	info_owner = UiTheme.label("", 18, UiTheme.TEXT, UiTheme.font_bold())
	vb.add_child(info_owner)
	info_body = UiTheme.label("", 17)
	info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_body.custom_minimum_size = Vector2(380, 200)
	info_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(info_body)
	view_btn = Button.new()
	view_btn.text = "VIEW THIS WORLD"
	view_btn.focus_mode = Control.FOCUS_NONE
	view_btn.pressed.connect(_view)
	vb.add_child(view_btn)
	dial_btn = Button.new()
	dial_btn.text = "DIAL FROM CURRENT GATE"
	dial_btn.focus_mode = Control.FOCUS_NONE
	dial_btn.pressed.connect(_dial)
	vb.add_child(dial_btn)
	var close_btn: Button = Button.new()
	close_btn.text = "CLOSE"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(close)
	vb.add_child(close_btn)

func open() -> void:
	visible = true
	selected = hud.world.active_zone.id
	_sync()
	Audio.play_ui("click", 0.5)

func close() -> void:
	visible = false

func flash_planet(id: String) -> void:
	flash[id] = 6.0

func _pos(id: String) -> Vector2:
	var mp: Array = DataDB.planets[id]["map_pos"]
	var area: Vector2 = Vector2(size.x - 520.0, size.y - 220.0)
	return Vector2(60.0, 150.0) + Vector2(float(mp[0]), float(mp[1])) * area

func _radius(id: String) -> float:
	return float(DataDB.planets[id]["map_radius"]) * clampf(size.y / 1080.0, 0.6, 1.4)

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	for k: String in flash.keys():
		flash[k] = float(flash[k]) - delta
		if float(flash[k]) <= 0.0:
			flash.erase(k)
	queue_redraw()
	_sync()

func _counts(id: String) -> Array:
	var z: PlanetZone = hud.world.zones[id]
	return [z.count_units("tauri"), z.count_units("goauld")]

func _sync() -> void:
	if selected == "":
		return
	var pd: Dictionary = DataDB.planets[selected]
	var st: int = GameState.stage(selected)
	var z: PlanetZone = hud.world.zones[selected]
	if st == GameState.STAGE_UNKNOWN:
		info_title.text = "UNKNOWN WORLD"
		info_sub.text = "No address on file."
		info_owner.text = ""
		info_body.text = "Somewhere out there is a gate we cannot yet dial. Research at the lab, explore ruins, or trace an enemy wormhole to learn its address."
	else:
		info_title.text = str(pd["name"]).to_upper()
		info_sub.text = "%s\n%s  -  %s" % [str(pd.get("subtitle", "")), str(pd.get("designation", "")), UiTheme.stage_text(st)]
		var o: String = GameState.owner_of(selected)
		info_owner.text = "Control: %s" % UiTheme.owner_text(o) if selected != "earth" and not GameState.is_sub(selected) else "Control: Stargate Command"
		info_owner.add_theme_color_override("font_color", UiTheme.owner_color(o))
		var body: String = ""
		if st >= GameState.STAGE_SCOUTED:
			body = str(pd.get("summary", ""))
			var c: Array = _counts(selected)
			body += "\n\nYour forces here: %d" % int(c[0])
			if st >= GameState.STAGE_EXPLORED or int(c[0]) > 0:
				body += "\nHostile forces sighted: %s" % hud.world.threat_text(z)
			if int(pd.get("funding_per_min", 0)) > 0:
				body += "\nHolding this world: +%d Supplies / min" % int(pd["funding_per_min"])
			if pd.has("bonus_text"):
				body += "\nControl bonus: %s%s" % [str(pd["bonus_text"]), "  (active)" if GameState.bonus_faction(selected) == "tauri" else ""]
		else:
			body = "We have the address but no intelligence. Send a MALP (50 Materials) through the gate before committing a team."
		var g: Stargate = z.gate
		if g != null and g.is_busy():
			body += "\n\nGate: " + g.status_text()
		info_body.text = body
	var can_view: bool = selected == "earth" or st >= GameState.STAGE_SCOUTED or z.count_units("tauri") > 0
	view_btn.disabled = not can_view or selected == hud.world.active_zone.id
	dial_btn.disabled = GameState.is_sub(selected) or st < GameState.STAGE_KNOWN or selected == hud.world.active_zone.id or hud.world.active_zone.gate == null or hud.world.active_zone.gate.is_busy() or not hud.controller.can_use_gate(hud.world.active_zone)

func _view() -> void:
	hud.world.jump_to(selected, Vector3.ZERO)
	close()

func _dial() -> void:
	var from: String = hud.world.active_zone.id
	var err: String = hud.world.dial(from, selected, "tauri")
	if err != "" and err != "busy":
		EventBus.alert.emit(err, "error", "", Vector3.ZERO)
	close()

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb: InputEventMouseButton = ev
		var ids: Array = DataDB.planet_order.duplicate()
		if hud.world.area51_open():
			ids.push_front("area51")
		for id: String in ids:
			if mb.position.distance_to(_pos(id)) <= _radius(id) + 8.0:
				selected = id
				Audio.play_ui("click", 0.5)
				_sync()
				if mb.double_click and not view_btn.disabled:
					_view()
				break
		accept_event()

func _draw() -> void:
	var w: World = hud.world
	var f: Font = UiTheme.font_bold()
	# wormhole links
	for id: String in DataDB.planet_order:
		var g: Stargate = (w.zones[id] as PlanetZone).gate
		if g.dest_id != "" and (g.state == Stargate.ST_DIAL or g.state == Stargate.ST_KAWOOSH or g.state == Stargate.ST_OPEN_OUT):
			var a: Vector2 = _pos(id)
			var b: Vector2 = _pos(g.dest_id)
			var col: Color = Color(1.0, 0.45, 0.2) if g.dial_faction == "goauld" else Color(0.45, 0.8, 1.0)
			if g.dial_faction == "goauld" and GameState.stage(id) < GameState.STAGE_KNOWN:
				continue
			draw_line(a, b, Color(col, 0.35), 5.0, true)
			draw_dashed_line(a, b, col, 2.0, 10.0)
			var k: float = fmod(_t * 0.6, 1.0)
			draw_circle(a.lerp(b, k), 5.0, col)
	# Area 51: a sub-location of Earth, linked by the transport route rather than a gate
	if w.area51_open():
		var ea: Vector2 = _pos("earth")
		var ac: Vector2 = _pos("area51")
		var ar: float = _radius("area51")
		draw_dashed_line(ea, ac, Color(UiTheme.BLUE, 0.6), 2.0, 6.0)
		draw_rect(Rect2(ac - Vector2(ar, ar) * 0.7, Vector2(ar, ar) * 1.4), Color(0.55, 0.62, 0.7), true)
		draw_rect(Rect2(ac - Vector2(ar, ar) * 0.7, Vector2(ar, ar) * 1.4), UiTheme.BLUE, false, 2.5)
		if selected == "area51":
			draw_arc(ac, ar + 10.0, _t, _t + 4.5, 32, UiTheme.YELLOW, 2.5, true)
		if w.active_zone.id == "area51":
			draw_string(UiTheme.font_regular(), ac + Vector2(-60, -ar - 10), "VIEWING", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, UiTheme.YELLOW)
		draw_string(f, ac + Vector2(-90, ar + 22), "AREA 51", HORIZONTAL_ALIGNMENT_CENTER, 180, 18, UiTheme.TEXT)
	for id: String in DataDB.planet_order:
		var pd: Dictionary = DataDB.planets[id]
		var st: int = GameState.stage(id)
		var c: Vector2 = _pos(id)
		var r: float = _radius(id)
		var mc: Array = pd["map_color"]
		var base: Color = Color(float(mc[0]), float(mc[1]), float(mc[2]))
		if st == GameState.STAGE_UNKNOWN:
			draw_arc(c, r * 0.7, 0.0, TAU, 40, Color(0.5, 0.56, 0.65, 0.35), 1.5, true)
			draw_string(f, c + Vector2(-6, 9), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.5, 0.56, 0.65, 0.5))
			continue
		if st == GameState.STAGE_KNOWN:
			base = base.lerp(Color(0.3, 0.33, 0.38), 0.7)
		# planet body: glow, disc, terminator shading, highlight
		draw_circle(c, r * 1.25, Color(base, 0.12))
		draw_circle(c, r, base.darkened(0.55))
		draw_circle(c - Vector2(r, r) * 0.12, r * 0.86, base.darkened(0.2))
		draw_circle(c - Vector2(r, r) * 0.26, r * 0.62, base)
		draw_circle(c - Vector2(r, r) * 0.4, r * 0.25, base.lightened(0.25))
		var o: String = GameState.owner_of(id)
		var oc: Color = UiTheme.owner_color(o) if id != "earth" else UiTheme.BLUE
		draw_arc(c, r + 6.0, 0.0, TAU, 48, oc, 3.0, true)
		if o == "contested":
			draw_arc(c, r + 12.0 + sin(_t * 6.0) * 2.0, 0.0, TAU, 48, Color(UiTheme.RED, 0.7), 2.0, true)
		if id == selected:
			draw_arc(c, r + 16.0, _t, _t + 4.5, 32, UiTheme.YELLOW, 2.5, true)
		if id == w.active_zone.id:
			draw_string(UiTheme.font_regular(), c + Vector2(-r, -r - 16), "VIEWING", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 14, UiTheme.YELLOW)
		if flash.has(id):
			var fk: float = fmod(_t * 1.5, 1.0)
			draw_arc(c, r + 10.0 + fk * 40.0, 0.0, TAU, 48, Color(UiTheme.GREEN, 1.0 - fk), 3.0, true)
		draw_string(f, c + Vector2(-120, r + 32), str(pd["name"]).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 240, 24, UiTheme.TEXT)
		var sub: String = UiTheme.owner_text(o) if id != "earth" else "Home"
		draw_string(UiTheme.font_regular(), c + Vector2(-120, r + 52), "%s  -  %s" % [sub, UiTheme.stage_text(st)], HORIZONTAL_ALIGNMENT_CENTER, 240, 15, oc)
		var cnt: Array = _counts(id)
		if int(cnt[0]) > 0:
			draw_string(f, c + Vector2(-120, r + 72), "%d of ours" % int(cnt[0]), HORIZONTAL_ALIGNMENT_CENTER, 240, 15, Color(0.55, 0.82, 1.0))
		var zz: PlanetZone = w.zones[id]
		if zz.combat_timer > 0.0 and (int(cnt[0]) > 0 or id == "earth"):
			draw_texture_rect(Kit.icon("alert"), Rect2(c + Vector2(r * 0.6, -r - 8), Vector2(30, 30)), false, Color(1.0, 0.35, 0.25, 0.6 + 0.4 * sin(_t * 8.0)))
