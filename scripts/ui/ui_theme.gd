class_name UiTheme
extends RefCounted
## Tau'ri military UI theme (navy panels, yellow accents, stencil headings) plus Goa'uld gold/obsidian accents.

const NAVY: Color = Color(0.055, 0.075, 0.105, 0.94)
const NAVY_LIGHT: Color = Color(0.1, 0.135, 0.18, 0.96)
const LINE: Color = Color(0.33, 0.42, 0.5, 0.9)
const YELLOW: Color = Color(0.96, 0.78, 0.16)
const TEXT: Color = Color(0.88, 0.92, 0.95)
const DIM: Color = Color(0.58, 0.65, 0.72)
const RED: Color = Color(0.95, 0.3, 0.22)
const GREEN: Color = Color(0.4, 0.9, 0.5)
const BLUE: Color = Color(0.35, 0.65, 1.0)
const GOLD: Color = Color(0.95, 0.74, 0.3)
const OBSIDIAN: Color = Color(0.07, 0.05, 0.04, 0.95)

static var _theme: Theme

static func font_regular() -> Font: return Kit.font("SairaCondensed-Regular.ttf")
static func font_semi() -> Font: return Kit.font("SairaCondensed-SemiBold.ttf")
static func font_bold() -> Font: return Kit.font("SairaCondensed-Bold.ttf")
static func font_stencil() -> Font: return Kit.font("SairaStencilOne-Regular.ttf")
static func font_goauld() -> Font: return Kit.font("Cinzel[wght].ttf")

static func box(bg: Color, border: Color, bw: int = 1, radius: int = 2, margin: int = 8) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s

## Panel with a yellow accent line along the top edge.
static func panel_box(accent: Color = YELLOW) -> StyleBoxFlat:
	var s: StyleBoxFlat = box(NAVY, LINE, 1, 2, 10)
	s.border_width_top = 3
	s.border_color = LINE
	s.border_blend = false
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 6
	# top accent is drawn by using a separate colour via expand trick: simply tint the whole border and overlay in hud
	s.border_color = Color(accent.r, accent.g, accent.b, 0.85)
	s.border_width_left = 1
	s.border_width_right = 1
	s.border_width_bottom = 1
	return s

static func goauld_box() -> StyleBoxFlat:
	var s: StyleBoxFlat = box(OBSIDIAN, GOLD, 2, 0, 12)
	s.border_width_top = 4
	s.border_width_bottom = 4
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 8
	return s

static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t: Theme = Theme.new()
	t.default_font = font_semi()
	t.default_font_size = 18
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("panel", "PanelContainer", panel_box())
	t.set_stylebox("panel", "Panel", panel_box())
	# buttons
	var bn: StyleBoxFlat = box(NAVY_LIGHT, LINE, 1, 2, 8)
	var bh: StyleBoxFlat = box(Color(0.16, 0.21, 0.27, 0.98), YELLOW, 1, 2, 8)
	var bp: StyleBoxFlat = box(Color(0.3, 0.26, 0.1, 0.98), YELLOW, 2, 2, 8)
	var bd: StyleBoxFlat = box(Color(0.07, 0.08, 0.1, 0.8), Color(0.2, 0.24, 0.28), 1, 2, 8)
	t.set_stylebox("normal", "Button", bn)
	t.set_stylebox("hover", "Button", bh)
	t.set_stylebox("pressed", "Button", bp)
	t.set_stylebox("disabled", "Button", bd)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", YELLOW)
	t.set_color("font_pressed_color", "Button", YELLOW)
	t.set_color("font_disabled_color", "Button", Color(0.4, 0.44, 0.48))
	t.set_font("font", "Button", font_bold())
	t.set_font_size("font_size", "Button", 18)
	# sliders, checkboxes, option buttons inherit most defaults; restyle the obvious parts
	t.set_stylebox("normal", "OptionButton", bn)
	t.set_stylebox("hover", "OptionButton", bh)
	t.set_stylebox("pressed", "OptionButton", bp)
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	t.set_stylebox("normal", "CheckButton", StyleBoxEmpty.new())
	t.set_stylebox("hover", "CheckButton", StyleBoxEmpty.new())
	t.set_stylebox("pressed", "CheckButton", StyleBoxEmpty.new())
	t.set_stylebox("focus", "CheckButton", StyleBoxEmpty.new())
	t.set_color("font_color", "CheckButton", TEXT)
	t.set_color("font_hover_color", "CheckButton", YELLOW)
	t.set_color("font_pressed_color", "CheckButton", YELLOW)
	var sl: StyleBoxFlat = box(Color(0.02, 0.03, 0.04), LINE, 1, 2, 0)
	sl.content_margin_top = 4
	sl.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", sl)
	var sla: StyleBoxFlat = box(YELLOW, YELLOW, 0, 2, 0)
	sla.content_margin_top = 4
	sla.content_margin_bottom = 4
	t.set_stylebox("grabber_area", "HSlider", sla)
	t.set_stylebox("grabber_area_highlight", "HSlider", sla)
	t.set_stylebox("panel", "PopupMenu", box(NAVY, YELLOW, 1, 2, 6))
	t.set_stylebox("hover", "PopupMenu", box(Color(0.3, 0.26, 0.1), YELLOW, 0, 0, 2))
	t.set_stylebox("panel", "TooltipPanel", box(Color(0.03, 0.04, 0.06, 0.97), YELLOW, 1, 2, 8))
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_stylebox("background", "ProgressBar", box(Color(0.02, 0.03, 0.04), LINE, 1, 1, 0))
	t.set_stylebox("fill", "ProgressBar", box(YELLOW, YELLOW, 0, 1, 0))
	var sep: StyleBoxLine = StyleBoxLine.new()
	sep.color = LINE
	sep.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep)
	_theme = t
	return t

static func label(text: String, size: int = 18, color: Color = TEXT, f: Font = null) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if f != null:
		l.add_theme_font_override("font", f)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func heading(text: String, size: int = 22, color: Color = YELLOW) -> Label:
	return label(text, size, color, font_stencil())

## Draw an original constellation-style glyph for gate symbol number `n` (1..39).
static func draw_glyph(ci: CanvasItem, rect: Rect2, n: int, color: Color, width: float = 1.6) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = n * 9973 + 17
	var count: int = 4 + rng.randi() % 3
	var pts: PackedVector2Array = PackedVector2Array()
	var c: Vector2 = rect.get_center()
	var r: float = minf(rect.size.x, rect.size.y) * 0.42
	var a: float = rng.randf() * TAU
	for i: int in count:
		a += rng.randf_range(0.7, 2.2)
		var rr: float = r * rng.randf_range(0.35, 1.0)
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	for i: int in count - 1:
		ci.draw_line(pts[i], pts[i + 1], color, width, true)
	if rng.randf() < 0.4:
		ci.draw_line(pts[count - 1], pts[0], color, width, true)
	for p: Vector2 in pts:
		ci.draw_circle(p, width * 1.5, color)

static func owner_color(o: String) -> Color:
	match o:
		"tauri": return BLUE
		"allied": return GREEN
		"goauld": return Color(1.0, 0.6, 0.15)
		"contested": return RED
		"neutral": return Color(0.85, 0.8, 0.6)
	return Color(0.5, 0.55, 0.6)

static func owner_text(o: String) -> String:
	match o:
		"tauri": return "Tau'ri"
		"allied": return "Allied"
		"goauld": return "Goa'uld"
		"contested": return "Contested"
		"neutral": return "Neutral"
	return "Unclaimed"

static func stage_text(s: int) -> String:
	return ["Unknown", "Address known", "Scouted", "Explored"][clampi(s, 0, 3)]
