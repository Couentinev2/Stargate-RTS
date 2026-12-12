extends RefCounted
## Span components are authored along +Z. The stone piers stand on the river
## bed, and the deck is level with the navigation envelope at local Y=0.
const Detail := preload("res://scripts/world/static_detail.gd")
const Art := preload("res://scripts/world/offworld.gd")
const SIDES := [-1.,1.]

static func _bar(n: Node3D, a: Vector3, b: Vector3, radius: float, m: Material) -> void:
	var rod := Kit.cyl(n,radius,a.distance_to(b),(a+b)*.5,m,7)
	rod.quaternion = Quaternion(Vector3.UP,a.direction_to(b))

static func _beam(n: Node3D,a: Vector3,b: Vector3,width: float,m: Material) -> void:
	var rail := Kit.box(n,Vector3(width,width,a.distance_to(b)+.06),(a+b)*.5,m)
	rail.quaternion = Quaternion(Vector3.BACK,a.direction_to(b))

static func bridge(z: PlanetZone, span: Dictionary) -> void:
	var n := Decor._node(z,span.p,PI*.5 if span.east else 0.)
	n.name = "Crossing"
	var w: float = span.side+.94
	var palette: Array = Art.LANDS[z.id]
	var wood := z.id in ["cimmeria","nox","chulak"]
	var high := z.id in ["tollana","tollan"]
	var base := Kit.tmat("span_base_"+z.id,palette[1],Color(palette[4]),.205,.16)
	var trim := Kit.mat("span_band_"+z.id,Color(palette[3]),.41,.45)
	var charcoal := Kit.tmat("span_black","concrete_wall",Color("#252838"),.38,.37)
	var boards := Kit.tmat("span_wood","rock_cave",Color("#b98664"),.49)
	var board_dark := Kit.tmat("span_wood_dark","rock_cave",Color("#936a4a"),.37)
	var metal := Kit.tmat("span_steel","metal_plates",Color("#879bb8"),.4,.49)
	var bark := Kit.tmat("span_bark","rock_wet_dark",Color("#957157"),.28)
	var rope := Kit.mat("span_rope",Color("#ba9d77"))
	var lamp := Kit.mat("span_light_"+z.id,Color(palette[3]),.27,.37,Color(palette[3]),2.1)
	var snow := Kit.tmat("span_snow","snow",Color("#e0f1fa"),.47)
	var floor_mat := base
	if z.id=="tollan":
		floor_mat = metal
	elif z.id=="tollana":
		floor_mat = Kit.mat("span_pearl", Color("#b8c9d0"), .31, .23)
	Kit.box(n,Vector3(w*2.,.63,28.7),Vector3(0,-.48,0),charcoal)
	var parts := 42 if wood else 14
	var step := 28.7/parts
	for i in parts:
		var depth := -14.35+(i+.5)*step
		if wood:
			Kit.box(n,Vector3(w*2.+sin(i*8.3)*.26,.181,step-.021),Vector3(0,-.058,depth),boards if i%3!=1 else board_dark)
		else:
			for j in 4:
				Kit.box(n,Vector3(w*.5-.031,.18,step-.036),Vector3((j-1.5)*.5*w,-.058,depth),floor_mat)
		for s: float in SIDES:
			if z.id == "cimmeria" and sin(i*1.5+s*1.82)>.19:
				Kit.box(n,Vector3(.91,.08,step),Vector3((w-.78)*s,.051,depth),snow)
			if z.id in ["abydos","tollan","heliopolis"]:
				Kit.box(n,Vector3(.11,.023,step*.79),Vector3((w-1.42)*s,.035,depth),trim)
	# The centre of the deck stays clear. All posts and raised lamps sit on
	# the outer edge, beyond the A* lane.
	for s: float in SIDES:
		var x := s*(w-.23)
		var core := board_dark if wood else charcoal
		Kit.box(n,Vector3(.55,.51,28.9),Vector3(x,.1,0),core)
		Kit.box(n,Vector3(.58,.097,28.96),Vector3(x,.34,0),snow if z.id=="cimmeria" else trim)
		for end: float in SIDES:
			Kit.pyramid(n,1.75,7.5,3.74,Vector3(x,-4.04,8.4*end),base,.77)
			Kit.box(n,Vector3(1.58,.36,3.29),Vector3(x,-.65,8.4*end),trim)
			_beam(n,Vector3(x,-3.23,8.2*end),Vector3(x,-.54,3.48*end),.62,core)
			var foot := Vector3(x,0,12.8*end)
			Kit.pyramid(n,1.75,2.41,1.78,foot+Vector3.UP*.21,base,.67)
			Kit.box(n,Vector3(1.38,.16,1.38),foot+Vector3.UP*1.41,trim)
			match z.id:
				"abydos":
					Kit.pyramid(n,1.12,3.18,1.12,foot+Vector3.UP*3.06,base,.7)
					Kit.pyramid(n,.95,.93,.95,foot+Vector3.UP*5.,trim,.05)
					Kit.box(n,Vector3(.32,2.15,.076),foot+Vector3(0,3.,.55*end),trim,Vector3(-3.*end,0,0))
					Kit.cyl(n,.31,.1,foot+Vector3(0,3.9,.54*end),lamp,12,1.,Vector3(90,0,0))
				"tollan":
					Kit.pyramid(n,1.38,3.02,1.38,foot+Vector3.UP*2.95,charcoal,.77)
					Kit.box(n,Vector3(.29,2.5,1.41),foot+Vector3.UP*2.98,lamp)
					Kit.pyramid(n,1.44,.46,1.44,foot+Vector3.UP*4.55,trim,.48)
				"tollana":
					for i in range(-1,2):
						var h := 4.5-absf(i)*1.31
						Kit.pyramid(n,.31,h,.85,foot+Vector3(i*.416,1.46+h*.5,0),lamp if i==0 else floor_mat,.27)
				"chulak":
					Kit.cyl(n,.31,4.05,foot+Vector3.UP*3.46,bark,8,.72)
					Kit.cyl(n,.47,.46,foot+Vector3.UP*5.39,trim,7,.02)
					Kit.box(n,Vector3(1.93,.135,.18),foot+Vector3.UP*4.88,trim)
					DynastyArch._banner(n,foot+Vector3(0,4.78,.33),1.57,2.8)
				"heliopolis":
					Kit.cyl(n,.47,2.47,foot+Vector3.UP*2.46,base,8,.79)
					Kit.torus(n,.73,.88,foot+Vector3.UP*4.49,lamp,Vector3(90,0,0))
					Kit.sphere(n,.21,foot+Vector3.UP*4.49,trim)
				"cimmeria":
					Kit.cyl(n,.57,.62,foot+Vector3.UP*1.78,bark,8,.59)
					Kit.cyl(n,.47,.41,foot+Vector3.UP*2.08,charcoal,8,1.5)
					Kit.sphere(n,.37,foot+Vector3.UP*2.41,lamp,Vector3(.92,1.5,.92))
					Kit.omni(n,foot+Vector3.UP*2.73,Color("#ffb571"),1.28,6.)
				"nox":
					PropLib.instance(n,"fern_02",foot+Vector3.UP*1.36,s,1.81)
					Kit.sphere(n,.33,foot+Vector3.UP*2.05,lamp,Vector3(.81,1.57,.81))
		for i in 9:
			var p := Vector3(x,0,(i-4)*3.2)
			var h := 1.18 + .7*pow(absf(i-4)*.25,2.)
			if wood:
				Kit.cyl(n,.144,h+.55,p+Vector3.UP*(h-.55)*.5,bark,7)
				for j in 3:
					Kit.cyl(n,.156,.037,p+Vector3.UP*(h-.127-.051*j),rope,7)
				if i<8:
					var hh := 1.18 + .7*pow(absf(i-3)*.25,2.)
					var a := p+Vector3.UP*(h-.19)
					var b := p+Vector3(0,hh-.19,3.2)
					var mid := (a+b)*.5-Vector3.UP*.17
					_bar(n,a,mid,.057,rope)
					_bar(n,mid,b,.057,rope)
				if z.id == "nox" and i%2==0:
					Kit.sphere(n,.149,p+Vector3.UP*h,lamp)
					PropLib.instance(n,"fern_02",p+Vector3.UP*.21,i*1.5,1.15)
			else:
				Kit.box(n,Vector3(.47,1.23,.51),p+Vector3.UP*.55,core)
				Kit.box(n,Vector3(.54,.13,.58),p+Vector3.UP*1.12,lamp if high else trim)
				if i<8:
					Kit.box(n,Vector3(.23,.13,3.2),p+Vector3(0,1.,1.6),lamp if z.id=="tollana" else trim)
					if not high:
						Kit.box(n,Vector3(.32,.61,3.2),p+Vector3(0,.61,1.6),base)
	Detail.batch(n)

## Short natural galleries leave an open view of the floor from both sides.
## The rocky buttresses match the two solid rectangles in PlanetRelief.
static func cave(z: PlanetZone,p: Vector3) -> void:
	var n := Decor._node(z,p,PI*.5 if z.id=="tollan" else 0.)
	n.name = "Gallery"
	var tint := Color("#b8845e") if z.id=="heruur" else Color("#ebc394")
	var rock := "sandstone"
	if z.id=="tollan":
		tint = Color("#797583")
		rock = "volcanic_rock"
	var stone := Kit.tmat("cave_"+z.id,rock,tint,.18,.07)
	var ridge := Kit.tmat("cave_layers_"+z.id,rock,tint.darkened(.19),.22)
	var lamp := Kit.mat("cave_lamp",Color("#e29931"),.31,.17,Color("#ff9b41"),1.86)
	var dark := Kit.mat("cave_support",Color("#51443f"),.76)
	for s: float in SIDES:
		for k in 4:
			var root := Vector3(s*(8.+.63*sin(k*2.7)),1.17,k*2.23-3.1)
			var h := 6.73+sin(k*3.6+s)*1.56
			Kit.cyl(n,2.45,h+2.,root+Vector3.UP*(h*.5-1.86),stone,7,.87)
			Kit.cyl(n,2.29,.79,root+Vector3.UP*(h-.59),ridge,7,.91)
			Kit.cyl(n,2.32,3.14,root+Vector3.UP*(h+1.),stone,8,.32)
		for end: float in SIDES:
			var q := Vector3(s*5.37,0,end*3.7)
			Kit.cyl(n,.24,4.07,q+Vector3.UP*2.,dark,7,.77)
			Kit.cyl(n,.36,.38,q+Vector3.UP*4.,lamp,9)
			Kit.omni(n,q+Vector3.UP*4.,Color("#ffab4b"),1.6,7.)
	for j in 15:
		var a := PI*(j+.5)/15.
		var root := Vector3(6.9*cos(a),1.4+5.7*sin(a),.24*sin(j*3.8))
		var boulder := Kit.cyl(n,1.77+.21*cos(j),6.93+sin(j*2.9),root,stone,7,.88)
		boulder.material_override = stone if j%4 else ridge
		boulder.rotation_degrees = Vector3(87.+sin(j*4.)*4.,cos(j*3.8)*4.,rad_to_deg(a))
		if j>0 and j<14:
			Kit.cyl(n,.77+.394*cos(j*4.3),1.4+sin(j*.39),root+Vector3(0,1.61,1.39*cos(j)),ridge,6,.45)
	Detail.batch(n)
