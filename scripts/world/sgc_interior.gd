extends RefCounted
## Level 28. Everything here is set dressing. The only solid back wall is registered
## by Decor and the movable rock panels live on their own resource nodes.

const StaticDetail := preload("res://scripts/world/static_detail.gd")
const STENCIL: Font = preload("res://assets/fonts/SairaStencilOne-Regular.ttf")
const CONDENSED: Font = preload("res://assets/fonts/SairaCondensed-Bold.ttf")
const SIDES = [-1.,1.]

var shell := Kit.tmat("l28_shotcrete","bunker_concrete",Color("#b7c3cd"),.22,.07)
var grey := Kit.tmat("l28_slab","concrete_wall",Color("#84909b"),.14)
var steel := Kit.mat("l28_steel",Color("#8296a4"),.44,.48)
var zinc := Kit.mat("l28_zinc",Color("#b6c0c1"),.36,.58)
var dark := Kit.mat("l28_frame",Color("#374955"),.47,.58)
var black := Kit.mat("l28_recess",Color("#151e28"),.72,.12)
var blue := Kit.mat("l28_blue",Color("#254357"),.56,.18)
var brass := Kit.mat("l28_brass",Color("#e5a334"),.46,.36)
var red := Kit.mat("l28_red",Color("#b93423"),.57,.33)
var walk := Kit.tmat("l28_grip","diamond_plate",Color("#96a9b6"),.56,.35,.75)
var teal := Kit.mat("l28_duct",Color("#416e74"),.5,.28)
var lamp := Kit.mat("l28_lamp",Color("#e6f6ff"),.3,.0,Color("#ccf1ff"),4.2)
var amber := Kit.mat("l28_amber",Color("#ffbe73"),.31,.0,Color("#ffae50"),3.3)
var led := Kit.mat("l28_led",Color("#ff6944"),.39,.12,Color("#ff381b"),2.9)
var lcd := Kit.mat("l28_lcd",Color("#62deff"),.23,.12,Color("#67deff"),1.7)

func _box(n: Node3D, m: Material, x: float,y: float,z: float, w: float,h: float,d: float, tilt: Vector3=Vector3.ZERO) -> void:
	Kit.box(n,Vector3(w,h,d),Vector3(x,y,z),m,tilt)

func _rod(n: Node3D, m: Material, a: Vector3, b: Vector3, r: float=.04, sides: int=8) -> void:
	var item := Kit.cyl(n,r,a.distance_to(b),(a+b)*.5,m,sides)
	item.quaternion = Quaternion(Vector3.UP,a.direction_to(b))

func _text(n: Node3D, txt: String, pos: Vector3, size: float, color: Color=Color("#e3ebde"), pitch: float=0., narrow: bool=false) -> void:
	var label := Label3D.new()
	label.font = CONDENSED if narrow else STENCIL
	label.font_size = 96
	label.pixel_size = size/96.
	label.text = txt
	label.position = pos
	label.modulate = color
	label.outline_size = 0
	label.double_sided = false
	label.rotation_degrees.x = pitch
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(label)

func _rails(n: Node3D, a: Vector3, b: Vector3, paint: Material, h: float=.97) -> void:
	var steps := ceili(a.distance_to(b)/1.64)
	for i in steps+1:
		var foot := a.lerp(b,float(i)/steps)
		_rod(n,paint,foot,foot+Vector3.UP*h,.044)
		_box(n,dark,foot.x,foot.y+.055,foot.z,.14,.15,.14)
	for y: float in [.45,h]:
		_rod(n,paint,a+Vector3.UP*y,b+Vector3.UP*y,.043)

func _vent(n: Node3D, x: float,y: float,z: float, r: float) -> void:
	_box(n,dark,x,y,z,2.36*r,2.36*r,.2)
	Kit.cyl(n,r,.11,Vector3(x,y,z+.12),black,32,1.,Vector3(90,0,0))
	Kit.torus(n,r*.96,r*1.08,Vector3(x,y,z+.2),steel,Vector3(90,0,0),24)
	for j in 9:
		var a := float(j)*TAU/9.
		_box(n,steel,x+sin(a)*.56*r,y+cos(a)*.56*r,z+.19,.29*r,.7*r,.07,Vector3(0,32,11.-rad_to_deg(a)))
	Kit.cyl(n,r*.22,.24,Vector3(x,y,z+.19),zinc,16,1.,Vector3(90,0,0))
	for j in range(-3,4):
		_box(n,dark,x,y+.24*r*j,z+.32,1.95*r,.039,.036)

func _hatch(n: Node3D,x: float,y: float,z: float,w: float,h: float,tag: String) -> void:
	_box(n,dark,x,y+h*.5,z,w+.46,h+.24,.49)
	_box(n,black,x,y+h*.5,z+.25,w+.07,h+.08,.13)
	for s: float in SIDES:
		var xx := x+s*w*.25
		_box(n,steel,xx,y+h*.49,z+.32,w*.5-.06,h*.98,.12)
		for j in 3:
			var cy := y+h*(.17+.323*j)
			_box(n,dark,xx,cy,z+.386,w*.42,h*.279,.04)
			_box(n,blue if j==1 else steel,xx,cy,z+.41,w*.405,h*.246,.038)
		_box(n,brass,x+s*.083,y+h*.49,z+.448,.1,h*.975,.055)
		_box(n,dark,x+s*(w*.5+.12),y+h*.48,z+.23,.21,h*.984,.45)
		for j in 4:
			_box(n,zinc,x+s*w*.45,y+h*(.14+.23*j),z+.456,.28,.11,.13)
	_box(n,black,x,y+h+.17,z+.18,w+.54,.33,.64)
	_box(n,lamp,x,y+h+.14,z+.507,w*.75,.087,.051)
	if tag != "":
		_text(n,tag,Vector3(x+w*.25,y+h*.5,z+.44),w*.19)
	_box(n,black,x-w*.53,y+1.52,z+.475,.24,.55,.16)
	_box(n,led,x-w*.53,y+1.67,z+.562,.13,.07,.03)

func hall(n: Node3D) -> void:
	n.name = "Silo28"
	# Deep vertical ribs and a recessed central service shaft. No roof over the playfield.
	_box(n,grey,0,5.65,-23.43,30.,11.6,1.12)
	for i in range(-5,6):
		var x := i*1.07
		_box(n,dark if i%2 else blue,x,5.18,-22.76,1.03,10.3,.36)
		_box(n,steel,x-.45,5.18,-22.49,.082,10.3,.27)
		for y: float in [1.23,3.92,6.61,9.30]:
			_box(n,black,x,y,-22.555,.66,2.15,.092)
			_box(n,dark,x,y,-22.505,.59,2.03,.08)
	# Pairs of concrete service bays, gantries and marked pressure doors.
	for s: float in SIDES:
		_box(n,shell,s*10.29,5.35,-22.59,8.92,10.94,.95)
		_hatch(n,s*10.25,0,-22.13,5.7,4.55,"28")
		_box(n,blue,s*10.23,5.51,-22.,6.12,.81,.34)
		_text(n,"SAS   01" if s<0 else "SAS   02",Vector3(s*10.23,5.52,-21.81),.72,Color("#d9ddd4"),0,true)
		for d: float in [6.03,14.54]:
			_box(n,grey,s*d,5.5,-22.21,1.12,11.2,1.2)
			_box(n,dark,s*d,5.58,-21.58,.54,11.,.34)
			for h: float in [1.22,5.72,9.55]:
				_box(n,steel,s*d,h,-21.4,.72,.22,.48)
			_box(n,lamp,s*d,3.25,-21.39,.18,2.78,.086)
		_vent(n,s*8.16,8.55,-22.05,1.05)
		_vent(n,s*11.79,8.55,-22.05,1.05)
		for i in 3:
			var x := s*(6.74+i*.31)
			_rod(n,[teal,steel,red][i],Vector3(x,0,-21.78),Vector3(x,10.86,-21.78),.14 if i<2 else .089,12)
			for y: float in [1.,4.91,7.,9.9]:
				_rod(n,zinc,Vector3(x,y,-21.78),Vector3(x,y+.094,-21.78),.168)
		# Brackets under gallery.
		for i in 4:
			var x := s*(5.1+2.84*i)
			_rod(n,steel,Vector3(x,5.,-21.84),Vector3(x,6.28,-20.3),.12)
		_box(n,lamp,s*10.07,6.13,-20.78,5.36,.08,.29)
		_rails(n,Vector3(s*4.83,6.56,-20.1),Vector3(s*14.95,6.56,-20.1),brass)
		Kit.omni(n,Vector3(s*10.,4.92,-19.95),Color("#ffd497"),4.8,8.)
		Kit.omni(n,Vector3(s*4.8,7.7,-18.95),Color("#93ccff"),8.5,10.)
	_box(n,dark,0,6.29,-21.02,30.,.32,2.18)
	_box(n,walk,0,6.505,-21.02,30.,.1,2.18)
	_box(n,steel,0,6.31,-19.9,30.,.12,.09)
	_rails(n,Vector3(-4.83,6.56,-20.1),Vector3(4.83,6.56,-20.1),zinc)
	for j in 3:
		var y := 10.1+j*.36
		_rod(n,[red,zinc,steel][j],Vector3(-14.9,y,-21.5),Vector3(14.9,y,-21.5),.157,12)
		for i in range(-4,5):
			_rod(n,dark,Vector3(i*3.47-.053,y,-21.5),Vector3(i*3.47+.053,y,-21.5),.19)
	# Bridge crane, kept behind the opening so it never occludes transit.
	_box(n,dark,0,11.36,-21.8,30.,.45,3.3)
	_box(n,brass,0,10.98,-20.08,30.,1.01,.29)
	for y: float in [10.46,11.5]:
		_box(n,dark,0,y,-20.06,30.1,.15,.62)
	for i in range(-7,8):
		_box(n,brass,i*2.,10.96,-19.86,.11,.91,.23)
		if i%2!=0:
			_box(n,lamp,i*2.,10.38,-19.91,1.51,.085,.22)
	for s: float in SIDES:
		_box(n,black,s*3.78,4.63,-22.34,.61,8.8,.32)
		for j in 4:
			_box(n,lamp,s*3.78,1.24+2.23*j,-22.15,.21,1.77,.07)
	_box(n,blue,0,8.35,-22.22,5.24,2.4,.59)
	_text(n,"SGC",Vector3(0,8.6,-21.911),1.81)
	_text(n,"CHEYENNE   MOUNTAIN",Vector3(0,7.69,-21.911),.39,Color("#ffcb7c"),0,true)
	# Pools of work light over the transit deck; darker side rooms keep its silhouette legible.
	Kit.omni(n,Vector3(0,7.4,-10.7),Color("#d8eaff"),13.,18.,Settings.graphics>=1)
	Kit.omni(n,Vector3(1,8.,5.),Color("#e6f4ff"),12.,24.,Settings.graphics>=1)
	for s: float in SIDES:
		Kit.omni(n,Vector3(s*17.,6.8,-9.),Color("#ffcca1"),5.3,18.)
		Kit.omni(n,Vector3(s*15.,7.9,14.),Color("#c6defb"),7.3,22.)
	for s: float in SIDES:
		_text(n,"A" if s<0 else "B",Vector3(s*5.52,.035,-2.86),1.75,Color("#a7bfc7"),-90)
		_text(n,"RASSEMBLEMENT",Vector3(s*5.52,.035,3.16),.625,Color("#92aeb7"),-90,true)
	if not GameState.flags.has("sgc_visit_v1"):
		_text(n,"TRANSIT",Vector3(0,.035,6.13),.94,Color("#d2ab72"),-90)
		_text(n,"SGC    /    28",Vector3(0,.035,16.76),2.29,Color("#99aeb6"),-90)
		_text(n,"CHEYENNE   MOUNTAIN",Vector3(0,.035,18.34),.91,Color("#809aa6"),-90,true)
	StaticDetail.batch(n)


## Local to the gate origin. Used only by the visible unit rig, never by navigation.
static func ramp_elevation(p: Vector3) -> float:
	var landing := clampf((9.3-p.z)/8.15,0.,1.)
	return landing * (1.-smoothstep(2.39,2.84,absf(p.x))) * smoothstep(-1.55,-.51,p.z) * 1.18

func ramp(parent: Node3D, beacons: Array) -> void:
	var n := Node3D.new()
	n.name = "Embarkation"
	parent.add_child(n)
	_box(n,grey,0,.27,-.46,10.,.65,2.8)
	_box(n,dark,0,.63,-.49,9.7,.21,2.83)
	_box(n,walk,0,.927,-.25,5.5,.46,2.8)
	var pitch := Vector3(rad_to_deg(atan2(1.18,8.15)),0,0)
	_box(n,black,0,.44,5.225,5.28,.22,8.29,pitch)
	_box(n,walk,0,.52,5.225,5.22,.125,8.26,pitch)
	for i in 31:
		var z := 1.27+i*.26
		_box(n,steel,0,ramp_elevation(Vector3(0,0,z))+.004,z,4.99,.023,.05,pitch)
	for s: float in SIDES:
		_box(n,dark,s*2.62,.53,5.225,.21,.32,8.36,pitch)
		_box(n,brass,s*2.38,.59,5.225,.12,.041,8.26,pitch)
		_box(n,steel,s*.91,.582,5.225,.09,.036,8.26,pitch)
		_rails(n,Vector3(s*2.62,1.19,.69),Vector3(s*2.62,.063,9.13),zinc,1.11)
		for j in 5:
			var z := 1.09+j*1.75
			_box(n,amber,s*2.74,ramp_elevation(Vector3(0,0,z))-.03,z,.064,.084,.56,pitch)
		# Cradle arms are behind the approach lane. The paired hydraulic rams
		# catch warm reflections from the mechanical locks in the ring.
		_box(n,steel,s*4.28,1.15,-.47,1.17,1.29,2.4)
		_box(n,dark,s*4.26,1.4,-.45,1.29,1.0,2.54)
		_box(n,steel,s*3.86,2.07,-.55,.69,2.78,1.89,Vector3(0,0,-s*22.))
		_box(n,black,s*4.08,2.94,-.54,.68,.76,2.06,Vector3(0,0,-s*22.))
		for j in 2:
			var z := .46-j*1.94
			var a := Vector3(s*3.2,.64,z)
			var b := Vector3(s*4.34,3.45,z)
			_rod(n,zinc,a,b,.131,12)
			_rod(n,dark,a,a.lerp(b,.66),.22,12)
			_rod(n,brass,a.lerp(b,.63),a.lerp(b,.69),.25)
			Kit.cyl(n,.28,.23,b,steel,16,1.,Vector3(90,0,0))
		for j in 3:
			_box(n,amber,s*(3.21+j*.53),.478,.947,.36,.068,.042)
		# Lattice field lights and rotating beacons respond to the actual alarm.
		var bx := s*4.77
		for k in [-.17,.17]:
			_rod(n,zinc,Vector3(bx+k,.71,-.97),Vector3(bx+k,5.77,-.97),.065)
		for j in 8:
			_box(n,steel,bx,1.+j*.6,-.97,.5,.081,.15)
		_box(n,dark,bx,5.27,-.87,.91,1.15,.48,Vector3(-12,0,0))
		for j in 2:
			_box(n,lamp,bx,5.04+j*.43,-.56-j*.09,.65,.24,.05,Vector3(-12,0,0))
		_box(n,steel,bx,5.9,-.91,.54,.12,.59)
		var lens := StandardMaterial3D.new()
		lens.albedo_color = Color("#a52413")
		lens.emission_enabled = true
		lens.emission = Color("#ff2d11")
		lens.emission_energy_multiplier = 0.
		Kit.cyl(n,.201,.36,Vector3(bx,6.12,-.91),lens,16)
		Kit.sphere(n,.198,Vector3(bx,6.3,-.91),lens,Vector3(1,.53,1))
		var sl := SpotLight3D.new()
		sl.position = Vector3(bx,6.08,-.91)
		sl.light_color = Color("#ff3518")
		sl.light_energy = 0.
		sl.spot_range = 23.
		sl.spot_angle = 32.
		sl.rotation_degrees = Vector3(-25,s*90.,0)
		n.add_child(sl)
		var wash := Kit.omni(n,Vector3(s*8.52,5.11,-3.7),Color("#ff3319"),0.,9.)
		beacons.append([sl,lens,wash])
	StaticDetail.batch(n)


func _display(n: Node3D,pos: Vector3,w: float,h: float, page: int, pitch: float = 0.) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(w,h)
	var screen := MeshInstance3D.new()
	screen.mesh = quad
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sgc_displays.gdshader")
	m.set_shader_parameter("page",page)
	screen.material_override = m
	screen.position = pos
	screen.rotation_degrees.x = pitch
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(screen)

func _console(n: Node3D, x: float, y: float, z: float, page: int) -> void:
	_box(n,dark,x,y+.43,z,1.62,.86,.87)
	_box(n,zinc,x,y+.89,z,1.74,.095,1.18)
	_box(n,black,x,y+1.32,z-.24,1.34,.82,.38,Vector3(-12,0,0))
	_display(n,Vector3(x,y+1.36,z-.04),1.23,.657,page,-12.)
	_box(n,black,x-.19,y+.96,z+.28,.81,.074,.38)
	for i in 3:
		_box(n,steel,x-.19,y+1.,z+.19+i*.084,.7,.02,.039)
	_box(n,led if page else lcd,x+.61,y+.952,z+.27,.18,.05,.21)
	Kit.cyl(n,.26,.58,Vector3(x,y+.31,z+.91),dark,10,.5)
	_box(n,blue,x,y+.58,z+.92,.69,.15,.66)
	_box(n,blue,x,y+.92,z+1.18,.65,.69,.16,Vector3(9,0,0))

## Open upper deck was designed to be seen from both the gate and the default RTS view.
func command(n: Node3D) -> void:
	_box(n,grey,0,.12,0,11.95,.3,7.93)
	_box(n,shell,0,1.41,-.14,11.49,2.79,7.12)
	_box(n,dark,0,2.91,-.05,11.81,.31,7.64)
	_box(n,blue,0,3.1,0,11.55,.11,7.56)
	for side: float in SIDES:
		if side < 0.:
			_box(n,dark,0,1.36,side*3.46,11.44,.52,.62)
		for x: float in [-5.34,-1.47,1.47,5.34]:
			_box(n,steel,x,1.48,side*3.48,.24,2.81,.65)
		_box(n,amber,0,2.755,side*3.54,10.81,.058,.23)
		_box(n,grey,5.34*side,4.51,-1.59,.82,2.77,4.35)
		_box(n,dark,5.51*side,4.63,-1.59,.52,2.71,4.62)
		# Corner glazing faces the Gate, revealing service racks and duty stations.
		_box(n,steel,side*5.5,4.42,1.92,.16,2.54,.21)
		_box(n,steel,side*5.5,5.7,1.96,.31,.16,3.42)
		_box(n,lamp,side*5.5,5.61,2.,.16,.053,3.04)
	_hatch(n,0,.20,3.09,2.22,2.34,"")
	for s: float in SIDES:
		_box(n,blue,3.42*s,1.57,3.73,3.35,1.42,.135)
		_text(n,"SGC" if s<0 else "28",Vector3(s*3.42,1.78,3.81),1.)
		_text(n,"COMMANDEMENT" if s<0 else "ACCÈS RESTREINT",Vector3(s*3.42,1.07,3.81),.375,Color("#f5c270"),0,true)
	# Beam and pillars at the back support a strip of lab windows, with the central dial monitor.
	_box(n,shell,0,3.62,-3.49,10.68,.93,.51)
	_box(n,dark,0,5.9,-3.37,11.71,.53,.89)
	_box(n,shell,0,6.19,-3.36,11.81,.19,1.08)
	_box(n,black,0,4.85,-3.21,4.36,2.62,.47)
	_display(n,Vector3(0,4.82,-2.95),4.11,2.32,0)
	_text(n,"S G C",Vector3(0,6.30,-3.36),1.13,Color("#23313b"),-90.)
	var glass := Kit.mat("l28_glass",Color(.17,.57,.66,.24),.19,.07,Color("#4c9dad"),.35)
	for s: float in SIDES:
		for x: float in [2.29,3.58,4.85]:
			_box(n,steel,s*x,4.79,-3.48,.13,2.51,.31)
		_box(n,glass,s*3.58,4.83,-3.48,2.62,1.65,.06)
		_box(n,lamp,3.58*s,5.67,-2.95,2.6,.087,.126)
		_box(n,dark,4.63*s,4.22,-1.93,.65,2.19,1.55)
		for i in 7:
			_box(n,steel,4.63*s,3.39+i*.27,-1.13,.56,.18,.07)
			_box(n,amber if i%2 else lcd,4.72*s,3.4+i*.27,-1.079,.17,.057,.039)
		# The glazing wraps around three sides of the central control pit.
		_box(n,glass,s*5.48,4.52,1.91,.052,2.35,3.2)
		_box(n,steel,s*5.49,4.46,3.52,.24,2.69,.26)
		for i in 3:
			_box(n,dark,s*(1.77+i*1.73),4.39,3.59,.069,2.51,.11)
			_box(n,glass,s*(.88+i*1.73),4.39,3.57,1.69,2.29,.033)
	_box(n,dark,0,3.4,3.6,11.4,.48,.33)
	_box(n,steel,0,5.72,3.54,11.6,.18,.44)
	_box(n,lamp,0,5.616,3.69,10.91,.048,.065)
	_box(n,steel,0,4.38,3.61,.069,2.54,.12)
	# Stepped control benches, with one chair and a different CRT per station.
	_box(n,walk,0,3.24,-1.67,7.98,.16,2.31)
	for i in 4:
		_console(n,-2.86+1.9*i,3.31,-1.96,i%2)
	for i in 3:
		_console(n,-1.91+1.91*i,3.16,.71,(i+1)%2)
	# Fire stair along the west flank.
	for j in 13:
		_box(n,walk,-4.19,3.12+j*.171,-.14+j*.288,1.43,.113,.34)
	_rails(n,Vector3(-3.4,3.19,-.15),Vector3(-3.4,5.25,3.31),brass,.75)
	_rails(n,Vector3(-4.96,3.19,-.15),Vector3(-4.96,5.25,3.31),brass,.75)
	_box(n,blue,4.15,4.19,1.57,1.41,2.09,2.01)
	_display(n,Vector3(4.15,4.65,2.6),1.21,.77,1)
	Kit.omni(n,Vector3(.5,4.93,-1.49),Color("#88ceff"),2.35,6.2)
	Kit.omni(n,Vector3(-3.41,5.25,1.),Color("#ffce89"),1.62,5.5)
	Kit.omni(n,Vector3(0,2.64,4.),Color("#ffc98f"),1.95,5.8)

func command_age(n: Node3D, age: int) -> void:
	for s: float in SIDES:
		_box(n,black,3.5*s,4.92,-3.36,2.29,1.53,.21)
		_display(n,Vector3(3.5*s,4.92,-3.242),2.11,1.34,1 if s>0 else 0)
		if age>=3:
			_box(n,blue,s*5.48,5.96,-1.59,.89,.28,4.48)
			_box(n,lcd,s*5.48,6.11,-1.53,.116,.05,3.99)
		if age>=4:
			_box(n,steel,s*4.72,6.31,-2.52,1.28,.51,2.15)
			for i in 3:
				_box(n,lcd,s*(4.49+i*.24),6.574,-2.52,.13,.075,1.68)


## Only the exposed faces of the original excavation get liner panels. They are
## children of the ore block so that mining it also takes away its cladding.
static var _liner: PackedScene

static func lining(n: Node3D, p: Vector3) -> void:
	for dir: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.BACK,Vector3.FORWARD]:
		var inner := p+dir*4.
		var opening := false
		for slot: Dictionary in EarthSectors.SECTORS.values():
			if slot.floor.has_point(Vector2(inner.x,inner.z)) or (slot.has("corridor") and slot.corridor.has_point(Vector2(inner.x,inner.z))):
				opening = true
				break
		if not opening:
			continue
		if _liner == null:
			_liner = new()._panel()
		var section: Node3D = _liner.instantiate()
		section.rotation.y = atan2(dir.x,dir.z)
		n.add_child(section)

## Reuse the exact same four meshes on all exposed resource blocks.
func _panel() -> PackedScene:
	var f := Node3D.new()
	_box(f,shell,0,2.61,1.91,3.998,5.32,.34)
	_box(f,dark,0,.25,2.08,4.,.51,.21)
	_box(f,blue,0,1.51,2.085,4.,.67,.055)
	_box(f,brass,0,1.92,2.088,4.,.062,.054)
	_box(f,steel,0,4.36,2.05,4.,.34,.35)
	_box(f,dark,-1.82,2.63,2.17,.26,5.31,.34)
	for i in 2:
		_rod(f,[red,zinc][i],Vector3(-2,4.8+i*.31,2.14),Vector3(2,4.8+i*.31,2.14),.125)
	_box(f,black,0,3.98,2.13,2.19,.32,.21)
	_box(f,lamp,0,3.98,2.25,1.89,.112,.06)
	_box(f,dark,0,5.53,.24,4.,.49,3.58)
	_box(f,grey,0,5.81,.24,3.94,.12,3.51)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: MeshInstance3D in f.get_children():
		var mat := part.material_override as StandardMaterial3D
		if mat.emission_enabled or mat.albedo_texture != null:
			continue
		var arrays := part.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
		var nb := part.basis.inverse().transposed()
		for index in order:
			st.set_color(mat.albedo_color)
			st.set_normal((nb*normals[index]).normalized())
			st.add_vertex(part.transform*verts[index])
		part.free()
	st.index()
	var trim := MeshInstance3D.new()
	trim.mesh = st.commit()
	var paint := Kit.mat("sgc_liner",Color.WHITE,.54,.32)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	trim.material_override = paint
	f.add_child(trim)
	for node in f.get_children():
		node.owner = f
	var result := PackedScene.new()
	result.pack(f)
	f.free()
	return result

## A two-sided blast door. Keep the leaves, warning lamps and light references on
## the original root for the sector opening tween and restoration from saves.
func sector_door(root: Node3D, id: String, width: float) -> void:
	var leaves := []
	var beacons := []
	for s: float in SIDES:
		var x := s*(width*.5+.6)
		_box(root,shell,x,3.5,0,1.2,7.,3.)
		var leaf := Node3D.new()
		root.add_child(leaf)
		leaf.position.x = s*width*.25
		_box(leaf,dark,0,2.8,0,width*.5,5.6,.84)
		leaves.append(leaf)
		for face: float in SIDES:
			_box(root,dark,x,3.38,1.49*face,.79,6.76,.24)
			_box(root,lamp,x,3.45,1.65*face,.127,4.34,.08)
			for k in 3:
				var y := .96+k*1.79
				_box(leaf,steel,0,y,.456*face,width*.5-.31,1.68,.14)
				_box(leaf,blue if k==1 else dark,0,y,.549*face,width*.5-.76,1.41,.086)
				for edge: float in SIDES:
					_box(leaf,zinc,edge*1.63,y,.53*face,.18,1.51,.18)
				if k!=1:
					for j in 3:
						_box(leaf,steel,0,y-.38+.38*j,.578*face,2.98,.21,.13)
			var badge := Node3D.new()
			leaf.add_child(badge)
			badge.rotation.y = 0. if face>0 else PI
			_text(badge,id,Vector3(0,2.74,.61),1.54)
			_box(leaf,brass,-s*(width*.25-.14),2.81,face*.499,.17,5.5,.18)
		StaticDetail.batch(leaf)
		var base := Vector3(x,7.11,0)
		Kit.cyl(root,.34,.32,base,dark,12)
		var indicator := Kit.sphere(root,.256,base+Vector3.UP*.25,Kit.mat("sector_indicator",Color("#9e2414"),.4))
		beacons.append(indicator)
		var beacon := Kit.omni(root,base+Vector3.UP*.62,Color("#ff381a"),0.,14.)
		beacon.name = "Beacon"
	_box(root,shell,0,6.31,0,width+2.4,1.42,3.)
	for face: float in SIDES:
		var fascia := Node3D.new()
		root.add_child(fascia)
		fascia.rotation.y = 0. if face>0 else PI
		_box(fascia,blue,0,6.33,1.51,width,.98,.24)
		_box(fascia,brass,0,6.94,1.52,width+.45,.097,.33)
		_box(fascia,amber,0,5.62,1.54,5.72,.09,.19)
		_text(fascia,"SECTEUR    "+id,Vector3(0,6.31,1.648),1.1)
		# Doorway lights are nested so the sector code pulses only its own beacons.
		Kit.omni(fascia,Vector3(0,4.52,3.5),Color("#bbdcff"),4.4,8.)
	_text(root,"S G C    /    "+id,Vector3(0,7.029,0),1.34,Color("#283c48"),-90)
	root.set_meta("leaves",leaves)
	root.set_meta("beacons",beacons)
