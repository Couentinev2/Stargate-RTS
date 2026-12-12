extends Control
## A short, non-blocking signature beneath the HUD. The live camera and orders
## keep working as soon as the player changes worlds.
const Palette := preload("res://scripts/world/offworld.gd")
const DURATION := 1.76
var world: World
var elapsed := 0.
var title := ""
var address := []
var accent := Color.WHITE
var name_font: Font
var rim: ColorRect
var wave: ShaderMaterial

static func install(w: World) -> void:
	if not w.with_ui or w.headless:
		return
	var layer := CanvasLayer.new()
	layer.layer = 9
	layer.name = "Arrival"
	w.add_child(layer)
	var card := new()
	card.world = w
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	var font := FontVariation.new()
	font.base_font = UiTheme.font_semi()
	font.spacing_glyph = 4
	name_font = font
	rim = ColorRect.new()
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.show_behind_parent = true
	add_child(rim)
	rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wave = ShaderMaterial.new()
	wave.shader = preload("res://shaders/arrival_wave.gdshader")
	rim.material = wave
	EventBus.active_zone_changed.connect(_arrive)
	_end()

func _arrive(id: String) -> void:
	if world.paused or world.user_paused or GameState.over or not world.with_ui:
		_end()
		return
	title = tr(UiTheme.world_name(id)).to_upper()
	address = DataDB.planets.get(id,{}).get("address",[])
	accent = Color("#83cef1")
	if Palette.LANDS.has(id):
		accent = Color(Palette.LANDS[id][3]).lerp(Color.WHITE,.17)
	elapsed = 0.
	rim.visible = Settings.graphics>0
	wave.set_shader_parameter("phase",0.)
	Audio.play_ui("gate_shift",.42)
	show()
	set_process(true)
	queue_redraw()

func _end() -> void:
	hide()
	set_process(false)

func _process(dt: float) -> void:
	elapsed += dt
	if elapsed>=DURATION or world.paused or world.user_paused or GameState.over:
		_end()
		return
	if rim.visible:
		wave.set_shader_parameter("phase",minf(elapsed/.68,1.))
		if elapsed>.68:
			rim.hide()
	queue_redraw()

func _draw() -> void:
	var alpha := smoothstep(.0,.17,elapsed)*(1.-smoothstep(1.09,DURATION,elapsed))
	var center := Vector2(size.x*.5,maxf(129.,size.y*.213)).round()
	var font_size := clampi(roundi(size.y*.038),24,39)
	var text_width := name_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var radius := maxf(177.,text_width*.5+99.)
	var width := radius*smoothstep(.0,.46,elapsed)
	var h := 1.*font_size
	# Soft dark backing keeps white type legible over snow and desert alike.
	var bg := Color(.008,.036,.057,.74*alpha)
	var clear := Color(.008,.036,.057,0.)
	for s in [-1.,1.]:
		var top := center+Vector2(0,-h*.85)
		var bot := center+Vector2(0,h*1.01)
		draw_polygon(PackedVector2Array([top,bot,bot+Vector2(s*radius*1.34,0),top+Vector2(s*radius*1.34,0)]),PackedColorArray([bg,bg,clear,clear]))
		var x := text_width*.5+18.
		if width>x:
			draw_line(center+Vector2(s*x,-2),center+Vector2(s*width,-2),Color(accent,alpha*.81),1.5,true)
			draw_circle(center+Vector2(s*x,-2),2.,Color(accent,alpha))
	var origin := center+Vector2(-text_width*.5,font_size*.24)
	draw_string_outline(name_font,origin,title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,5,Color(.018,.055,.083,alpha*.87))
	draw_string(name_font,origin,title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color(.94,.98,1.,alpha))
	if Settings.graphics>0:
		var n := mini(6,address.size())
		for i in n:
			var a := smoothstep(.09+i*.056,.26+i*.056,elapsed)
			var p := center+Vector2((i-(n-1)*.5)*24.-7.,font_size*.54)
			UiTheme.draw_glyph(self,Rect2(p,Vector2(14,14)),int(address[i]),Color(accent,a*alpha),1.5)
