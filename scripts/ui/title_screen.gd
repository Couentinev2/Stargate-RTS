class_name TitleScreen
extends Control
## Front end for the expedition, saves and settings.

const KEY_ART: String = "res://assets/ui/expedition_title.jpg"
const INK: Color = Color("dfeef1")
const MUTED: Color = Color("9ebac5")
const ICE: Color = Color("8cdee5")
const GOLD: Color = Color("e0b980")
const NIGHT: Color = Color("101f29")
const SCRIM: Shader = preload("res://shaders/title_scrim.gdshader")
const FALLBACK: Shader = preload("res://shaders/title_fallback.gdshader")

var _languages: HBoxContainer
var _rail: ScrollContainer
var _footer: Label
var _shade: ShaderMaterial
var _hero: LabelSettings
var _subtitle: Label
var _sections: Array[VBoxContainer] = []
var _active_section: VBoxContainer
var _main_section: VBoxContainer

func setup(start_expedition: Callable, load_game: Callable, latest_save: String) -> void:
	theme = _title_theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_backdrop()
	_build_languages()
	var column: VBoxContainer = _build_rail()

	_main_section = _section(column, "ExpeditionMenu")
	var saves: VBoxContainer = _section(column, "Saves")
	var settings: VBoxContainer = _section(column, "Settings")
	if latest_save != "":
		var resume: Button = _card(_main_section, "Reprendre l’expédition", GameMenus.slot_text(latest_save),
			load_game.bind(latest_save), true)
		resume.name = "Continue"
	var start_label: String = "Lancer l’expédition" if latest_save.is_empty() else "Nouvelle expédition"
	_card(_main_section, start_label, "Fondez des bases, scellez des alliances et déployez votre flotte.",
		start_expedition, latest_save.is_empty()).name = "StartExpedition"

	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	_main_section.add_child(actions)
	var load_button: Button = _action(actions, "Charger", _show.bind(saves))
	load_button.name = "LoadGame"
	load_button.disabled = latest_save == ""
	if load_button.disabled:
		load_button.tooltip_text = "Aucune sauvegarde disponible"
	_action(actions, "Paramètres", _show.bind(settings)).name = "SettingsButton"
	_action(actions, "Quitter", get_tree().quit).name = "Quit"

	GameMenus.build_slots(saves, false, null, _show.bind(_main_section), load_game)
	GameMenus.build_settings(settings, _show.bind(_main_section))
	for section: VBoxContainer in [saves, settings]:
		var section_title: Label = section.get_child(0) as Label
		section_title.add_theme_font_override("font", UiTheme.font_bold())
		section_title.add_theme_font_size_override("font_size", 26)
		section_title.add_theme_color_override("font_color", GOLD)
		section_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		for child: Node in section.get_children():
			if child is Button:
				_style_button(child, false)
				(child as Button).focus_mode = Control.FOCUS_ALL
			if child is GridContainer:
				for field: Node in child.get_children():
					if field is Slider or field is BaseButton:
						(field as Control).focus_mode = Control.FOCUS_ALL

	_footer = UiTheme.label("Projet de fans non commercial, indépendant des ayants droit.", 15, MUTED, UiTheme.font_regular())
	_footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	add_child(_footer)
	resized.connect(_layout)
	_layout()
	_show(_main_section, false)

func _build_languages() -> void:
	_languages=HBoxContainer.new()
	_languages.name="Languages"
	add_child(_languages)
	_languages.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_languages.offset_left=-259
	_languages.offset_bottom=70
	_languages.grow_horizontal=GROW_DIRECTION_BEGIN
	_languages.offset_right=-38
	_languages.offset_top=28
	_languages.add_theme_constant_override("separation",5)
	for code: String in ["fr","en"]:
		var button:=_action(_languages,"Français" if code=="fr" else "English",Settings.set_language.bind(code))
		button.auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
		button.name=code.to_upper()
		button.custom_minimum_size=Vector2(108,42)
	Settings.language_changed.connect(_refresh_languages)
	_refresh_languages(Settings.language)

func _refresh_languages(code: String) -> void:
	for b: Button in _languages.get_children():
		var active:=b.name==code.to_upper()
		_style_button(b,active)
		b.add_theme_color_override("font_color",GOLD if active else INK)

func _build_backdrop() -> void:
	var art: Texture2D
	if ResourceLoader.exists(KEY_ART, "Texture2D"):
		art = load(KEY_ART) as Texture2D
	if art != null:
		var image: TextureRect = TextureRect.new()
		image.texture = art
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_add_backdrop_layer(image)
	else:
		var animated: ColorRect = ColorRect.new()
		var fallback: ShaderMaterial = ShaderMaterial.new()
		fallback.shader = FALLBACK
		animated.material = fallback
		_add_backdrop_layer(animated)

	var scrim: ColorRect = ColorRect.new()
	_shade = ShaderMaterial.new()
	_shade.shader = SCRIM
	scrim.material = _shade
	_add_backdrop_layer(scrim)

func _add_backdrop_layer(layer: Control) -> void:
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(layer)

func _build_rail() -> VBoxContainer:
	_rail = ScrollContainer.new()
	_rail.name = "MenuRail"
	_rail.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_rail.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rail.follow_focus = true
	add_child(_rail)
	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rail.add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 22)
	center.add_child(column)

	var heading: VBoxContainer = VBoxContainer.new()
	heading.add_theme_constant_override("separation", 0)
	column.add_child(heading)
	var title: Label = UiTheme.label("STARGATE")
	var tracked: FontVariation = FontVariation.new()
	tracked.base_font = UiTheme.font_bold()
	tracked.spacing_glyph = 5
	_hero = LabelSettings.new()
	_hero.font = tracked
	_hero.font_color = INK
	_hero.shadow_color = Color(0, 0, 0, 0.45)
	_hero.shadow_size = 6
	_hero.shadow_offset = Vector2(0, 4)
	title.label_settings = _hero
	title.auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
	heading.add_child(title)
	_subtitle = UiTheme.label("EXPÉDITION", 30, GOLD, UiTheme.font_goauld())
	heading.add_child(_subtitle)
	var rule: ColorRect = ColorRect.new()
	rule.color = ICE
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size = Vector2(56, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(rule)
	return column

func _layout() -> void:
	var left: float = clampf(size.x * 0.058, 30.0, 140.0)
	var width: float = minf(size.x - left * 2.0, clampf(size.x * 0.29, 490.0, 560.0))
	_rail.offset_left = left
	_rail.offset_right = left + width
	_rail.offset_top = 38
	_rail.offset_bottom = -68
	var center: CenterContainer = _rail.get_child(0) as CenterContainer
	(center.get_child(0) as Control).custom_minimum_size.x = maxf(0.0, width - 14.0)
	_shade.set_shader_parameter("interface_edge", clampf((left + width) / maxf(size.x, 1.0), 0.28, 0.80))
	_footer.offset_left = left
	_footer.offset_top = -45
	_footer.offset_bottom = -15

func _section(parent: VBoxContainer, id: String) -> VBoxContainer:
	var section: VBoxContainer = VBoxContainer.new()
	section.name = id
	section.add_theme_constant_override("separation", 10)
	section.hide()
	_sections.append(section)
	parent.add_child(section)
	return section

func _show(section: VBoxContainer, focus: bool = true) -> void:
	_active_section = section
	_hero.font_size = 96 if section == _main_section else 54
	_subtitle.add_theme_font_size_override("font_size", 30 if section == _main_section else 22)
	for sibling: VBoxContainer in _sections:
		sibling.visible = sibling == section
	_rail.scroll_vertical = 0
	if not focus:
		return
	var first_control: Control = _first_focusable(section)
	if first_control != null:
		first_control.grab_focus.call_deferred()

func _first_focusable(parent: Node) -> Control:
	for node: Node in parent.get_children():
		var child: Control = node as Control
		if child == null or not child.visible or (child is BaseButton and (child as BaseButton).disabled):
			continue
		if child.focus_mode == Control.FOCUS_ALL:
			return child
		var first: Control = _first_focusable(child)
		if first != null:
			return first
	return null

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and _active_section != _main_section:
		_show(_main_section)
		get_viewport().set_input_as_handled()

func _card(parent: Node, title: String, details: String, callback: Callable, primary: bool = false) -> Button:
	var button: Button = _action(parent, "", callback, primary)
	button.tooltip_text = "%s\n%s" % [title, details]
	button.accessibility_name = title
	button.accessibility_description = details
	button.custom_minimum_size.y = 76.0
	var cells: HBoxContainer = HBoxContainer.new()
	cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cells.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cells.offset_left = 20
	cells.offset_right = -20
	button.add_child(cells)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_theme_constant_override("separation", 0)
	cells.add_child(texts)
	texts.add_child(UiTheme.label(title, 26, INK, UiTheme.font_bold()))
	var description: Label = UiTheme.label(details, 18, MUTED, UiTheme.font_regular())
	description.clip_text = true
	description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(description)
	var arrow: Label = UiTheme.label("›", 32, GOLD if primary else ICE, UiTheme.font_regular())
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cells.add_child(arrow)
	return button

func _action(parent: Node, caption: String, callback: Callable, primary: bool = false) -> Button:
	var button: Button = GameMenus._btn(parent, caption, callback)
	button.focus_mode = Control.FOCUS_ALL
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(button, primary)
	return button

func _style_button(button: Button, primary: bool) -> void:
	var line: Color = GOLD if primary else Color(0.34, 0.57, 0.66, 0.68)
	var fill: Color = Color(0.105, 0.211, 0.252, 0.93) if primary else Color(NIGHT, 0.90)
	button.add_theme_stylebox_override("normal", _button_box(fill, line, primary))
	button.add_theme_stylebox_override("hover", _button_box(Color(0.14, 0.29, 0.34, 0.97), ICE, primary))
	button.add_theme_stylebox_override("pressed", _button_box(Color(0.14, 0.26, 0.30, 0.99), GOLD, primary))
	button.add_theme_stylebox_override("disabled", _button_box(Color(NIGHT, 0.70), Color(0.27, 0.40, 0.46, 0.6), false))
	button.add_theme_stylebox_override("focus", _button_box(Color.TRANSPARENT, ICE, false))
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", ICE)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_color_override("font_focus_color", INK)
	button.add_theme_color_override("font_disabled_color", Color("798c95"))

func _title_theme() -> Theme:
	var title_theme: Theme = UiTheme.theme().duplicate() as Theme
	var edge: Color = Color(0.34, 0.57, 0.66, 0.68)
	var track: StyleBoxFlat = UiTheme.box(Color(NIGHT, 0.95), edge, 1, 2, 3)
	var fill: StyleBoxFlat = UiTheme.box(GOLD, GOLD, 0, 2, 3)
	title_theme.set_stylebox("slider", "HSlider", track)
	title_theme.set_stylebox("grabber_area", "HSlider", fill)
	title_theme.set_stylebox("grabber_area_highlight", "HSlider", UiTheme.box(ICE, ICE, 0, 2, 3))
	title_theme.set_stylebox("scroll", "VScrollBar", UiTheme.box(Color(NIGHT, 0.6), Color.TRANSPARENT, 0, 2, 3))
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		title_theme.set_stylebox(state, "VScrollBar", UiTheme.box(edge if state == "grabber" else ICE, Color.TRANSPARENT, 0, 2, 3))
	title_theme.set_stylebox("normal", "OptionButton", _button_box(Color(NIGHT, 0.9), edge, false))
	title_theme.set_stylebox("hover", "OptionButton", _button_box(Color(NIGHT, 0.95), ICE, false))
	title_theme.set_stylebox("pressed", "OptionButton", _button_box(Color(NIGHT, 0.95), GOLD, false))
	title_theme.set_stylebox("focus", "OptionButton", _button_box(Color.TRANSPARENT, ICE, false))
	return title_theme

func _button_box(fill: Color, line: Color, primary: bool) -> StyleBoxFlat:
	var style: StyleBoxFlat = UiTheme.box(fill, line, 1, 2, 12)
	if primary:
		style.border_width_left = 3
	return style
