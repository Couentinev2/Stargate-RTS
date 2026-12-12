class_name GameMenus
extends Control
## Pause menu, settings panel and end-of-game screen.

var hud: Hud
var dim: ColorRect
var pause_panel: PanelContainer
var settings_panel: PanelContainer
var end_panel: PanelContainer
var help_panel: PanelContainer
var slots_panel: PanelContainer

const DIFFICULTIES: PackedStringArray = ["Exploration", "Stratégie", "Vétéran"]

func setup(h: Hud) -> void:
	hud = h
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim = ColorRect.new()
	dim.color = Color(0, 0.01, 0.03, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	add_child(dim)
	pause_panel = _centered(360)
	var vb: VBoxContainer = pause_panel.get_child(0)
	vb.add_child(_stencil("PAUSE", 34))
	_btn(vb, "REPRENDRE", func() -> void: toggle_pause())
	_btn(vb, "PARAMÈTRES", func() -> void:
		pause_panel.visible = false
		settings_panel.visible = true)
	_btn(vb, "COMMENT JOUER", func() -> void:
		pause_panel.visible = false
		help_panel.visible = true)
	var sv: Button = _btn(vb, "SAUVEGARDER", func() -> void: _open_slots(true))
	sv.disabled = hud != null and hud.world != null and hud.world.tutorial != null
	_btn(vb, "CHARGER", func() -> void: _open_slots(false))
	_btn(vb, "RECOMMENCER LA MISSION", func() -> void: _main().call("restart_game"))
	_btn(vb, "MENU PRINCIPAL", func() -> void: _main().call("show_main_menu"))
	_btn(vb, "QUITTER LE JEU", func() -> void: get_tree().quit())
	settings_panel = _centered(520)
	build_settings(settings_panel.get_child(0), func() -> void:
		settings_panel.visible = false
		pause_panel.visible = true
		if hud.world != null:
			hud.world.apply_graphics())
	help_panel = _centered(760)
	var hv: VBoxContainer = help_panel.get_child(0)
	hv.add_child(_stencil("COMMENT JOUER", 30))
	var help_text:=HELP_TEXT
	if GalaxyCampaign.enabled():
		help_text=help_text.replace("Détruisez le palais d’Apophis sur Chulak en protégeant le SGC et vos avant-postes.", "Tenez trois mondes hors Terre dont un libéré des Goa’uld, et gardez un accord actif pendant 90 secondes.")
		help_text+="\n\nMISSIONS [O]  La générale propose des interventions facultatives. G ouvre le passage discret vers un monde hostile reconnu. U intercepte un convoi en vue.\n\nSG-1  Après l’incursion, F9 sélectionne l’équipe. Cliquez sur une compétence pour l’activer. Sur une autre planète, I localise les vestiges et Y lance une fouille. Le laboratoire recrute des archéologues. Cliquez sur la générale pour demander un appui."
	if GameState.flags.has(World.BasePlan.FLAG):
		help_text+="\n\nAU SGC  F12 ouvre l’aile nord de construction et ramène à la Porte. F11 lance la visite. Marchez avec ZQSD ou WASD et maintenez le clic pour regarder autour de vous. Tab change d’étage, E prend l’ascenseur ou l’escalier et Échap rend la main au commandant."
	var hl: Label = UiTheme.label(help_text, 16)
	hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hl.custom_minimum_size = Vector2(720, 0)
	hv.add_child(hl)
	_btn(hv, "RETOUR", func() -> void:
		help_panel.visible = false
		pause_panel.visible = true)
	end_panel = _centered(640)
	slots_panel = _centered(560)

func _open_slots(saving: bool) -> void:
	pause_panel.visible = false
	slots_panel.visible = true
	var vb: VBoxContainer = slots_panel.get_child(0)
	for c: Node in vb.get_children():
		c.queue_free()
	build_slots(vb, saving, hud.world, func() -> void:
		slots_panel.visible = false
		pause_panel.visible = true,
		func(slot: String) -> void: _main().call("load_game", slot))

## One-line description of a save slot for the menus.
static func slot_text(slot: String) -> String:
	return _describe_slot(slot, SaveGame.info(slot))

static func _describe_slot(slot: String, inf: Dictionary) -> String:
	var name: String = "Auto" if slot == "autosave" else "Partie " + slot.substr(4)
	if inf.is_empty():
		return name + "  ·  Vide"
	var t: int = int(float(inf.get("time", 0.0)))
	var ages: Dictionary = inf.get("ages", {})
	var age: int = clampi(int(ages.get("tauri", 1)), 1, GameState.AGE_ROMAN.size() - 1)
	return "%s  ·  %02d:%02d  ·  Âge %s  ·  %s  ·  %s" % [name, t / 60, t % 60, GameState.AGE_ROMAN[age], DIFFICULTIES[clampi(int(inf.get("difficulty", 1)), 0, 2)], str(inf.get("saved", "")).replace("T", " ")]

## Save/load slot list. Saving writes to a manual slot; loading calls on_load(slot).
static func build_slots(vb: VBoxContainer, saving: bool, world: World, on_back: Callable, on_load: Callable) -> void:
	vb.add_child(_stencil("SAUVEGARDER" if saving else "CHARGER UNE PARTIE", 30))
	for slot: String in SaveGame.SLOTS:
		if saving and slot == "autosave":
			continue
		var info: Dictionary = SaveGame.info(slot)
		var b: Button = _btn(vb, _describe_slot(slot, info), func() -> void: pass)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if saving:
			b.pressed.connect(func() -> void:
				var ok: bool = SaveGame.write(world, slot)
				EventBus.alert.emit("Partie sauvegardée" if ok else "Échec de la sauvegarde", "info" if ok else "warn", "", Vector3.ZERO)
				b.text = slot_text(slot))
		else:
			b.disabled = info.is_empty()
			b.pressed.connect(func() -> void: on_load.call(slot))
	_btn(vb, "RETOUR", on_back)

const HELP_TEXT: String = """OBJECTIF  Détruisez le palais d’Apophis sur Chulak en protégeant le SGC et vos avant-postes.

CAMÉRA  Déplacez-vous avec les flèches ou le bord de l’écran. Molette pour zoomer, Q et E ou clic molette maintenu pour pivoter. F1 à F5 pour visiter les mondes connus, Tab pour la carte, Espace pour la dernière alerte.

UNITÉS  Cliquez ou tracez un cadre pour sélectionner. Maj+clic modifie la sélection. Double-cliquez pour sélectionner un type d’unité. Clic droit pour donner un ordre. A pour avancer en attaquant, R pour patrouiller, S pour arrêter, H pour tenir. Maj enchaîne les ordres. Ctrl+A sélectionne les troupes locales. Ctrl+1 à 9 crée un groupe, puis sa touche numérique le rappelle. La touche point sélectionne un ingénieur libre.

ÉCONOMIE  La Terre fournit les réserves et les matériaux. Le naquadah finance les âges, les technologies et les vaisseaux. Construisez une mine (K dans le menu de construction) près de cristaux hors de la Terre ou négociez un accord commercial. Les ingénieurs peuvent aussi transporter le naquadah ou creuser dans les parois du SGC. Construisez des quartiers pour relever la limite de population.

PORTE DES ÉTOILES  Sélectionnez vos unités et appuyez sur G pour composer une adresse et traverser. Le passage est à sens unique. Envoyez un MALP (V) pour reconnaître le terrain, puis construisez un avant-poste pour entraîner des troupes sur place. Cliquez sur « Parler » pour demander un itinéraire aux habitants. L’iris automatique protège la Terre. Ailleurs, défendez la porte avec des troupes et des tourelles.

COMMANDES  F6 ouvre les archives, F7 les technologies et F8 l’économie. P met en pause. Les touches + et − règlent la vitesse. Le menu propose trois emplacements et une sauvegarde automatique toutes les cinq minutes."""

static func _stencil(text: String, size: int) -> Label:
	var l: Label = UiTheme.heading(text, size)
	l.add_theme_font_override("font", UiTheme.font_stencil())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func _btn(parent: Node, text: String, fn: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void:
		Audio.play_ui("click", 0.5)
		fn.call())
	parent.add_child(b)
	return b

func _centered(width: float) -> PanelContainer:
	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = Vector2(width, 0)
	p.visible = false
	cc.add_child(p)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	return p

func _main() -> Node:
	return hud.world.get_parent()

func any_open() -> bool:
	return pause_panel.visible or settings_panel.visible or end_panel.visible or help_panel.visible or slots_panel.visible

func toggle_pause() -> void:
	if end_panel.visible:
		return
	var open: bool = not any_open()
	pause_panel.visible = open
	settings_panel.visible = false
	help_panel.visible = false
	slots_panel.visible = false
	dim.visible = open
	hud.world.paused = open

func show_end() -> void:
	pause_panel.visible = false
	settings_panel.visible = false
	help_panel.visible = false
	dim.visible = true
	var vb: VBoxContainer = end_panel.get_child(0)
	for c: Node in vb.get_children():
		vb.remove_child(c)
		c.queue_free()
	var win: bool = GameState.victory
	var head: Label = _stencil("MISSION ACCOMPLIE" if win else "MISSION ÉCHOUÉE", 44)
	head.add_theme_color_override("font_color", UiTheme.GREEN if win else UiTheme.RED)
	vb.add_child(head)
	var why: Label = UiTheme.label(GameState.over_reason, 19)
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	why.custom_minimum_size = Vector2(600, 0)
	vb.add_child(why)
	var t: int = int(GameState.time)
	var a: Dictionary = GameState.factions["tauri"]["stats"]
	var b: Dictionary = GameState.factions["goauld"]["stats"]
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 40)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(grid)
	var rows: Array = [
		["", "TAU'RI", "GOA'ULD"],
		["Unités entraînées", str(int(a["trained"])), str(int(b["trained"]))],
		["Unités perdues", str(int(a["lost"])), str(int(b["lost"]))],
		["Éliminations", str(int(a["kills"])), str(int(b["kills"]))],
		["Bâtiments perdus", str(int(a["buildings_lost"])), str(int(b["buildings_lost"]))],
		["Ressources récoltées", str(int(float(a["gathered"]))), str(int(float(b["gathered"])))],
		["Mondes contrôlés", str(GameState.planets_owned("tauri")), str(GameState.planets_owned("goauld"))],
	]
	for r: Array in rows:
		for i: int in 3:
			var l: Label = UiTheme.label(str(r[i]), 19, UiTheme.DIM if i == 0 else UiTheme.TEXT, UiTheme.font_bold() if i > 0 else UiTheme.font_regular())
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
			l.custom_minimum_size = Vector2(190 if i == 0 else 110, 0)
			grid.add_child(l)
	var tl: Label = UiTheme.label("Durée  %02d:%02d   ·   %s" % [t / 60, t % 60, DIFFICULTIES[clampi(GameState.difficulty, 0, 2)]], 17, UiTheme.DIM)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tl)
	if GameState.flags.has("tutorial_mode") and GameState.victory:
		_btn(vb, "LANCER LA CAMPAGNE (STRATÉGIE)", func() -> void:
			_main().call("start_expedition"))
	_btn(vb, "REJOUER", func() -> void: _main().call("restart_game"))
	_btn(vb, "MENU PRINCIPAL", func() -> void: _main().call("show_main_menu"))
	var keep_playing := win and hud.world.living()
	_btn(vb, "POURSUIVRE L’EXPÉDITION" if keep_playing else "CONTINUER À OBSERVER", func() -> void:
		end_panel.visible = false
		dim.visible = false
		if keep_playing:
			GalaxyCampaign.continue_after_victory(hud.world))
	_btn(vb, "QUITTER LE JEU", func() -> void: get_tree().quit())
	end_panel.visible = true
	Audio.play_ui("complete" if win else "collapse", 0.8)

class LanguagePicker extends OptionButton:
	func _ready() -> void:
		auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
		add_item("Français")
		add_item("English")
		_sync(Settings.language)
		item_selected.connect(_choose)
		Settings.language_changed.connect(_sync)

	func _sync(code: String) -> void:
		selected=int(code=="en")

	func _choose(i: int) -> void:
		Settings.set_language("en" if i else "fr")

## Fills `vb` with the settings controls. Shared with the main menu.
static func build_settings(vb: VBoxContainer, on_back: Callable) -> void:
	vb.add_child(_stencil("PARAMÈTRES", 30))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)
	grid.add_child(UiTheme.label("Langue",18))
	var lang:=LanguagePicker.new()
	lang.name="Language"
	grid.add_child(lang)
	grid.add_child(UiTheme.label("Qualité graphique", 18))
	var ob: OptionButton = OptionButton.new()
	for s: String in ["Basse", "Moyenne", "Élevée", "Ultra"]:
		ob.add_item(s)
	ob.selected = Settings.graphics
	ob.focus_mode = Control.FOCUS_NONE
	ob.custom_minimum_size = Vector2(220, 0)
	ob.item_selected.connect(func(i: int) -> void:
		Settings.graphics = i
		Settings.save()
		if GameState.world != null:
			GameState.world.call("apply_graphics"))
	grid.add_child(ob)
	for row: Array in [["Volume général", "master_volume"], ["Effets sonores", "sfx_volume"], ["Ambiance", "ambient_volume"], ["Musique", "music_volume"]]:
		grid.add_child(UiTheme.label(str(row[0]), 18))
		var sl: HSlider = HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = float(Settings.get(str(row[1])))
		sl.custom_minimum_size = Vector2(220, 24)
		sl.focus_mode = Control.FOCUS_NONE
		var key: String = str(row[1])
		sl.value_changed.connect(func(v: float) -> void:
			Settings.set(key, v)
			Settings.apply())
		_commit_slider(sl, Settings.save)
		grid.add_child(sl)
	grid.add_child(UiTheme.label("Taille de l’interface", 18))
	var us: HSlider = HSlider.new()
	us.min_value = 0.8
	us.max_value = 1.4
	us.step = 0.1
	us.value = Settings.ui_scale
	us.custom_minimum_size = Vector2(220, 24)
	us.focus_mode = Control.FOCUS_NONE
	_commit_slider(us, func() -> void:
		Settings.ui_scale = us.value
		Settings.save())
	grid.add_child(us)
	for row: Array in [["Défilement au bord de l’écran", "edge_pan"], ["Séquences de la Porte et présentation de SG-1", "cinematic"], ["Ingénieurs fuyant les combats", "worker_flee"]]:
		grid.add_child(UiTheme.label(str(row[0]), 18))
		var cb: CheckButton = CheckButton.new()
		cb.button_pressed = bool(Settings.get(str(row[1])))
		cb.focus_mode = Control.FOCUS_NONE
		var key2: String = str(row[1])
		cb.toggled.connect(func(on: bool) -> void:
			Settings.set(key2, on)
			Settings.save())
		grid.add_child(cb)
	_btn(vb, "RETOUR", on_back)

static func _commit_slider(slider: HSlider, commit: Callable) -> void:
	slider.scrollable = false
	slider.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			commit.call())
	slider.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_released("ui_left") or event.is_action_released("ui_right"):
			commit.call())
