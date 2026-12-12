extends MeshInstance3D
## Heavy canvas pulled over mothballed bays. One indexed sheet, one draw per
## sector. No collision or discovery flag, the blast door controls access.
const FABRIC := preload("res://shaders/sgc_covers.gdshader")
const BAYS := {"B":Vector2.RIGHT,"C":Vector2.LEFT,"D":Vector2.DOWN}
static var _sheets := {}
static var _ink := {}
var bay: String

func _paint(lang: String) -> void:
	var key:=lang+bay
	if not _ink.has(key):
		_ink[key]=_decal(bay,lang)
	(material_override as ShaderMaterial).set_shader_parameter("ink",_ink[key])

static func fit(z: PlanetZone,id: String,r: Rect2) -> void:
	var cover := new()
	cover.name="Canvas_"+id
	cover.position=Vector3(r.get_center().x,0.,r.get_center().y)
	var shade:=ShaderMaterial.new()
	shade.shader=FABRIC
	# Opaque canvas goes after the fog pass, with full depth testing. The
	# printed cover remains legible even though the floor stays undiscovered.
	shade.render_priority=104
	shade.set_shader_parameter("extent",r.size*.5)
	shade.set_shader_parameter("pull",BAYS[id])
	cover.bay=id
	if not _sheets.has(r.size):
		_sheets[r.size]=_tailor(r.size)
	cover.mesh=_sheets[r.size]
	cover.material_override=shade
	cover._paint(Settings.language)
	Settings.language_changed.connect(cover._paint)
	cover.extra_cull_margin=1.4
	z.decor.add_child(cover)

static func retract(z: PlanetZone,id: String,delay: float,duration: float) -> void:
	var cover:=z.decor.get_node_or_null("Canvas_"+id) as MeshInstance3D
	if cover!=null:
		var shade:=cover.material_override as ShaderMaterial
		var fold:=func(t: float) -> void: shade.set_shader_parameter("opening",t)
		var sweep:=cover.create_tween().tween_method(fold,0.,1.,duration)
		sweep.set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

static func remove(z: PlanetZone,id: String) -> void:
	var cover:=z.decor.get_node_or_null("Canvas_"+id)
	if cover!=null:
		z.decor.remove_child(cover)
		cover.queue_free()

static func _tailor(size: Vector2) -> ArrayMesh:
	# Weave a grid with vertical pleats at the edges, a slack hem on the
	# concrete and gently tensioned ridges over uneven storage frames.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half:=size*.5
	var cols:=roundi(size.x*4.)
	var rows:=roundi(size.y*4.)
	for j in rows+1:
		var z:=j*.25-half.y
		for i in cols+1:
			var x:=i*.25-half.x
			var dx:=half.x-absf(x)
			var dz:=half.y-absf(z)
			var side:=minf(dx,dz)
			var edge:=1.-smoothstep(2.,5.6,side)
			var u:=z+dx*.24*sin(1.05*z)
			var v:=x+dz*.25*sin(.86*x)
			var tuck_x:=sin(3.42*u+.41*sin(u*7.))+.41*sin(5.7*u+dx*.91)
			var tuck_z:=sin(3.17*v+.25*cos(v*6.))+.52*sin(5.6*v+dz*.77)
			var fold_x:=tuck_x*(1.-smoothstep(1.4,6.5,dx))
			var fold_z:=tuck_z*(1.-smoothstep(1.4,6.5,dz))
			var folds:=fold_x+fold_z
			var crest:=minf(dx+fold_x*.18,dz+fold_z*.18)
			var shoulder:=smoothstep(.18,2.45,crest)
			var crown:=3.97+.37*cos(x*.39)*cos(z*.64)+.18*sin(.92*z-.63*x)
			crown-=.63*(1.-smoothstep(.0,1.3,absf(z-6.4)))+.38*(1.-smoothstep(.0,1.15,absf(x+5.7)))
			var height:=.075+crown*shoulder+.185*folds*smoothstep(.0,1.,side)
			height+=.14*sin(.85*z+x*1.75+sin(x*.53))*shoulder
			height+=.18*sin(4.3*crest)*edge+.09*sin(x*1.53+z*2.)+.17*edge
			var point:=Vector3(x,maxf(.045,height),z)
			# Stagger the pooled fabric while keeping the hem inside the room.
			point.x-=signf(x)*(.40-.19*fold_x+.10*sin(z*1.7))*edge
			point.z-=signf(z)*(.40-.15*fold_z+.11*cos(x*2.))*edge
			st.set_uv(Vector2(x,z))
			st.set_color(Color(edge,shoulder,clampf(folds*.18+.5,0.,1.),1.))
			st.add_vertex(point)
			if i<cols and j<rows:
				var a:=j*(cols+1)+i
				var b:=a+cols+1
				for idx: int in [a,a+1,b,b,a+1,b+1]:
					st.add_index(idx)
	st.generate_normals()
	return st.commit()

static func _decal(id: String,lang: String) -> Texture2D:
	# Single-channel paint mask. Vector stencil artwork stays attached to the
	# folds, including while the canvas is being gathered up.
	var letter:String={
		"B":"M0 0H176L230 53V129L195 157L230 186V263L178 315H0Z M60 52V130H149L171 111V72L150 52Z M60 183V263H150L171 244V204L149 183Z",
		"C":"M50 0H178L230 52V103H167V71L149 53H79L60 72V244L79 263H150L167 245V211H230V264L179 315H52L0 263V52Z",
		"D":"M0 0H160L230 69V246L160 315H0Z M62 54V261H132L169 224V91L132 54Z"
	}[id]
	var markup:='''<svg width="768" height="640" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 768 640">
	<g fill="white" fill-rule="evenodd">
	<rect x="34" y="34" width="700" height="572" rx="15" fill="none" stroke="white" stroke-width="10"/>
	<path d="M34 182V34H170 M598 34H734V182 M734 458V606H598 M170 606H34V458" fill="none" stroke="white" stroke-width="20"/>
	<g transform="translate(149 80) scale(.97)" fill="none" stroke="white" stroke-width="15">
	<path d="M50 7H8V33H47V59H4 M117 7H78V59H117 M78 33H112 M181 7H143V59H181 M201 7H255 M228 8V66 M315 7H277V59H315 M277 33H312 M341 0V59H380V0 M414 66V7H453V34H414 M433 34L457 64"/>
	</g>
	<path d="M100 309H300V478H100Z M200 351A19 19 0 1 0 207 388L217 439H183L193 388A19 19 0 0 0 200 351Z"/>
	<path d="M139 329V279A61 61 0 0 1 261 279V329" fill="none" stroke="white" stroke-width="33"/>
	<path d="M363 182V493" stroke="white" stroke-width="8"/>
	<path transform="translate(421 180)" d="%s"/>
	<path transform="translate(295 532)" d="M0 0H74V30H18V40H74V52H0V20H56V12H0Z M95 0H167V52H95Z M113 11V21H149V11Z M113 31V41H149V31Z"/>
	<path d="M123 557H258 M510 557H645" stroke="white" stroke-width="6"/>
	</g></svg>''' % letter
	if lang=="en":
		markup=markup.replace("translate(149 80)","translate(182 80)").replace(
			"M315 7H277V59H315 M277 33H312 M341 0V59H380V0 M414 66V7H453V34H414 M433 34L457 64",
			"M288 7H327V59H288Z M365 66V7H404V34H365 M384 34L408 64")
	var image:=Image.new()
	image.load_svg_from_string(markup)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
