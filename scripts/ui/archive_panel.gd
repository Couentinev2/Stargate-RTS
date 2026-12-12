class_name ArchivePanel
extends Control
## The SGC archive. Tactical site information is only shared after exploration.

var hud: Hud
var grid: GridContainer
var summary: Label
var _panel: PanelContainer
var _scroll: ScrollContainer
var _artifacts_tab: Button
var _sites_tab: Button
var _studies := false
var _refresh_time := 0.0
var _live_cards: Array[Dictionary] = []

func setup(h: Hud) -> void:
	hud = h
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel: PanelContainer = PanelContainer.new()
	_panel = panel
	panel.add_theme_stylebox_override("panel", UiTheme.panel_box())
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(1240, 720)
	panel.position = Vector2(-620, -360)
	add_child(panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	var top: HBoxContainer = HBoxContainer.new()
	vb.add_child(top)
	var head: Label = UiTheme.heading("ARCHIVES DU SGC", 32)
	head.add_theme_font_override("font", UiTheme.font_stencil())
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	top.add_theme_constant_override("separation", 10)
	_artifacts_tab = _tab(top, "ARTEFACTS", false)
	_sites_tab = _tab(top, "FOUILLES", true)
	var close_b: Button = Button.new()
	close_b.text = "FERMER [Échap]"
	close_b.focus_mode = Control.FOCUS_NONE
	close_b.pressed.connect(close)
	top.add_child(close_b)
	summary = UiTheme.label("", 17, UiTheme.DIM)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(summary)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)
	grid = GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_scroll.add_child(grid)

func _tab(row: HBoxContainer, title: String, studies: bool) -> Button:
	var b := Button.new()
	b.text = title
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.x = 166
	b.add_theme_color_override("font_pressed_color", UiTheme.GOLD)
	b.add_theme_stylebox_override("pressed", UiTheme.box(Color("#2c3a41"), UiTheme.GOLD, 1, 3, 8))
	b.pressed.connect(func() -> void:
		_studies = studies
		_scroll.scroll_vertical = 0
		_sync()
		Audio.play_ui("click", 0.4))
	row.add_child(b)
	return b

func open() -> void:
	_sync()
	visible = true
	Audio.play_ui("click", 0.5)

func close() -> void:
	visible = false

func toggle() -> void:
	if visible:
		close()
	else:
		open()

## Where an undelivered artifact of this type is known to be (seen by us), or "".
func _known_location(t: String) -> String:
	if hud.world == null:
		return ""
	for a: Artifact in hud.world.artifacts:
		if a.alive and a.type == t:
			if a.carrier != null and is_instance_valid(a.carrier) and a.carrier.faction == "tauri":
				return "Une équipe le transporte sur %s." % str(a.zone.def["name"])
			if a.zone.is_explored_at(a.position) and GameState.stage(a.zone.id) >= GameState.STAGE_SCOUTED:
				return "Repéré sur %s." % str(a.zone.def["name"])
	return ""

func _sync() -> void:
	_live_cards.clear()
	for c: Node in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	_artifacts_tab.set_pressed_no_signal(not _studies)
	_sites_tab.set_pressed_no_signal(_studies)
	var identified := _identified()
	var pending := identified.size() - hud.world.digs.found()
	_sites_tab.text = "FOUILLES  ·  %d" % pending if pending > 0 else "FOUILLES"
	var compact := _studies and identified.size() <= 3
	var height := 430.0 if compact else 720.0
	_panel.custom_minimum_size.y = height
	_panel.offset_top = -height * 0.5
	_panel.offset_bottom = height * 0.5
	grid.columns = 3 if _studies else 4
	if _studies and identified.size() in [1,2]:
		grid.columns = 2
	if _studies:
		_show_sites(identified)
		return
	var types: Dictionary = DataDB.artifacts["types"]
	summary.text = "Artefacts · %d/%d types. Rapportez-les au laboratoire du SGC. Les porteurs avancent 30 %% plus lentement et ne combattent pas." % [GameState.artifact_types_delivered(), types.size()]
	for t: String in types:
		grid.add_child(_card(t, types[t]))

func _card(t: String, d: Dictionary) -> Control:
	var known: bool = GameState.artifact_known(t)
	var c: Array = d["color"]
	var col: Color = Color(float(c[0]), float(c[1]), float(c[2]))
	var pc: PanelContainer = PanelContainer.new()
	pc.custom_minimum_size = Vector2(284, 280)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.NAVY_LIGHT, col if known else UiTheme.LINE, 2 if known else 1, 4, 10))
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	pc.add_child(vb)
	var ic: TextureRect = TextureRect.new()
	ic.texture = Kit.icon("artifact")
	ic.custom_minimum_size = Vector2(64, 64)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.modulate = col if known else Color(0.12, 0.14, 0.17)
	vb.add_child(ic)
	var nm: Label = UiTheme.label(str(d["name"]).to_upper() if known else "ARTEFACT INCONNU", 20, UiTheme.YELLOW if known else UiTheme.DIM, UiTheme.font_bold())
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(nm)
	var body: String
	if known:
		body = str(d["desc"]) + "\n\n" + str(d["effect"])
		var r: String = str(d.get("research", ""))
		if r != "":
			var rn: String = str(DataDB.research[r]["name"])
			if GameState.flags.has("research_" + r):
				body += "\n%s · Terminé" % rn
			elif GameState.flags.has("researching_" + r):
				body += "\n%s · En cours" % rn
			else:
				body += "\n%s · Disponible au laboratoire" % rn
		var n: int = int(GameState.artifacts.get(t, 0))
		if n > 1:
			body += "\nLivraisons · %d. Les doublons sont recyclés." % n
	else:
		body = "Indice · " + str(d["hint"])
	var loc: String = _known_location(t)
	if loc != "":
		body += "\n" + loc
	var bl: Label = UiTheme.label(body, 15, UiTheme.TEXT if known else UiTheme.DIM)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(bl)
	return pc

# ------------------------------------------------------------------ archaeology

func _identified() -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	for site: Dictionary in hud.world.digs.sites:
		if site.done or (DigSites.known(site) and GameState.stage(site.zone.id) >= GameState.STAGE_SCOUTED):
			records.append(site)
	return records

func _show_sites(identified: Array[Dictionary]) -> void:
	var done := hud.world.digs.found()
	summary.text = "Sites repérés %d    /    Rapports %d     ·     Les trois meilleurs chercheurs sur place travaillent ensemble. Confiez au moins un tiers du relevé aux archéologues pour gagner %d naquadah." % [identified.size(), done, DigSites.TRANSLATION_BONUS]
	if identified.is_empty():
		_brief("malp", "01   RECONNAISSANCE", "Faites explorer les abords de la Porte par un MALP. Les vestiges repérés apparaîtront dans ce dossier, même après le départ de la sonde.")
		_brief("ruins", "02   RELEVÉ DU SITE", "Envoyez une équipe près des pierres, puis laissez-la travailler. Seul, le Dr Nadir termine en 10 s, un archéologue en 15 s et un ingénieur en 30 s.")
		_brief("rifleman", "03   ESCORTE", "Des patrouilles jaffas peuvent suivre le signal. Protégez les chercheurs ou repliez-vous. Les relevés déjà effectués restent acquis.")
		return
	# Show incomplete fieldwork first, with the current planet at the top.
	for complete: bool in [false,true]:
		for local: bool in [true,false]:
			for site: Dictionary in identified:
				if site.done == complete and (site.zone == hud.world.active_zone) == local:
					_site_card(site)
	if identified.size() == 1:
		_brief("ruins", "ÉQUIPE DE FOUILLES", "Le Dr Nadir peut repérer des vestiges. Pour envoyer des renforts, recrutez des archéologues au laboratoire. Les fouilles peuvent être interrompues et reprises sans perte.")

func _box(border: Color) -> VBoxContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(378, 236)
	card.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.NAVY_LIGHT, border, 1, 4, 14))
	grid.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	card.add_child(column)
	return column

func _description(box: VBoxContainer, body: String, color: Color) -> Label:
	var label := UiTheme.label(body, 18, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_vertical = SIZE_EXPAND_FILL
	box.add_child(label)
	return label

func _brief(icon: String, title: String, body: String) -> void:
	var column := _box(UiTheme.LINE)
	var badge := TextureRect.new()
	badge.custom_minimum_size = Vector2(72, 72)
	badge.texture = Kit.icon(icon)
	badge.modulate = UiTheme.BLUE
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	column.add_child(badge)
	column.add_child(UiTheme.heading(title, 22))
	_description(column, body, UiTheme.TEXT)

func _site_card(site: Dictionary) -> void:
	var z: PlanetZone = site.zone
	var accent := UiTheme.GREEN if site.done else UiTheme.GOLD
	var column := _box(UiTheme.LINE if site.done else accent)
	var top := HBoxContainer.new()
	column.add_child(top)
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(42, 42)
	icon.draw.connect(func() -> void: UiTheme.draw_glyph(icon, Rect2(Vector2.ZERO,icon.size), int(site.find) + 2, accent, 2.2))
	top.add_child(icon)
	var header := VBoxContainer.new()
	top.add_child(header)
	header.add_theme_constant_override("separation", 0)
	header.add_child(UiTheme.label("%s    /    SITE %02d" % [UiTheme.world_name(z.id).to_upper(), site.number], 16, UiTheme.DIM))
	var title := UiTheme.heading("", 21, accent)
	header.add_child(title)
	var record := {"site":site, "done":site.done}
	if site.done:
		var result: Dictionary = DigSites.FINDS[site.find]
		title.text = result.name
		_description(column, result.text, UiTheme.TEXT)
		_description(column, site.get("result", "Rapport de fouille déclassifié."), UiTheme.GREEN)
	else:
		var bar := ProgressBar.new()
		bar.custom_minimum_size.y = 7
		bar.show_percentage = false
		bar.max_value = DigSites.STUDY_TIME
		bar.add_theme_stylebox_override("background", UiTheme.box(UiTheme.NAVY, UiTheme.LINE, 0, 2, 0))
		bar.add_theme_stylebox_override("fill", UiTheme.box(accent, accent, 0, 2, 0))
		column.add_child(bar)
		record["bar"] = bar
		record["title"] = title
		record["detail"] = _description(column, "", UiTheme.TEXT)
		_progress(record)
	var locate := Button.new()
	locate.text = "VOIR LE SITE"
	locate.focus_mode = Control.FOCUS_NONE
	locate.tooltip_text = "Centrer la caméra. Les équipes conservent leurs ordres."
	locate.pressed.connect(_locate.bind(site))
	column.add_child(locate)
	_live_cards.append(record)

func _progress(record: Dictionary) -> void:
	var site: Dictionary = record.site
	var label: Label = record.title
	var desc: Label = record.detail
	var bar: ProgressBar = record.bar
	bar.value = site.progress
	var pct := roundi(100.0 * float(site.progress) / DigSites.STUDY_TIME)
	if site.rate > 0:
		var left := ceili((DigSites.STUDY_TIME - float(site.progress)) / float(site.rate))
		label.text = "Relevé à %d %%   ·   %d s" % [pct, left]
		desc.text = "Protégez les chercheurs. " + ("Traduction validée." if DigSites.translated(site) else "Traduction à confirmer.")
	elif site.progress > 0.0:
		label.text = "Fouilles suspendues   ·   %d %%" % pct
		desc.text = "Ramenez les chercheurs pour reprendre le relevé."
	else:
		label.text = "Vestiges à étudier"
		desc.text = "Laissez un chercheur à moins de 7 m. Dr Nadir 10 s, archéologue 15 s, ingénieur 30 s."
	if DigSites.exposed(site):
		desc.text += " Une escorte est conseillée."

func _locate(site: Dictionary) -> void:
	var z: PlanetZone = site.zone
	if not DigSites.known(site):
		return
	hud.world.cam.follow = null
	hud.world.jump_to(z.id, site.pos)
	EventBus.ping.emit(z.id, site.pos, UiTheme.GOLD)
	close()

func _process(delta: float) -> void:
	if not visible or not _studies:
		return
	_refresh_time -= delta
	if _refresh_time > 0.0:
		return
	_refresh_time = 0.4
	if _live_cards.size() != _identified().size():
		_sync()
		return
	for record: Dictionary in _live_cards:
		if record.done != record.site.done:
			_sync()
			return
		if not record.done:
			_progress(record)
