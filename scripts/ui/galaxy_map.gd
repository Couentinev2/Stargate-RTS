class_name GalaxyMap
extends Control
## Strategic atlas for gate destinations, ground intelligence, diplomacy and fleet movement.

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
	COLOR = vec4(col * vig, 1.0);
}"

const PLANET_SHADER: Shader = preload("res://shaders/atlas_planet.gdshader")
const ACCENT: Color = Color("#e7be77")
const SIGNAL: Color = Color("#83c6e2")
const GRID: Color = Color(0.37, 0.61, 0.76, 0.13)
const BORDER: Color = Color("#294351")
const DOOR_ROUTE: Color = Color("#7dcfe9")
const FLEET_ROUTE: Color = Color("#d7b5fe")
const FACTION_TAURI: String = "tauri"

var hud: Hud
var selected: String = ""
var hovered: String = ""
var scroller: ScrollContainer
var _probe_origin := ""
var expedition_button: Button
var mission := preload("res://scripts/ui/deep_panel.gd").new()
var signal_btn: Button
var quest: VBoxContainer
var quest_head: Label
var quest_text: Label
var quest_site: Button
var quest_bell: Button
var quest_lab: Button
var dispatch_btn: Button
var reports: VBoxContainer
var raid_info: Label
var raid_button: Button
var dispatch: VBoxContainer
var dispatch_title: Label
var dispatch_body: Label
var dispatch_primary: Button
var dispatch_secondary: Button
var dispatch_reach: Button
var dispatch_blocked: Label
var routes_info: Label
var routes_btn: Button
var conflict_info: Label
var conflict_btn: Button
var info_kicker: Label
var info_title: Label
var info_owner: Label
var info_summary: Label
var lead_label: Label
var lead_btn: Button
var base_btn: Button
var info_surface: Label
var info_orbit: Label
var info_count: Label
var accord_section: VBoxContainer
var accord_title: Label
var accord_body: Label
var accord_move: Button
var accord_sign: Button
var view_btn: Button
var dial_btn: Button
var probe_btn: Button
var warp_btn: Button
var fleet_select: OptionButton
var fleet_status: Label
var side_panel: PanelContainer
var flash: Dictionary = {}
var _t: float = 0.0
var _next_refresh: float = 0.0
var _body_nodes: Dictionary = {}
var _reading: Dictionary = {}
var _ship_ids: Array[int] = []
var _selected_ship_id: int = -1
var _active_accord: Dictionary = {}
var _active_lead: Dictionary = {}
var _suggested_base: Dictionary = {}


func setup(h: Hud) -> void:
	hud = h
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func() -> void: hovered = "")
	resized.connect(_layout)

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader: Shader = Shader.new()
	shader.code = STAR_SHADER
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	bg.material = material
	bg.show_behind_parent = true
	add_child(bg)

	for id: String in DataDB.planet_order:
		_add_globe(id)
	_add_globe("area51")

	var header: VBoxContainer = VBoxContainer.new()
	header.position = Vector2(54, 42)
	header.add_theme_constant_override("separation", 1)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(header)
	header.add_child(UiTheme.label("VOIE LACTÉE", 16, SIGNAL, UiTheme.font_bold()))
	header.add_child(UiTheme.label("Atlas galactique", 52, UiTheme.TEXT, UiTheme.font_bold()))
	var close_btn: Button = _button(self, "Fermer  [Échap]", close)
	close_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	close_btn.offset_left = -200
	close_btn.offset_right = -46
	close_btn.offset_top = 66
	close_btn.offset_bottom = 114

	dispatch_btn = _button(self,"Appels locaux",_next_call,true)
	dispatch_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	dispatch_btn.offset_left = -454
	dispatch_btn.offset_right = -218
	dispatch_btn.offset_top = 66
	dispatch_btn.offset_bottom = 114
	dispatch_btn.hide()
	signal_btn = _button(self,"Signal",_next_signal,true)
	signal_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	signal_btn.offset_left = -755
	signal_btn.offset_right = -472
	signal_btn.offset_top = 66
	signal_btn.offset_bottom = 114
	signal_btn.hide()
	side_panel = PanelContainer.new()
	side_panel.add_theme_stylebox_override("panel", UiTheme.box(Color("#0c1724"), BORDER, 1, 5, 22))
	add_child(side_panel)
	side_panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	side_panel.offset_top = 142
	side_panel.offset_bottom = -110
	scroller = ScrollContainer.new()
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_panel.add_child(scroller)
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 7)
	scroller.add_child(column)

	info_kicker = _label("", 16, SIGNAL, UiTheme.font_bold())
	column.add_child(info_kicker)
	info_title = _label("", 40, UiTheme.TEXT, UiTheme.font_bold())
	column.add_child(info_title)
	info_owner = _label("", 20, ACCENT, UiTheme.font_bold())
	column.add_child(info_owner)
	info_summary = _label("", 19, UiTheme.DIM)
	column.add_child(info_summary)
	info_surface = _label("", 18)
	column.add_child(info_surface)
	info_orbit = _label("", 18, FLEET_ROUTE)
	column.add_child(info_orbit)
	var visit: GridContainer = GridContainer.new()
	visit.columns = 2
	visit.add_theme_constant_override("h_separation", 8)
	column.add_child(visit)
	view_btn = _button(visit, "Vue au sol", _view)
	view_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dial_btn = _button(visit, "Ouvrir la Porte", _dial, true)
	dial_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	probe_btn = _button(column, "Envoyer une sonde MALP", _probe)
	quest = VBoxContainer.new()
	column.add_child(quest)
	quest.add_theme_constant_override("separation", 6)
	quest.add_child(HSeparator.new())
	quest_head = _label("",22,SIGNAL,UiTheme.font_bold())
	quest.add_child(quest_head)
	quest_text = _label("",18)
	quest.add_child(quest_text)
	quest_site = _button(quest,"Repérer le signal",_locate.bind("echoes"))
	quest_bell = _button(quest,"Eydis · +5 par convoi de Cimméria",_decide.bind(true),true)
	quest_lab = _button(quest,"SGC · visibilité des MALP +14 m",_decide.bind(false))
	dispatch = VBoxContainer.new()
	column.add_child(dispatch)
	dispatch.add_theme_constant_override("separation", 6)
	dispatch.add_child(HSeparator.new())
	dispatch_title = _label("",22,ACCENT,UiTheme.font_bold())
	dispatch.add_child(dispatch_title)
	dispatch_body = _label("",18)
	dispatch.add_child(dispatch_body)
	dispatch_primary = _button(dispatch,"",_answer.bind(false),true)
	dispatch_blocked = _label("",17,ACCENT)
	dispatch.add_child(dispatch_blocked)
	dispatch_secondary = _button(dispatch,"",_answer.bind(true))
	dispatch_reach = _button(dispatch,"Repérer sur place",_locate.bind("aid"))
	dispatch.add_child(HSeparator.new())
	base_btn = _button(column, "Repérer le site de l’avant-poste", _view_base)
	lead_label = _label("", 18, SIGNAL)
	column.add_child(lead_label)
	lead_btn = _button(column, "Repérer le lieu", _view_lead)

	reports = VBoxContainer.new()
	column.add_child(reports)
	reports.add_theme_constant_override("separation", 6)
	reports.add_child(HSeparator.new())
	reports.add_child(_label("Rapports du terrain",22,ACCENT,UiTheme.font_bold()))
	routes_info = _label("",18)
	raid_info=_label("",18,UiTheme.GOLD)
	reports.add_child(raid_info)
	raid_button=_button(reports,"Missions de Valmont   [O]",func() -> void:
		close()
		hud.missions.open(selected))
	reports.add_child(routes_info)
	routes_btn = _button(reports,"Localiser la caravane civile",_locate.bind("trade"))
	conflict_info = _label("",18)
	reports.add_child(conflict_info)
	conflict_btn = _button(reports,"Localiser le gisement",_locate.bind("rivalry"))
	accord_section = VBoxContainer.new()
	accord_section.add_theme_constant_override("separation", 5)
	column.add_child(accord_section)
	accord_section.add_child(HSeparator.new())
	accord_title = _label("", 22, ACCENT, UiTheme.font_bold())
	accord_section.add_child(accord_title)
	accord_body = _label("", 18, UiTheme.TEXT)
	accord_section.add_child(accord_body)
	var accord_actions: GridContainer = GridContainer.new()
	accord_actions.columns = 2
	accord_actions.add_theme_constant_override("h_separation", 8)
	accord_section.add_child(accord_actions)
	accord_move = _button(accord_actions, "Point de rencontre", _view_accord)
	accord_move.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	accord_sign = _button(accord_actions, "Conclure l’accord", _sign_accord, true)
	accord_sign.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	column.add_child(HSeparator.new())
	column.add_child(_label("Flotte Tau’ri", 22, ACCENT, UiTheme.font_bold()))
	fleet_select = OptionButton.new()
	fleet_select.focus_mode = Control.FOCUS_NONE
	fleet_select.custom_minimum_size.y = 38
	fleet_select.add_theme_stylebox_override("normal", UiTheme.box(Color("#142637"), BORDER, 1, 3, 7))
	fleet_select.add_theme_stylebox_override("hover", UiTheme.box(Color("#20394b"), SIGNAL, 1, 3, 7))
	fleet_select.item_selected.connect(_pick_ship)
	column.add_child(fleet_select)
	fleet_status = _label("", 18, UiTheme.DIM)
	column.add_child(fleet_status)
	warp_btn = _button(column, "Sauter vers ce monde", _warp, true)

	var footer: VBoxContainer = VBoxContainer.new()
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	footer.offset_left = 54
	footer.offset_top = -91
	footer.add_theme_constant_override("separation", 1)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(footer)
	info_count = UiTheme.label("", 17, SIGNAL, UiTheme.font_bold())
	footer.add_child(info_count)
	footer.add_child(UiTheme.label("Sélection d’un monde au clic • Vue au sol au double-clic • [Tab] fermer", 17, UiTheme.DIM))
	expedition_button=_button(self,"Expédition",_open_mission,true)
	expedition_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	expedition_button.offset_top=66
	expedition_button.offset_bottom=114
	expedition_button.hide()
	mission.setup(self,hud.world)
	_layout()

func _open_mission() -> void:
	if mission.visible:
		mission.hide()
	else:
		mission.present(1 if hud.world.deep.available(1) else 0)
	_refresh()


func _label(value: String, font_size: int, color: Color = UiTheme.TEXT, font: Font = null) -> Label:
	var label: Label = UiTheme.label(value, font_size, color, font)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _button(parent: Control, value: String, action: Callable, primary: bool = false) -> Button:
	var button: Button = Button.new()
	button.text = value
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 40
	button.add_theme_stylebox_override("normal", UiTheme.box(Color("#244254") if primary else Color("#142637"), SIGNAL if primary else BORDER, 1, 3, 7))
	button.add_theme_stylebox_override("hover", UiTheme.box(Color("#295069"), ACCENT, 1, 3, 7))
	button.add_theme_stylebox_override("pressed", UiTheme.box(Color("#2f5970"), ACCENT, 2, 3, 7))
	button.add_theme_stylebox_override("disabled", UiTheme.box(Color("#111d29"), BORDER.darkened(0.35), 1, 3, 7))
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _add_globe(id: String) -> void:
	var globe: ColorRect = ColorRect.new()
	globe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sphere: ShaderMaterial = ShaderMaterial.new()
	sphere.shader = PLANET_SHADER
	var planet: Dictionary = DataDB.planets[id]
	var rgb: Array = planet["map_color"]
	var tint: Color = Color(float(rgb[0]), float(rgb[1]), float(rgb[2]))
	var climates: Dictionary = {
		"bunker": Vector3(0.55, 0.85, 0.7),
		"desert": Vector3(0.05, 0.2, 0.0),
		"forest": Vector3(0.43, 0.53, 0.24),
		"volcanic": Vector3(0.02, 0.44, 0.0),
		"storm": Vector3(0.57, 0.95, 0.65),
	}
	var climate: Vector3 = climates.get(str(planet["biome"]), Vector3.ZERO)
	const Offworld := preload("res://scripts/world/offworld.gd")
	if Offworld.LANDS.has(id):
		var land: Array = Offworld.LANDS[id]
		tint = Color(land[5])
		climate = land[6]
		sphere.set_shader_parameter("world", land[0])
	elif id == "earth":
		tint = Color("#76a376")
	sphere.set_shader_parameter("tint", tint)
	sphere.set_shader_parameter("seed", float(absi(id.hash()) % 113))
	sphere.set_shader_parameter("water", climate.x)
	sphere.set_shader_parameter("clouds", climate.y)
	sphere.set_shader_parameter("ice", climate.z)
	globe.material = sphere
	globe.hide()
	_body_nodes[id] = globe
	add_child(globe)


func _layout() -> void:
	if side_panel == null:
		return
	side_panel.offset_left = -clampf(size.x * 0.258, 410.0, 530.0)
	side_panel.offset_right = -46
	for id: String in _body_nodes:
		var globe: ColorRect = _body_nodes[id]
		var diameter: float = _radius(id) * 2.18
		globe.size = Vector2.ONE * diameter
		globe.position = _pos(id) - globe.size * 0.5
	queue_redraw()


func open() -> void:
	show()
	selected = hud.world.active_zone.id
	scroller.scroll_vertical = 0
	hovered = ""
	if not hud.controller.sel_ship.is_empty():
		_selected_ship_id = int(hud.controller.sel_ship["uid"])
	_refresh()
	Audio.play_ui("click", 0.5)


func close() -> void:
	mission.hide()
	info_count.get_parent().show()
	hide()


func flash_planet(id: String) -> void:
	flash[id] = 6.0


func _chart() -> Rect2:
	return Rect2(54.0, 142.0, size.x + side_panel.offset_left - 78.0, size.y - 252.0)


func _pos(id: String) -> Vector2:
	var chart: Rect2 = _chart().grow_individual(-35.0, -50.0, -45.0, -76.0)
	var coords: Array = [0.10, 0.78] if id == "area51" else DataDB.planets[id]["map_pos"]
	return chart.position + chart.size * Vector2(float(coords[0]), float(coords[1]))


func _radius(id: String) -> float:
	return float(DataDB.planets[id]["map_radius"]) * clampf(size.y / 1080.0, 0.63, 1.15)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_next_refresh -= delta
	if _next_refresh <= 0.0:
		_refresh()
	for id: String in flash.keys():
		flash[id] = float(flash[id]) - delta
		if float(flash[id]) <= 0.0:
			flash.erase(id)
	queue_redraw()


func _name(id: String) -> String:
	return UiTheme.world_name(id)


func _stage_text(stage: int) -> String:
	return UiTheme.stage_text(stage)


func _owner_text(owner: String) -> String:
	return UiTheme.owner_text(owner)


func _summary(id: String) -> String:
	match id:
		"earth": return "Le SGC, sous le mont Cheyenne. La Terre finance l’expédition. Cherchez le naquadah hors-monde."
		"area51": return "Base d’essai du Nevada. Le transport part du SGC. Les vaisseaux construits ici rejoignent l’orbite terrestre."
		"abydos": return "Au pied de la pyramide de Râ, les mines et les habitants de Nagada peuvent soutenir votre avancée."
		"chulak": return "Le palais d’Apophis domine le territoire des Jaffas. Des habitants résistent encore à son autorité."
		"tollan": return "Le sous-sol volcanique abrite les mines exploitées par les Goa’uld."
		"heliopolis": return "Les ruines des Quatre Races surplombent un océan en furie."
		"cimmeria": return "Sur cette côte froide, le Marteau de Thor protège les abords de la Porte."
		"nox": return "Un refuge forestier où les Nox soignent les blessés. Les armes et la construction y sont interdites."
		"tollana": return "Les Tollans accueillent les scientifiques étrangers. Les bases militaires restent interdites."
		"heruur": return "Une forteresse désertique tenue par les gardes d’Horus."
	return str(DataDB.planets[id].get("summary", ""))


func _refresh() -> void:
	_next_refresh = 0.18
	var known_count: int = 0
	var after_contact: int = 0
	var w: World = hud.world
	for id: String in _body_nodes:
		var stage: int = GameState.stage(id)
		var zone: PlanetZone = w.zones[id]
		var local: int = zone.count_units(FACTION_TAURI)
		var orbit_id: String = Orbital.orbit_of(id)
		var friendly: int = w.orbital.ships_over(orbit_id, FACTION_TAURI).size()
		var owner: String = GameState.owner_of(id) if stage >= GameState.STAGE_SCOUTED else ""
		if id == "area51":
			owner = FACTION_TAURI
		var orbit: String = ""
		if stage >= GameState.STAGE_SCOUTED or friendly > 0:
			orbit = w.orbit_control(orbit_id)
		_reading[id] = {"stage": stage, "local": local, "owner": owner, "orbit": orbit, "fleet": friendly}
		var globe: ColorRect = _body_nodes[id]
		globe.visible = stage >= GameState.STAGE_KNOWN and id != "area51"
		if globe.visible:
			(globe.material as ShaderMaterial).set_shader_parameter("intel", 1.0 if stage >= GameState.STAGE_SCOUTED else 0.18)
		if id != "area51" and stage >= GameState.STAGE_KNOWN:
			known_count += 1
			if stage >= GameState.STAGE_SCOUTED:
				after_contact += 1

	info_count.text = "%d ADRESSES CONNUES  /  %d MONDES RECONNUS" % [known_count, after_contact]
	_sync_fleet()
	_sync_details()


func _sync_details() -> void:
	if selected.is_empty() or not _reading.has(selected):
		return
	var w: World = hud.world
	var record: Dictionary = _reading[selected]
	var stage: int = int(record["stage"])
	var zone: PlanetZone = w.zones[selected]
	var active: PlanetZone = w.active_zone
	var pd: Dictionary = DataDB.planets[selected]
	var known: bool = stage >= GameState.STAGE_KNOWN
	var surveyed: bool = stage >= GameState.STAGE_SCOUTED
	info_kicker.text = ("%s  /  %s" % [str(pd.get("designation", "")), _stage_text(stage)]).to_upper() if known else "SIGNAL NON IDENTIFIÉ"
	info_title.text = _name(selected) if known else "Monde inconnu"
	info_owner.visible = surveyed
	info_owner.text = "Commandement terrestre • Tau’ri" if selected == "area51" else "Surface • " + _owner_text(str(record["owner"]))
	info_owner.add_theme_color_override("font_color", UiTheme.owner_color(str(record["owner"])))
	info_summary.text = _summary(selected) if surveyed else (
		"Adresse confirmée. Envoyez une équipe ou une sonde MALP pour reconnaître la surface." if known else
		"Explorez les ruines, analysez un cadran ennemi ou poursuivez les recherches au laboratoire.")
	info_surface.visible = surveyed
	info_surface.text = "Forces Tau’ri au sol  ·  %d" % int(record["local"])
	if surveyed:
		var bonus: Dictionary = pd.get("bonus", {})
		if GameState.bonus_faction(selected) == FACTION_TAURI and selected not in ["abydos", "cimmeria"]:
			if bonus.has("naquadah"):
				info_surface.text += "\nTerritoire  ·  +%d naquadah / min" % int(bonus["naquadah"])
			if bonus.has("research_speed"):
				info_surface.text += "\nTerritoire  ·  accélère la recherche et le passage d’âge de %d %%" % roundi(float(bonus["research_speed"]) * 100.0)
		if zone.gate != null and zone.gate.is_busy():
			info_surface.text += "\nPorte  ·  " + zone.gate.status_text()
	info_orbit.visible = surveyed or int(record["fleet"]) > 0
	info_orbit.text = _orbit_reading(str(record["orbit"]))
	if info_orbit.visible:
		var blockade: String = w.blockaded_faction(Orbital.orbit_of(selected))
		if not blockade.is_empty():
			info_orbit.text += "\nBlocus  ·  revenus planétaires %s suspendus" % _owner_text(blockade)
	view_btn.disabled = (not surveyed and int(record["local"]) == 0) or selected == active.id
	dial_btn.disabled = not known or GameState.is_sub(selected) or selected == active.id or active.gate == null or active.gate.is_busy() or not hud.controller.can_use_gate(active) or GameState.over
	dial_btn.tooltip_text = "Composer depuis %s" % _name(active.id)
	probe_btn.visible = known and not surveyed and not GameState.is_sub(selected)
	_probe_origin = active.id
	probe_btn.text = "Envoyer une sonde MALP"
	if probe_btn.visible and w.living() and active.id != "earth" and (active.gate == null or not hud.controller.can_use_gate(active)):
		_probe_origin = "earth"
		probe_btn.text = "Envoyer un MALP depuis le SGC"
	probe_btn.disabled = GameState.over or w.zones[_probe_origin].gate == null or w.zones[_probe_origin].gate.is_busy() or (zone.gate!=null and zone.gate.is_busy())
	probe_btn.tooltip_text = "Reconnaître %s depuis %s" % [_name(selected), _name(_probe_origin)]
	_suggested_base = GalaxyCampaign.suggested_base(w, selected)
	base_btn.visible = _suggested_base.has("target")
	_active_lead = GalaxyCampaign.world_lead(w, selected)
	lead_label.visible = not _active_lead.is_empty()
	if lead_label.visible:
		lead_label.text = str(_active_lead["title"]) + "\n" + str(_active_lead["text"])
	lead_btn.visible = _active_lead.has("target")
	_sync_territory(w, surveyed)
	_sync_accord()
	_sync_warp()


func _next_signal() -> void:
	mission.hide()
	var id := hud.world.echoes.destination()
	if id.is_empty():
		return
	selected = id
	scroller.scroll_vertical = 0
	_refresh()
	flash_planet(id)

func _decide(bell: bool) -> void:
	if hud.world.echoes.choose(bell):
		_next_signal()

func _sync_signal(w: World) -> void:
	var state := w.echoes.stage
	signal_btn.visible = state>0
	if state==0:
		quest.hide()
		return
	signal_btn.offset_left = -755 if dispatch_btn.visible else -501
	signal_btn.offset_right = -472 if dispatch_btn.visible else -218
	signal_btn.text = "Journal  ·  Voix retrouvées" if state==6 else ("Décision  ·  Cimméria" if state==4 else "Signal  ·  "+_name(w.echoes.destination()))
	var lead := w.echoes.lead(selected)
	quest.visible = not lead.is_empty()
	if not quest.visible:
		return
	quest_head.text = lead.title
	quest_text.text = lead.text
	quest_site.visible = lead.locate and not lead.choice
	quest_bell.visible = lead.choice
	quest_lab.visible = lead.choice
	quest_bell.disabled = GameState.over
	quest_lab.disabled = GameState.over

func _calls() -> Array[String]:
	var ids: Array[String] = []
	if hud.world.living():
		for id: String in DataDB.planet_order:
			if hud.world.relief.pending(id):
				ids.append(id)
	return ids

func _next_call() -> void:
	mission.hide()
	var ids := _calls()
	if ids.is_empty():
		return
	selected = ids[(ids.find(selected)+1)%ids.size()]
	scroller.scroll_vertical = 0
	_sync_details()
	flash_planet(selected)
	scroller.ensure_control_visible.call_deferred(dispatch)

func _answer(alternate: bool) -> void:
	var issue := hud.world.relief.choose(selected,alternate)
	if issue != "":
		EventBus.alert.emit(issue,"error","",Vector3.ZERO)
	else:
		Audio.play_ui("click",.6)
	_sync_details()

func _locate(kind: String) -> void:
	var w := hud.world
	var point: Vector3
	match kind:
		"echoes": point = w.echoes.target()
		"aid": point = w.relief.target(selected)
		"trade": point = w.trade.target(selected)
		"rivalry": point = w.rivalry.target(selected)
	w.jump_to(selected,point)
	close()

func _sync_territory(w: World, surveyed: bool) -> void:
	var ids := _calls()
	dispatch_btn.visible = not ids.is_empty()
	_sync_signal(w)
	expedition_button.visible=w.deep.available(0)
	if expedition_button.visible:
		var end_x: float = (signal_btn.offset_left-18.) if signal_btn.visible else (-472. if dispatch_btn.visible else -218.)
		expedition_button.offset_left=end_x-230.
		expedition_button.offset_right=end_x
		expedition_button.text="Voie lactée" if mission.visible else ("IX  ·  Destinée" if w.deep.available(1) else "VIII  ·  Atlantis")
		mission.refresh()
		info_count.get_parent().visible = not mission.visible
	dispatch_btn.text = "Appels civils  ·  %d" % ids.size()
	var show_local := w.living() and surveyed
	var d: Dictionary = w.relief.dossier(selected) if show_local else {}
	dispatch.visible = not d.is_empty()
	if dispatch.visible:
		dispatch_title.text = d.title
		dispatch_body.text = d.text
		dispatch_primary.visible = d.primary != ""
		dispatch_primary.text = d.primary
		dispatch_primary.disabled = d.blocked != "" or GameState.over
		dispatch_blocked.text = d.blocked
		dispatch_blocked.visible = d.blocked != ""
		dispatch_secondary.visible = d.alternate != ""
		dispatch_secondary.text = d.alternate
		dispatch_secondary.disabled = GameState.over or GameState.res("tauri","naquadah") < w.relief.RELIEF_COST
		dispatch_reach.visible = w.relief.pending(selected)
	var route: String = w.trade.report(selected) if show_local else ""
	var front: String = w.rivalry.report(selected) if show_local else ""
	var raid:=w.freight.report(selected) if show_local and w.living() else ""
	var defense:=w.distress.dossier() if w.living() else {}
	raid_button.visible=raid!="" or defense.get("id","")==selected
	raid_info.text=raid
	raid_info.visible=raid!=""
	reports.visible = route != "" or front != "" or raid_button.visible
	routes_info.text = route
	routes_btn.visible = route != ""
	routes_info.visible = routes_btn.visible
	conflict_info.text = front
	conflict_btn.visible = front != ""
	conflict_info.visible = conflict_btn.visible

func _orbit_reading(state: String) -> String:
	match state:
		"tauri": return "Orbite  ·  flotte Tau’ri"
		"goauld": return "Orbite  ·  flotte Goa’uld"
		"contested": return "Orbite  ·  combat spatial"
	return "Orbite  ·  aucun vaisseau capital détecté"


func _sync_accord() -> void:
	_active_accord = hud.world.accord(selected)
	accord_section.visible = not _active_accord.is_empty()
	if _active_accord.is_empty():
		return
	var status: String = str(_active_accord["status"])
	var titles: Dictionary = {
		"available": "Accord possible", "pending": "Négociation",
		"active": "Accord en vigueur", "suspended": "Accord suspendu",
	}
	accord_title.text = str(titles.get(status, "Diplomatie")) + "  /  " + str(_active_accord["name"])
	var lines: PackedStringArray = PackedStringArray([str(_active_accord["benefit"])])
	if status in ["available", "pending"]:
		lines.append(str(_active_accord["objective"]))
	var blocked: String = str(_active_accord.get("blocked", ""))
	if not blocked.is_empty() and not lines.has(blocked) and status != "active":
		lines.append(blocked)
	accord_body.text = "\n".join(lines)
	var underway: bool = status in ["available", "pending"]
	accord_sign.visible = underway
	accord_sign.text = "Envoyer de l’aide" if selected == "abydos" else "Conclure l’accord"
	accord_sign.disabled = not blocked.is_empty() or GameState.over
	accord_move.visible = underway
	accord_move.disabled = GameState.stage(selected) < GameState.STAGE_SCOUTED or not _active_accord.has("target")


func _view_accord() -> void:
	if not _active_accord.has("target"):
		return
	hud.world.jump_to(selected, _active_accord["target"])
	close()


func _view_lead() -> void:
	if _active_lead.has("target"):
		hud.world.jump_to(selected, _active_lead["target"])
		close()


func _view_base() -> void:
	if _suggested_base.has("target"):
		hud.world.jump_to(selected, _suggested_base["target"])
		close()


func _sign_accord() -> void:
	var error: String = hud.world.sign_accord(selected)
	if not error.is_empty():
		EventBus.alert.emit(error, "error", "", Vector3.ZERO)
	else:
		Audio.play_ui("click", 0.5)
	_refresh()


func _sync_fleet() -> void:
	var ships: Array = hud.world.orbital.ships_of(FACTION_TAURI)
	var ids: Array[int] = []
	for ship: Dictionary in ships:
		ids.append(int(ship["uid"]))
	if _ship_ids != ids:
		_ship_ids = ids
		fleet_select.clear()
		for ship: Dictionary in ships:
			var uid: int = int(ship["uid"])
			fleet_select.add_item("%s  ·  %02d" % [str(ship["name"]), uid], uid)
	if not ids.has(_selected_ship_id):
		_selected_ship_id = ids[0] if not ids.is_empty() else -1
	fleet_select.visible = not ids.is_empty()
	if fleet_select.visible:
		fleet_select.select(fleet_select.get_item_index(_selected_ship_id))


func _pick_ship(index: int) -> void:
	_selected_ship_id = fleet_select.get_item_id(index)
	_sync_warp()


func _ship() -> Dictionary:
	for ship: Dictionary in hud.world.orbital.ships:
		if int(ship["uid"]) == _selected_ship_id and str(ship["faction"]) == FACTION_TAURI:
			return ship
	return {}


func _sync_warp() -> void:
	var ship: Dictionary = _ship()
	warp_btn.visible = not ship.is_empty()
	if ship.is_empty():
		fleet_status.text = ("Le chantier spatial lance le premier croiseur à l’âge III." if hud.world.living() else "Le chantier spatial permet de lancer un vaisseau capital à l’âge IV.") if not hud.world.area51_open() else "Construisez le chantier spatial et lancez un vaisseau capital."
		return
	if str(ship["state"]) == "hyper":
		fleet_status.text = "Vers %s  •  arrivée dans %d s" % [_name(str(ship["dest"])), ceili(float(ship["eta"]))]
		warp_btn.disabled = true
	else:
		var hull: int = roundi(100.0 * float(ship["hp"]) / float(ship["max_hp"]))
		fleet_status.text = "En orbite de %s  •  coque %d %%" % [_name(str(ship["loc"])), hull]
		var dest: String = Orbital.orbit_of(selected)
		warp_btn.disabled = dest == str(ship["loc"]) or GameState.stage(dest) < GameState.STAGE_KNOWN or GameState.over


func _warp() -> void:
	var ship: Dictionary = _ship()
	if ship.is_empty():
		return
	var error: String = hud.world.orbital.hyperspace(ship, Orbital.orbit_of(selected))
	if not error.is_empty():
		fleet_status.text = error
	else:
		Audio.play_ui("click", 0.5)
		_refresh()


func _view() -> void:
	hud.world.jump_to(selected, Vector3.ZERO)
	close()


func _dial() -> void:
	var from_id: String = hud.world.active_zone.id
	var error: String = hud.world.dial(from_id, selected, FACTION_TAURI)
	if not error.is_empty() and error != "busy":
		EventBus.alert.emit(error, "error", "", Vector3.ZERO)
		return
	close()


func _probe() -> void:
	var error: String = hud.world.send_malp(_probe_origin, selected)
	if not error.is_empty():
		EventBus.alert.emit(error, "error", "", Vector3.ZERO)
		return
	close()


func _planet_at(position_on_map: Vector2) -> String:
	var closest: String = ""
	var best: float = INF
	for id: String in _body_nodes:
		if id == "area51" and not hud.world.area51_open():
			continue
		var dist: float = position_on_map.distance_to(_pos(id))
		if dist <= _radius(id) + 14.0 and dist < best:
			closest = id
			best = dist
	return closest


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hovered = _planet_at((event as InputEventMouseMotion).position)
	if event is InputEventMouseButton:
		var click: InputEventMouseButton = event
		if click.button_index != MOUSE_BUTTON_LEFT or not click.pressed:
			return
		var id: String = _planet_at(click.position)
		if not id.is_empty():
			selected = id
			scroller.scroll_vertical = 0
			Audio.play_ui("click", 0.5)
			_sync_details()
			if click.double_click and not view_btn.disabled:
				_view()
		accept_event()


func _draw() -> void:
	if hud == null or side_panel == null:
		return
	_draw_grid()
	_draw_routes()
	for id: String in _reading:
		if id != "area51" or hud.world.area51_open():
			_draw_world(id)


func _draw_grid() -> void:
	var chart: Rect2 = _chart()
	draw_rect(chart, GRID, false, 1.0)
	var spacing: float = 74.0
	for x: int in range(1, floori(chart.size.x / spacing) + 1):
		var start: Vector2 = chart.position + Vector2(float(x) * spacing, 0.0)
		draw_line(start, start + Vector2(0.0, chart.size.y), GRID, 1.0)
	for y: int in range(1, floori(chart.size.y / spacing) + 1):
		var start: Vector2 = chart.position + Vector2(0.0, float(y) * spacing)
		draw_line(start, start + Vector2(chart.size.x, 0.0), GRID, 1.0)
	draw_circle(chart.get_center(), chart.size.y * 0.45, Color(GRID, 0.6), false, 1.0, true)
	draw_circle(chart.get_center(), chart.size.y * 0.29, Color(GRID, 0.55), false, 1.0, true)
	for i: int in 4:
		var corner: Vector2 = chart.position + chart.size * Vector2(float(i % 2), float(i / 2))
		var horizontal: Vector2 = Vector2.RIGHT if i % 2 == 0 else Vector2.LEFT
		var vertical: Vector2 = Vector2.DOWN if i < 2 else Vector2.UP
		draw_line(corner, corner + horizontal * 20.0, SIGNAL, 2.0)
		draw_line(corner, corner + vertical * 20.0, SIGNAL, 2.0)
	var label_font: Font = UiTheme.font_bold()
	draw_string(label_font, chart.position + Vector2(18, 30), tr("RÉSEAU DES PORTES"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, SIGNAL)
	var bottom_y: float = chart.end.y - 23.0
	var legend: Array = [[DOOR_ROUTE, "Route de Porte"], [FLEET_ROUTE, "Hyperspace"], [UiTheme.RED, "Zone disputée"]]
	for i: int in legend.size():
		var item: Array = legend[i]
		var x: float = chart.position.x + 24.0 + 145.0 * float(i)
		draw_line(Vector2(x, bottom_y - 5), Vector2(x + 17.0, bottom_y - 5), item[0], 2.0, true)
		draw_string(label_font, Vector2(x + 26.0, bottom_y), tr(item[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UiTheme.DIM)


func _draw_routes() -> void:
	var w: World = hud.world
	if w.area51_open():
		draw_dashed_line(_pos("earth"), _pos("area51"), Color(SIGNAL, 0.5), 1.5, 6.0)
	for id: String in DataDB.planet_order:
		var g: Stargate = (w.zones[id] as PlanetZone).gate
		if g == null or not w.zones.has(g.dest_id) or g.state not in [Stargate.ST_DIAL, Stargate.ST_KAWOOSH, Stargate.ST_OPEN_OUT]:
			continue
		if g.dial_faction != FACTION_TAURI and (GameState.stage(id) < GameState.STAGE_SCOUTED or GameState.stage(g.dest_id) < GameState.STAGE_KNOWN):
			continue
		_draw_route(id, g.dest_id, DOOR_ROUTE if g.dial_faction == FACTION_TAURI else UiTheme.RED, 19.0, fposmod(_t * 0.62, 1.0))
	for ship: Dictionary in w.orbital.ships:
		if str(ship["faction"]) != FACTION_TAURI or str(ship["state"]) != "hyper":
			continue
		var progress: float = 1.0 - float(ship["eta"]) / maxf(1.0, float(ship["total"]))
		var tone: Color = FLEET_ROUTE if int(ship["uid"]) == _selected_ship_id else Color(FLEET_ROUTE, 0.45)
		_draw_route(str(ship["loc"]), str(ship["dest"]), tone, -42.0, clampf(progress, 0.0, 1.0))


func _draw_route(origin: String, dest: String, tone: Color, bend: float, progress: float) -> void:
	var a: Vector2 = _pos(origin)
	var b: Vector2 = _pos(dest)
	var unit: Vector2 = (b - a).normalized()
	var mid: Vector2 = (a + b) * 0.5 + unit.orthogonal() * bend
	var start: Vector2 = a + unit * (_radius(origin) + 2.0)
	var end: Vector2 = b - unit * (_radius(dest) + 2.0)
	if (end - start).dot(unit) <= 1.0:
		return
	var previous: Vector2 = start
	for i: int in range(1, 33):
		var section: float = float(i) / 32.0
		var next: Vector2 = start.lerp(mid, section).lerp(mid.lerp(end, section), section)
		if i % 3 != 0:
			draw_line(previous, next, Color(tone, tone.a * 0.54), 2.0, true)
		previous = next
	var marker: Vector2 = start.lerp(mid, progress).lerp(mid.lerp(end, progress), progress)
	draw_circle(marker, 8.0, Color(tone, 0.14), true, -1.0, true)
	draw_circle(marker, 3.5, tone, true, -1.0, true)


func _draw_world(id: String) -> void:
	var record: Dictionary = _reading[id]
	var stage: int = int(record["stage"])
	var center: Vector2 = _pos(id)
	var radius: float = _radius(id)
	var unknown: bool = stage < GameState.STAGE_KNOWN
	var tone: Color = UiTheme.owner_color(str(record["owner"])) if not unknown else Color("#5b788c")
	var focused: bool = id == selected or id == hovered
	var ring: float = radius + 6.0 if not unknown else radius * 0.56
	draw_circle(center, ring, Color(tone, 0.62 if not unknown else 0.34), false, 1.5, true)
	if id == "area51":
		var tile: Rect2 = Rect2(center - Vector2.ONE * 8.0, Vector2.ONE * 16.0)
		draw_rect(tile, Color(SIGNAL, 0.36), true)
		draw_rect(tile, SIGNAL, false, 1.5)
	if focused:
		var sweep: float = _t * 0.44 if id == selected else 0.0
		for i: int in 4:
			var angle: float = sweep + float(i) * PI * 0.5
			draw_arc(center, ring + 7.0, angle, angle + 0.93, 16, ACCENT, 2.0 if id == selected else 1.0, true)
	if not unknown and hud.world.echoes.stage in [1,2,3,4,5] and hud.world.echoes.destination()==id:
		var beacon := center + Vector2(radius+13.,-radius+1.)
		draw_circle(beacon,12.0,Color("#081423"),true,-1.,true)
		draw_circle(beacon,4.,SIGNAL,true,-1.,true)
		draw_circle(beacon,8.+sin(_t*3.)*2.,SIGNAL,false,1.8,true)
	if not unknown and hud.world.relief.pending(id):
		var call_mark := center + Vector2(-radius-13.,-radius+1.)
		draw_circle(call_mark,13.0,Color("#081423"),true,-1.,true)
		draw_circle(call_mark,11.0,ACCENT,false,2.,true)
		draw_string(UiTheme.font_bold(),call_mark+Vector2(-6,6),"!",HORIZONTAL_ALIGNMENT_CENTER,12,18,ACCENT)
	if str(record["owner"]) == "contested":
		draw_circle(center, ring + 3.0, Color(UiTheme.RED, 0.45 + 0.2 * sin(_t * 4.0)), false, 1.5, true)
	if flash.has(id):
		var pulse: float = fposmod(_t * 0.94, 1.0)
		draw_circle(center, ring + pulse * 36.0, Color(SIGNAL, 1.0 - pulse), false, 2.0, true)
	var bold: Font = UiTheme.font_bold()
	if unknown:
		draw_string(bold, center + Vector2(-20, 7), "?", HORIZONTAL_ALIGNMENT_CENTER, 40, 22, tone)
		return
	var name_pos: Vector2 = center + Vector2(-116.0, radius + 28.0)
	draw_string(bold, name_pos + Vector2(1, 2), tr(_name(id)), HORIZONTAL_ALIGNMENT_CENTER, 232, 24, Color("#050911"))
	draw_string(bold, name_pos, tr(_name(id)), HORIZONTAL_ALIGNMENT_CENTER, 232, 24, ACCENT if id == selected else UiTheme.TEXT)
	var caption: String = _stage_text(stage) if stage == GameState.STAGE_KNOWN else _owner_text(str(record["owner"]))
	if id == "area51":
		caption = "Base terrestre"
	if int(record["local"]) > 0:
		caption += "  •  %d au sol" % int(record["local"])
	draw_string(UiTheme.font_semi(), name_pos + Vector2(0, 18), tr(caption), HORIZONTAL_ALIGNMENT_CENTER, 232, 16, tone)
	if id == hud.world.active_zone.id:
		draw_string(bold, center + Vector2(-50, -radius - 17), tr("VUE ACTIVE"), HORIZONTAL_ALIGNMENT_CENTER, 100, 14, SIGNAL)
	var orbit: String = str(record["orbit"])
	if orbit in ["tauri", "goauld", "contested"] and id != "area51":
		var mark: Vector2 = center + Vector2(radius + 15.0, -radius - 4.0)
		var color: Color = FLEET_ROUTE if orbit == "tauri" else UiTheme.RED
		draw_circle(mark, 10, Color(color, 0.18), true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([mark + Vector2(0, -6), mark + Vector2(5, 5), mark + Vector2(-5, 5)]), color)
