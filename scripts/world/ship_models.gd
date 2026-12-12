class_name ShipModels
extends RefCounted
## Airframes face +Z. Station profiles are [Z, half-beam, half-height, Y].
## Packed templates keep a squadron's hull meshes and materials shared.

const StaticDetail := preload("res://scripts/world/static_detail.gd")
const SIDES := [-1.,1.]
const AXIAL := Vector3(90,0,0)
static var _fleet: Dictionary = {}

static func _dark() -> Material: return Kit.mat("orb_void",Color("#151d29"),.56,.27)
static func _nickel() -> Material: return Kit.mat("orb_nickel",Color("#758998"),.4,.44)
static func _alloy() -> Material: return Kit.tmat("orb_alloy","bunker_concrete",Color("#b4c2cc"),.28,.33,.64)
static func _navy() -> Material: return Kit.mat("orb_navy",Color("#2f485f"),.4,.31)
static func _lapis() -> Material: return Kit.tmat("orb_lapis","gold_worn",Color("#32415a"),.36,.54,.54)
static func _gold() -> Material: return Kit.tmat("orb_gold","gold_worn",Color("#ffd07c"),.34,.61,.56)
static func _blue() -> Material: return Kit.mat("orb_blue",Color("#80e7ff"),.24,.21,Color("#50caff"),4.)
static func _fire() -> Material: return Kit.mat("orb_fire",Color("#ffb354"),.22,.25,Color("#ff8721"),4.)
static func _glass() -> Material: return Kit.mat("orb_canopy",Color("#173040"),.11,.5,Color("#367f9b"),.34)

static func build(type: String) -> Node3D:
	if _fleet.has(type):
		return _fleet[type].instantiate()
	var n := Node3D.new()
	n.name = "Hull"
	match type:
		"glider": _crescent(n,false)
		"alkesh": _crescent(n,true)
		"x302": _interceptor(n)
		"prometheus": _carrier(n)
		"hatak": _citadel(n)
		_: return n
	StaticDetail.batch(n)
	for child: Node in n.get_children():
		child.owner = n
	var template := PackedScene.new()
	if template.pack(n) == OK:
		_fleet[type] = template
	return n

static func _skin(n: Node3D, mat: Material, sections: Array) -> void:
	# Close successive polygonal cross-sections, correcting winding on mirrored hulls.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in sections.size()-1:
		var a: Array = sections[k]
		var b: Array = sections[k+1]
		var count := a.size()
		var center := Vector3.ZERO
		for j in count:
			center += (a[j]+b[j])/(2.*count)
		for j in count:
			var u := (j+1)%count
			_face(st,a[j],a[u],b[j],center)
			_face(st,a[u],b[u],b[j],center)
			if j > 0 and j < count-1:
				if k == 0:
					_face(st,a[0],a[j],a[u],center)
				if k == sections.size()-2:
					_face(st,b[0],b[j],b[u],center)
	st.index()
	var part := MeshInstance3D.new()
	part.mesh = st.commit()
	part.material_override = mat
	n.add_child(part)

static func _face(st: SurfaceTool, a: Vector3,b: Vector3,c: Vector3,center: Vector3) -> void:
	var normal := (c-a).cross(b-a).normalized()
	if normal.is_zero_approx():
		return
	if normal.dot(a-center)<0.:
		var t := c
		c = b
		b = t
		normal = -normal
	st.set_normal(normal)
	for p: Vector3 in [a,b,c]:
		st.set_uv(Vector2(p.x,p.z))
		st.add_vertex(p)

static func _loft(n: Node3D,m: Material, x: float, profiles: Array) -> void:
	var rings := []
	for r: Array in profiles:
		var ring := []
		for v: Vector2 in [Vector2(-.62,1),Vector2(.62,1),Vector2(1,.41),Vector2(1,-.46),Vector2(.57,-1),Vector2(-.57,-1),Vector2(-1,-.46),Vector2(-1,.41)]:
			ring.append(Vector3(x+v.x*r[1],r[3]+v.y*r[2],r[0]))
		rings.append(ring)
	_skin(n,m,rings)

## Spanwise profiles of a folded wing. Each row is [span, elevation, leading, trailing, thickness].
static func _wing(n: Node3D,m: Material, side: float, stations: Array) -> void:
	var ribs := []
	for row: Array in stations:
		var rib := []
		for f: Vector2 in [Vector2(.0,.0),Vector2(.24,.54),Vector2(.84,.36),Vector2(1.,0.),Vector2(.65,-.43),Vector2(.19,-.38)]:
			rib.append(Vector3(row[0]*side,row[1]+row[4]*f.y,lerpf(row[2],row[3],f.x)))
		ribs.append(rib)
	_skin(n,m,ribs)

static func _jet(n: Node3D,exit: Vector3,r: float, alien: bool) -> void:
	var trim := _gold() if alien else _nickel()
	Kit.cyl(n,r*1.18,r*2.,exit+Vector3.BACK*r,trim,12,.78,AXIAL)
	Kit.cyl(n,r*1.04,r*.34,exit,_dark(),12,1.,AXIAL)
	Kit.cyl(n,r*.86,r*.17,exit+Vector3.FORWARD*r*.17,trim,12,1.,AXIAL)
	Kit.sphere(n,r*.69,exit+Vector3.FORWARD*r*.24,_fire() if alien else _blue(),Vector3(1,1,.56))

static func _interceptor(n: Node3D) -> void:
	_loft(n,_nickel(),0,[[-2.47,.48,.29,0],[-1.44,.88,.34,0],[.12,.68,.35,.035],[1.59,.29,.23,-.04],[2.86,.055,.061,-.14]])
	_loft(n,_glass(),0,[[-.96,.24,.06,.33],[.18,.38,.27,.36],[.76,.31,.21,.34],[1.53,.12,.025,.2]])
	_loft(n,_navy(),0,[[.62,.352,.23,.34],[.68,.347,.23,.336]])
	for s: float in SIDES:
		_wing(n,_alloy(),s,[[.5,.0,1.,-2.16,.39],[1.38,.02,.38,-2.03,.25],[3.12,.13,-1.13,-1.49,.087]])
		_wing(n,_navy(),s,[[1.22,.154,.42,.16,.057],[3.02,.16,-1.09,-1.29,.036]])
		_loft(n,_navy(),.82*s,[[-2.18,.34,.30,.03],[-.61,.35,.32,.025],[.48,.26,.17,-.045],[1.05,.06,.071,-.02]])
		_jet(n,Vector3(s*.82,0,-2.48),.294,false)
		_wing(n,_nickel(),s,[[.81,.21,-.49,-2.34,.21],[1.54,1.22,-1.71,-2.27,.12]])
		_wing(n,_navy(),s,[[1.4,1.,-1.41,-2.3,.131],[1.55,1.23,-1.69,-2.28,.10]])
		Kit.box(n,Vector3(.11,.075,.46),Vector3(3.06*s,.146,-1.37),_blue())
	_jet(n,Vector3(0,.0,-2.55),.22,false)

static func _crescent(n: Node3D, heavy: bool) -> void:
	var k := 2.15 if heavy else 1.
	var w := 1.94 if heavy else 1.
	_loft(n,_lapis(),0,[[-1.96*k,.41*w,.28*k,0],[-1.5*k,.92*w,.45*k,0],[.15*k,.99*w,.54*k,.03],[1.63*k,.58*w,.34*k,-.12*k],[2.31*k,.16*w,.13*k,-.27*k]])
	_loft(n,_gold(),0,[[-1.6*k,.091*w,.23*k,.27*k],[.25*k,.23*w,.29*k,.31*k],[2.21*k,.09*w,.09*k,-.13*k]])
	Kit.sphere(n,.57*k,Vector3(0,.31*k,.64*k),_glass(),Vector3(.89,.75,1.69))
	for s: float in SIDES:
		var web := []
		var rim := []
		var veins := []
		for i in 16:
			var f := float(i)/15.
			var arc := sin(f*1.48)
			var span := (.53+3.53*arc)*w
			var y := (.08+.35*sin(PI*f)-1.12*f*f)*k
			var crest := (1.1-.77*sin(PI*f)+1.11*f*f)*k
			var edge := crest-(3.*(1.-pow(f,1.72))+.06)*k
			var h := (.72-.65*f)*k
			if heavy:
				# Short, upswept lifting body with broad swept shoulders.
				span = (.61+2.82*f)*w
				y = (.24-.43*sin(PI*f)+.24*f*f)*k
				crest = (1.63 - 1.25*f - 1.42*f*f)*k
				edge = (-2.08 + .81*f - .69*f*f)*k
				h = (1.08-.73*f)*k
			web.append([span,y,crest,edge,h])
			rim.append([span,y+.18*h,crest+.078*k,crest-.29*h,.42*h])
			veins.append([span,y+.51*h,lerpf(crest,edge,.23),lerpf(crest,edge,.32),.16*h])
		_wing(n,_lapis(),s,web)
		_wing(n,_gold(),s,rim)
		_wing(n,_gold(),s,veins)
		_jet(n,Vector3(s*.57*w,0,-1.98*k),.26*k,true)
		if heavy:
			_loft(n,_dark(),s*3.06,[[-4.31,.69,.42,.08],[-1.,.87,.78,.21],[1.44,.67,.51,.21],[3.26,.21,.14,.3]])
			for i in 4:
				Kit.box(n,Vector3(1.53,.11,.27),Vector3(s*3.06,.97-i*.076,-1.32+i*.56),_gold())
			_jet(n,Vector3(s*3.06,0,-4.37),.56,true)
	if heavy:
		Kit.pyramid(n,3.91,1.61,3.95,Vector3(0,1.52,-1.56),_gold(),.28)
		Kit.pyramid(n,3.8,.84,3.85,Vector3(0,1.48,-1.56),_lapis(),.52)
		Kit.pyramid(n,1.21,.61,1.23,Vector3(0,2.55,-1.56),_fire(),.06)
		for s: float in SIDES:
			_loft(n,_gold(),s*5.11,[[-4.15,.45,.18,.11],[-3.2,.58,.43,.22],[-1.86,.23,.26,.07]])
			_jet(n,Vector3(s*5.11,.16,-4.16),.33,true)


static func _carrier(n: Node3D) -> void:
	_loft(n,_nickel(),0,[[-33,4.3,2.6,0],[-25,8.,4.1,0],[-6,7.,4.,0],[10,4.9,3.,-.4],[28,5.2,2.8,-.6],[39,2.2,1.6,-1.4]])
	_loft(n,_alloy(),0,[[-27,4.,1.3,3.7],[0,4.,1.2,3.1],[13,2.9,.65,2.44],[30,3.,.66,1.44],[37,2.,.28,.15]])
	_loft(n,_dark(),0,[[-27,4,1.4,-3.6],[0,5,1.21,-3.4],[31,3.6,.87,-3.18]])
	# Offset bridge, recessed flight decks, long dorsal spine, ventral running lights.
	Kit.pyramid(n,8.,5.,11.,Vector3(0,6.65,-14.),_navy(),.55)
	Kit.box(n,Vector3(8.5,1.24,5.6),Vector3(0,9.27,-12.11),_dark())
	Kit.box(n,Vector3(7.83,.56,5.72),Vector3(0,9.32,-12.11),_blue())
	Kit.box(n,Vector3(9.2,.49,6.4),Vector3(0,10.02,-12.11),_alloy())
	for s: float in SIDES:
		var x := 10.1*s
		_loft(n,_navy(),x,[[-31,2.9,2.55,0],[-24,4.9,3.51,0],[-10,4.61,2.92,0],[8,3.89,2.61,-.41],[14,1.9,1.46,-.25]])
		_loft(n,_alloy(),x,[[-25,3.91,1.43,2.45],[-15,4.3,1.65,2.33],[.8,3.75,1.11,1.99],[10,2.47,1.17,.83]])
		Kit.box(n,Vector3(1.51,3.3,13.),Vector3(14.24*s,.1,-4.5),_dark())
		for j in 8:
			Kit.box(n,Vector3(.33,.23,.88),Vector3(14.95*s,1.47,-10.+j*1.58),_blue())
			Kit.box(n,Vector3(4.32,.65,.84),Vector3(x,3.93-j*.137,-13.+j*2.12),_nickel())
			Kit.box(n,Vector3(.51,.37,.8),Vector3(s*3.91,-3.75,j*6.-23.),_blue())
		for j in 5:
			Kit.box(n,Vector3(1.28,1.7,3.4),Vector3(s*5.,-1.,j*3.67+11.),_navy())
		Kit.cyl(n,.19,5.,Vector3(s*2.,11.,-13.),_nickel(),8)
		_jet(n,Vector3(x,0,-32.),2.99,false)
		_jet(n,Vector3(s*2.,0,-34.),1.71,false)
	Kit.omni(n,Vector3(0,0,-35.),Color("#61d4ff"),4.,28.)

static func _citadel(n: Node3D) -> void:
	# A hanging city with a broad three-lobed keel, inset luminous galleries and a
	# gilded central spire. The underside is visible during low-angle flyovers.
	Kit.cyl(n,30.,7.,Vector3.ZERO,_lapis(),12,.88)
	Kit.cyl(n,29.,.77,Vector3(0,-2.,0),_gold(),12,1.025)
	Kit.cyl(n,23.,6.,Vector3(0,-5.38,0),_dark(),12,1.19)
	Kit.cyl(n,21.,1.3,Vector3(0,-8.57,0),_gold(),12,1.16)
	Kit.cyl(n,9.,2.,Vector3(0,-9.14,0),_fire(),12,1.21)
	for j in 3:
		var a := TAU*j/3.
		var frame := Transform3D(Basis(Vector3.UP,a),Vector3.ZERO)
		var pieces := Node3D.new()
		_loft(pieces,_lapis(),0,[[17.,17.,3.8,.2],[28.,15.,4.2,.3],[41.,7.4,1.9,.17],[49.,2.7,.65,.06]])
		_loft(pieces,_gold(),0,[[18.,3.7,.52,4.14],[28.,3.1,.61,4.25],[46.,.53,.34,1.04]])
		for s: float in SIDES:
			Kit.pyramid(pieces,4.,6.6,4.,Vector3(s*9.,6.4,25.),_gold(),.23)
			for i in 5:
				Kit.box(pieces,Vector3(2.4,.19,.71),Vector3(s*(10.-i*1.2),4.3-i*.44,28.+i*2.62),_gold())
			_jet(pieces,Vector3(s*11.,-.32,15.),2.84,true)
		for part: Node3D in pieces.get_children():
			part.transform = frame*part.transform
			pieces.remove_child(part)
			n.add_child(part)
		pieces.free()
	for i in 4:
		Kit.pyramid(n,36.-i*7.,5.,36.-i*7.,Vector3(0,5.81+i*5.,0),_gold(),1.-7./(36.-i*7.))
		Kit.pyramid(n,29.61-i*7.,.61,29.61-i*7.,Vector3(0,8.31+i*5.,0),_dark(),.97)
	Kit.pyramid(n,8.48,5.8,8.48,Vector3(0,26.2,0),_fire(),.01)
	for i in 36:
		var a := TAU*i/36.
		Kit.box(n,Vector3(1.48,.62,.42),Vector3(sin(a)*25.58,-5.43,cos(a)*25.58),_fire(),Vector3(0,rad_to_deg(a),0))
	Kit.omni(n,Vector3(0,-10.,0),Color("#ffae41"),6.,36.)
