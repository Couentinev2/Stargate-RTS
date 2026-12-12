extends "res://scripts/world/sgc_interior.gd"
## SGC research and service wings. The metre coordinates are shared with the
## visitor and the ground simulation. The upper walls lift off for the RTS.
## Extends back to the edge of the reserved service area, clear of the B tunnel.
const LIFT_SHAFT := Rect2(26.,6.,8.,3.76)
const PARTITIONS := [
	Rect2(-34,12,4,.48),Rect2(-26,12,12,.48),
	Rect2(-34,31.52,20,.48),Rect2(-34,12.48,.48,19.04),
	Rect2(-14.48,12.48,.48,5.52),Rect2(-14.48,22,.48,9.52),
	Rect2(-22,12.48,.44,11.52),Rect2(-22,28,.44,3.52),
	Rect2(33.52,9.3,.48,12.7),
]
const EQUIPMENT := [
	Rect2(-31.75,17.2,7.5,1.66),Rect2(-33.52,14,1.08,11.8),
	Rect2(-26,12.48,3.98,1.35),Rect2(-32.1,29.4,8.2,2.12),
	Rect2(-19.99,14.21,3.87,3.87),Rect2(-21.19,17.85,1.76,2.0),Rect2(-17.13,17.85,1.76,2.0),
	Rect2(-21.55,30.42,6.62,1.1),LIFT_SHAFT,
	Rect2(32.58,10.,.94,11.9),Rect2(26,19.,4.3,1.4)
]
var _mint := Kit.mat("sg_wing_mint",Color("598c84"),.65,.17)
var _ivory := Kit.mat("sg_wing_ivory",Color("e9dfc0"),.6,.1)
var _ceramic := Kit.mat("sg_wing_ceramic",Color("a8bdbe"),.43,.22)
var _mark := Kit.mat("sg_wing_mark",Color("faca65"),.64,.11,Color("e79f34"),.1)
var _turquoise := Kit.mat("sg_wing_holo",Color("5bebeb"),.16,.24,Color("1ac4e9"),1.42)
var _glass := Kit.mat("sg_wing_glass",Color(.36,.83,.86,.14),.1,.12,Color("1e718e"),.14)
var _turbo := Kit.tmat("sg_service","metal_plates",Color("526371"),.32,.29)
var _deck: Node3D
var _upper: Node3D

static func build(low: Node3D, visit: Node3D) -> void:
	new()._assemble(low,visit)

static func obstacles() -> Array[Rect2]:
	var result: Array[Rect2] = []
	result.append_array(PARTITIONS)
	result.append_array(EQUIPMENT)
	return result

static func landmarks() -> Dictionary:
	return {"lab":Vector3(-28,0,22),"observation":Vector3(-18.25,0,23),"lift":Vector3(30,0,15)}

func _assemble(low: Node3D, visit: Node3D) -> void:
	_deck = Node3D.new()
	_upper = Node3D.new()
	_deck.name = "ServiceWings"
	_upper.name = "ServiceLofts"
	low.add_child(_deck)
	visit.add_child(_upper)
	_architecture()
	_tunnel()
	_lab()
	_observation()
	_lifts()
	_fittings()
	for n: Node3D in [_deck,_upper]:
		StaticDetail.flatten(n)
		StaticDetail.batch(n)

func _group(n: Node3D,x: float,z: float,yaw: float=0.) -> Node3D:
	var item := Node3D.new()
	item.position=Vector3(x,0,z)
	item.rotation_degrees.y=yaw
	n.add_child(item)
	return item

func _panel_sign(n: Node3D, words: String, x: float, y: float, z: float, w: float, h: float, m: Material, font_size: float) -> void:
	_box(n,black,x,y,z,w+.14,h+.12,.10)
	_box(n,m,x,y,z+.065,w,h,.04)
	_text(n,words,Vector3(x,y,z+.09),font_size,Color("e7f2ed"),0.,true)
	_box(n,lamp,x,y+h*.5+.061,z+.08,w*.84,.037,.045)

func _stripe(n: Node3D,w: float,y: float,z: float) -> void:
	_box(n,black,0,y,z,w,.26,.031)
	var count := int(w/.34)
	for j in count:
		_box(n,_mark,.34*(j-(count-1)*.5),y,z+.024,.16,.29,.019,Vector3(0,0,-27))

func _arch(x: float,z: float,yaw: float,tag: String,return_tag: String,width: float=4.) -> void:
	var n:=_group(_upper,x,z,yaw)
	var low:=_group(_deck,x,z,yaw)
	_box(n,shell,0,3.81,0,width+.44,1.62,.49)
	_box(n,dark,0,3.03,0,width+.56,.28,.74)
	_box(n,lamp,0,2.88,0,width*.72,.038,.08)
	for side: float in SIDES:
		for stage in 2:
			var level := low if stage==0 else n
			var y:=.71 if stage==0 else 2.17
			_box(level,dark,side*(width*.5+.11),y,0,.29,1.52,.71)
			_box(level,steel,side*(width*.5+.105),y,.318,.14,1.52,.141)
			_box(level,brass,side*(width*.5+.01),y,.384,.046,1.51,.045)
		_box(n,lcd,side*(width*.5+.09),1.61,.4,.12,.073,.034)
	_box(low,walk,0,.008,0,width,.025,.46)
	_panel_sign(n,tag,0,3.48,.28,width-.2,.55,blue,.388)
	_panel_sign(_group(n,0,0,180.),return_tag,0,3.48,.28,width-.2,.55,blue,.388)

func _ceiling(x: float,z: float,w: float,d: float) -> void:
	_box(_upper,_turbo,x,4.72,z,w,.24,d)

func _tube(n: Node3D,x: float,z: float,w: float=2.8,hot:=false) -> void:
	_box(n,dark,x,4.34,z,w+.14,.31,.59)
	_box(n,steel,x,4.19,z,w+.06,.085,.54)
	for s: float in SIDES:
		_box(n,amber if hot else lamp,x,4.12,z+s*.122,w,.064,.144)

func _architecture() -> void:
	# Main false ceiling. The double-height silo and upper offices fit in the cutouts.
	_ceiling(0.,-26.,30.,4.)
	_ceiling(0.,27.,16.,18.)
	for s: float in SIDES:
		_ceiling(s*25.5,-11.,21.,34.)
		_ceiling(s*22.,21.,28.,30.)
	# The excavation frontier moves. A lid spans all the way out to the bedrock.
	for s: float in SIDES:
		_ceiling(s*42.,2.,12.,68.)
		_ceiling(s*52.,0.,8.,8.)
		_box(_upper,grey,s*4.09,2.3,52.,.19,4.68,8.)
		_box(_upper,grey,s*26.,2.3,48.07,44.,4.68,.18)
		_ceiling(s*76.,0.,40.,88.)
		_box(_upper,grey,s*95.98,2.3,0,.33,4.68,88.)
		for edge: float in SIDES:
			_box(_upper,grey,s*76.,2.3,edge*43.98,40.,4.68,.33)
			_box(_upper,grey,s*56.05,2.3,edge*24.,.29,4.68,40.)
			_box(_upper,grey,s*48.08,2.3,edge*26.,.18,4.68,44.)
			_box(_upper,grey,s*52.,2.3,edge*4.09,8.,4.68,.19)
	_ceiling(0,-38.,96.,20.)
	# The annex perimeter leaves an 8 m opening at x = ±24 m.
	for s: float in SIDES:
		_box(_upper,grey,s*44.,2.3,-48.,8.,4.68,.18)
	_ceiling(0,42.,96.,12.)
	_ceiling(0,52.,8.,8.)
	_ceiling(0,76.,88.,40.)
	_box(_upper,grey,0,2.3,96.,88.,4.68,.33)
	for s: float in SIDES:
		_box(_upper,grey,44.*s,2.3,76.,.3,4.68,40.)
		_box(_upper,grey,24.*s,2.3,56.05,40.,4.68,.29)
	for r: Rect2 in PARTITIONS:
		var p:=r.get_center()
		var along:=r.size.x>r.size.y
		var shell_cut:=r.position==Vector2(-22,12.48)
		_box(_deck,grey,p.x,.6,p.y,r.size.x,1.2,r.size.y)
		var edge:=Vector2(.037,0.) if not along else Vector2(0.,.037)
		for data: Array in [[.13,.26,dark],[.82,.29,_mint],[1.18,.088,zinc]]:
			_box(_deck,data[2],p.x,data[0],p.y,r.size.x+edge.x,data[1],r.size.y+edge.y)
		if shell_cut:
			_box(_upper,_glass,p.x,2.025,p.y,.068,1.72,r.size.y)
			for k in 7:
				_box(_upper,dark,p.x,2.03,r.position.y+float(k)*r.size.y/6.,.21,1.71,.105)
			_box(_upper,steel,p.x,2.82,p.y,.42,.16,r.size.y)
			_box(_upper,shell,p.x,3.73,p.y,r.size.x,1.73,r.size.y)
		else:
			_box(_upper,shell,p.x,2.905,p.y,r.size.x,3.38,r.size.y)
			for k in floori(maxf(r.size.x,r.size.y)/2.):
				var pt:=r.position+Vector2(2.*k+.15,r.size.y*.5) if along else r.position+Vector2(r.size.x*.5,2.*k+.15)
				_box(_upper,grey,pt.x,2.9,pt.y,.054 if along else r.size.x+.02,3.36,r.size.y+.02 if along else .054)
		_box(_upper,dark,p.x,4.28,p.y,r.size.x+edge.x*4.,.18,r.size.y+edge.y*4.)
	_arch(-28.,12.24,180.,"LABORATOIRE","TRANSIT   /   PORTE")
	_arch(-14.24,20.,90.,"OBSERVATION","ACCÈS   /   SGC")
	_arch(-21.78,26.,-90.,"OBSERVATION","LABORATOIRE")
	for x: float in [-31.,-25.,-18.]:
		for z: float in [15.,22.,29.]:
			_tube(_upper,x,z)
	for p: Vector2 in [Vector2(-28,17),Vector2(-27,27),Vector2(-18,17),Vector2(-18,26),Vector2(30,12),Vector2(29,20)]:
		Kit.omni(_upper,Vector3(p.x,3.72,p.y),Color("daefff"),3.3,8.)
	for p: Vector2 in [Vector2(-28,17),Vector2(-18,17),Vector2(30,10)]:
		Kit.omni(_deck,Vector3(p.x,2.8,p.y),Color("69d8ff"),1.35,7.)
	for s: float in SIDES:
		for x: float in [19.,26.,33.]:
			for z: float in [-22.,-14.,-6.,6.,32.]:
				_tube(_upper,s*x,4.95 if s*x>=26. and z==6. else z)
		for p: Vector2 in [Vector2(23,-16),Vector2(33,-12),Vector2(30,3),Vector2(18,5),Vector2(11,25),Vector2(23,31)]:
			Kit.omni(_upper,Vector3(s*p.x,3.88,p.y),Color("d6ebff"),2.5,14.)


func _tunnel() -> void:
	# Conduits pass from the side service sectors through the main transfer corridor.
	for j in 3:
		var x := -3.17+.31*j
		var m: Material=[red,teal,zinc][j]
		_rod(_upper,m,Vector3(x,4.05,18.1),Vector3(x,4.05,64.),.118,12)
		for side: float in SIDES:
			_rod(_upper,m,Vector3(15.2*side,4.19,x),Vector3(64.*side,4.19,x),.119,12)
	for i in 8:
		var p := 18.+i*6.
		for axis in 3:
			var hall: Node3D
			if axis == 0:
				hall=_group(_upper,0.,p,0.)
			elif axis == 1:
				hall=_group(_upper,p,0.,90.)
			else:
				hall=_group(_upper,-p,0.,-90.)
			if p==54.:
				continue
			_box(hall,steel,0,4.45,0,7.9,.22,.31)
			_tube(hall,0.,1.5,2.52,i%3==1)
			for s: float in SIDES:
				_box(hall,dark,3.13*s,4.05,0,.08,.75,.15)
				_box(hall,dark,2.87*s,3.69,0,1.07,.09,.16)
				if p>36.:
					_box(hall,steel,s*3.81,2.3,0,.22,4.55,.4)
					_box(hall,dark,s*3.55,3.45,0,1.51,.26,.38,Vector3(0,0,54.*s))
					_box(hall,amber,s*3.67,1.02,0,.055,.43,.16)
			if i%2==1:
				Kit.omni(hall,Vector3(0,3.52,1.37),Color("ffe4c2"),3.,12.)
			if p in [24.,42.]:
				var tag:=["D   /   ATELIERS","B   /   RÉSERVES","C   /   INFIRMERIE"][axis] as String
				_panel_sign(hall,"SGC   /   TRANSIT",0,3.41,0,4.,.61,blue,.394)
				var back:=_group(hall,0,0,180.)
				_panel_sign(back,tag,0,3.41,0,4.,.61,blue,.394)
	for p in [25.,33.,42.,57.]:
		for x in [-1.,1.]:
			for j in 3:
				_box(_deck,_mark,x*.42,.019,p+j*.42,1.04,.017,.122,Vector3(0,25.*x,0))
	for side: float in SIDES:
		for i in 3:
			var x := (22.+8.*i)*side
			var mark:=_group(_deck,x,0.,90.*side)
			for j in 3:
				for k: float in SIDES:
					_box(mark,_mark,.42*k,.019,.41*j,1.04,.018,.12,Vector3(0,25.*k,0))
		var token:=_group(_deck,27.*side,0.,90.*side)
		_text(token,"B" if side>0 else "C",Vector3(0,.036,0),2.58,Color("e6d3b5"),-90)
		var banner:=_group(_upper,side*19.,0.)
		_panel_sign(banner,"B    /    ASCENSEURS" if side>0 else "C    /    LABORATOIRE",0,3.18,0,4.65,.57,blue,.37)
		_box(banner,steel,0,4.02,0,.073,1.05,.09)
	_text(_deck,"LABORATOIRE",Vector3(-28.,.04,10.),.91,Color("acddda"),-90,true)
	_text(_deck,"OBSERVATION",Vector3(-18.,.04,10.),.87,Color("acddda"),-90,true)
	# Branch ductwork at the machinery deck, clear of the corridors and entries.
	for x: float in [-11.,11.,17.,23.,29.]:
		for z: float in [11.,18.,25.,30.]:
			_tube(_upper,x,z)
	for i in 5:
		_rod(_upper,[dark,red,steel,brass,teal][i],Vector3(-34.,4.08,7.1+.25*i),Vector3(-8.25,4.08,7.1+.25*i),.088)
		_rod(_upper,[dark,red,steel,brass,teal][i],Vector3(8.3+.22*i,4.08,6.4),Vector3(8.3+.22*i,4.08,35.8),.079)
	for x in [-31.,-26.,-21.,-16.,-11.]:
		_box(_upper,dark,x,3.93,7.65,.11,.104,1.7)

func _drawers(n: Node3D,x: float,z: float,wide: float,deep: float) -> void:
	var count := maxi(1,roundi(wide/1.18))
	var width := wide/count
	_box(n,black,x,.12,z,wide-.14,.24,deep-.16)
	_box(n,blue,x,.58,z,wide,.81,deep)
	_box(n,_ceramic,x,.996,z,wide+.09,.105,deep+.07)
	for i in count:
		var cx := x+(i+.5)*width-wide*.5
		for j in 3:
			var y:=.31+j*.245
			_box(n,_mint,cx,y,z+deep*.5,width-.05,.223,.052)
			_box(n,zinc,cx,y+.029,z+deep*.5+.036,.36,.042,.053)

func _flask(n: Node3D,x: float,y: float,z: float,m: Material) -> void:
	Kit.cyl(n,.113,.236,Vector3(x,y+.118,z),m,12,.6)
	Kit.cyl(n,.121,.33,Vector3(x,y+.163,z),_glass,12,.46)
	Kit.cyl(n,.056,.13,Vector3(x,y+.38,z),steel,12)
	Kit.cyl(n,.072,.054,Vector3(x,y+.44,z),brass,12)

func _lab() -> void:
	_drawers(_deck,-28.,18.,7.35,1.46)
	_drawers(_deck,-24.,13.1,3.72,1.13)
	var side:=_group(_deck,-33.06,19.95,90.)
	_drawers(side,0.,0.,11.5,.81)
	for i in 6:
		var x := -4.66+i*1.84
		_box(side,blue,x,1.88,-.15,1.71,1.38,.41)
		for k in 2:
			_box(side,steel,x-.403+k*.806,1.88,.071,.781,1.31,.052)
			_box(side,black,x-.403+k*.806,1.98,.105,.68,.83,.028)
			_box(side,_ceramic,x-.403+k*.806,1.61,.124,.65,.033,.038)
			for j in 3:
				_box(side,[_mint,brass,blue,_ivory][(i+j)%4],x-.62+k*.806+j*.21,1.83,.127,.145,.4-j*.046,.041)
		_box(side,lamp,x,1.19,.04,1.56,.035,.029)
	# One articulated task light, a small microscope, labelled sample trays.
	for x in [-31.09,-25.45]:
		_box(_deck,steel,x,1.11,17.68,.44,.13,.42)
		_rod(_deck,black,Vector3(x,1.1,17.64),Vector3(x+.21,1.87,17.5),.045)
		_rod(_deck,steel,Vector3(x+.21,1.87,17.5),Vector3(x+.53,1.87,18.),.06)
		Kit.cyl(_deck,.153,.16,Vector3(x+.53,1.8,18.),blue,14,.56)
		Kit.cyl(_deck,.12,.026,Vector3(x+.53,1.71,18.),lamp,14)
	var scope:=_group(_deck,-29.62,18.15)
	_box(scope,_ivory,0,1.097,0,.52,.09,.57)
	_box(scope,_ivory,0,1.36,-.214,.19,.56,.15)
	_box(scope,black,0,1.34,0,.52,.045,.35)
	_box(scope,_ivory,0,1.65,-.083,.25,.19,.43)
	Kit.cyl(scope,.083,.153,Vector3(0,1.52,.045),zinc,12,.84)
	for s: float in SIDES:
		_rod(scope,black,Vector3(s*.038,1.67,.042),Vector3(s*.067,1.835,.204),.05,12)
	for i in 5:
		var x := -27.65+i*.396
		_flask(_deck,x,1.055,18.21,[lcd,_mint,blue,_ivory,amber][i])
		_flask(_deck,x,1.055,17.81,[brass,lcd,blue,teal,dark][i])
	_box(_deck,blue,-28.57,1.105,18.1,1.02,.072,.67)
	_box(_deck,_ivory,-28.57,1.15,18.1,.89,.027,.61)
	for k in 5:
		_box(_deck,dark,-28.61,1.165,17.89+.071*k,.59,.004,.017)
	for j in 2:
		_console(_deck,-31.15+j*1.77,0.,30.08,j)
	_box(_deck,black,-24.,1.67,12.97,2.99,1.64,.28)
	_display(_deck,Vector3(-24.,1.67,13.13),2.82,1.5,0)
	_panel_sign(_upper,"ANALYSE   /   28-A",-24.,3.,12.64,3.26,.45,blue,.33)
	_box(_deck,steel,-26.11,1.39,30.67,3.86,2.74,1.52)
	for i in 5:
		var x: float=-27.52+.71*i
		_box(_deck,dark,x,1.41,29.877,.66,2.54,.081)
		for j in 8:
			_box(_deck,black,x,.35+.28*j,29.827,.58,.185,.035)
			_box(_deck,lcd if j%4 else amber,x+.22,.35+.28*j,29.796,.039,.039,.014)


func _observation() -> void:
	# Isolated sample chamber with a transparent surround and six light bars.
	var drum:=_group(_deck,-18.03,16.17)
	for data: Array in [[1.86,.46,.23,dark],[1.78,.17,.54,zinc],[1.63,.22,.75,blue],[1.58,.07,.89,lcd],[1.48,.045,.946,black]]:
		Kit.cyl(drum,data[0],data[1],Vector3.UP*data[2],data[3],32)
	for data: Array in [[.04,.64,.13,teal],[-.37,.46,.27,lcd],[.44,.54,-.29,_turquoise],[-.41,.52,-.34,_mint]]:
		var x: float=data[0]
		var y: float=data[1]
		var z: float=data[2]
		var rock:=_group(drum,x,z)
		rock.position.y=.98
		rock.rotation.z=-x*.69
		Kit.cyl(rock,.25,y*1.6,Vector3.UP*y*.8,data[3],5,.85)
		Kit.cyl(rock,.215,.31,Vector3.UP*(y*1.6+.155),data[3],5,.03)
	Kit.cyl(drum,1.39,1.94,Vector3.UP*1.94,_glass,32)
	for i in 6:
		var a := (i+.5)*TAU/6.
		var x:=1.46*sin(a)
		var z:=1.46*cos(a)
		Kit.cyl(drum,.079,2.,Vector3(x,1.94,z),steel,12)
		Kit.cyl(drum,.041,1.55,Vector3(x*.915,1.96,z*.915),lcd,8)
	Kit.torus(drum,1.29,1.59,Vector3.UP*2.96,dark)
	Kit.torus(drum,1.319,1.451,Vector3.UP*2.81,lamp)
	Kit.omni(drum,Vector3.UP*1.88,Color("63ebff"),.98,4.)
	for i in 2:
		_console(_deck,-20.31+i*4.06,0.,18.39,2-i)
	_panel_sign(_upper,"OBSERVATION   /   28-B",-18.02,3.46,12.64,5.1,.62,teal,.42)
	_box(_deck,steel,-18.2,.47,31.,6.47,.94,.89)
	for i in 5:
		_box(_deck,_ivory,-20.56+i*1.182,1.1,31.,1.05,.39,.53)
		_box(_deck,blue,-20.56+i*1.182,1.15,30.722,.68,.22,.04)

func _shaft() -> void:
	# Two cars share the concrete core. The steel lintel caps the cutaway
	# and the remaining height reaches the ceiling when walking inside.
	var x:=LIFT_SHAFT.get_center().x
	var rear:=LIFT_SHAFT.position.y
	var base:=_group(_deck,x,rear)
	var top:=_group(_upper,x,rear)
	_box(base,shell,0,1.70,1.46,7.76,3.4,2.64)
	_box(base,dark,0,.155,1.46,7.94,.31,2.83)
	_box(base,blue,0,.79,1.46,7.84,.45,2.72)
	_box(base,brass,0,1.025,1.46,7.87,.052,2.75)
	_box(base,steel,0,3.46,1.65,7.95,.17,3.26)
	# Legible from the RTS camera, enclosed by the shaft on foot.
	_box(base,dark,0,3.56,1.6,7.55,.05,2.84)
	_box(base,blue,0,3.61,1.6,5.03,.06,2.65)
	_text(base,"ASCENSEURS",Vector3(0.,3.65,1.6),.88,Color("f2d8a8"),-90,true)
	for s: float in SIDES:
		_box(base,brass,2.58*s,3.595,1.6,.06,.043,2.65)
		for j in 7:
			_box(base,steel,3.16*s,3.615,.51+j*.36,.76,.089,.142)
	_box(top,shell,0,4.07,1.49,7.76,1.09,2.7)
	_box(top,dark,0,4.43,1.58,7.94,.34,3.07)
	_box(top,blue,0,3.925,2.86,7.76,.77,.16)
	# Deep jambs bridge the door surrounds, slab edges and outer corner guards.
	for s: float in SIDES:
		_box(base,grey,s*3.64,1.69,2.97,.53,3.42,.72)
		_box(base,dark,s*3.68,1.68,3.29,.45,3.38,.17)
		_box(base,steel,s*3.68,1.76,3.385,.28,3.02,.048)
		_box(base,brass,s*3.68,.68,3.416,.29,.18,.022)
		for dz: float in [.21,2.72]:
			_box(base,steel,s*3.91,1.69,dz,.14,3.4,.27)
			_box(base,dark,s*3.92,.35,dz,.16,.71,.32)
			_box(top,steel,s*3.91,3.92,dz,.14,.81,.27)
		var side:=_group(base,s*3.88,1.46,s*90.)
		_box(side,blue,0,2.12,.027,1.52,1.63,.062)
		_text(side,"28",Vector3(0,2.29,.066),.89)
		_text(side,"ASCENSEURS",Vector3(0,1.71,.066),.234,Color("#efc071"),0.,true)
		_box(side,lamp,0,3.01,.059,1.39,.05,.096)
	# Maintenance face on the opposite side, seen from the transfer tunnel.
	var back:=_group(base,0.,.14,180.)
	for i in 5:
		_box(back,grey,(i-2)*1.88,1.75,.038,.108,3.24,.124)
	for s: float in SIDES:
		var cx:=s*1.88
		_box(back,dark,cx,2.12,.038,2.14,1.45,.114)
		_box(back,black,cx,2.12,.098,1.94,1.26,.034)
		for j in 8:
			_box(back,steel,cx,1.61+j*.15,.12,1.85,.073,.055)

func _lifts() -> void:
	_shaft()
	var wall:=_group(_deck,30.,8.67)
	_box(wall,blue,0,1.687,0,7.33,3.42,.41)
	for i in 2:
		var x:=i*3.55-1.78
		_box(wall,dark,x,1.427,.25,2.92,2.89,.32)
		for s: float in SIDES:
			_box(wall,zinc,x+s*.59,1.34,.442,1.14,2.65,.113)
			_box(wall,steel,x+s*.566,.31,.497,1.01,.48,.041)
			_box(wall,black,x+s*1.37,1.41,.405,.25,2.83,.23)
			_box(wall,lamp,x+s*1.36,1.99,.522,.059,1.35,.034)
		_panel_sign(wall,"A 0"+str(i+1)+"     /     28",x,3.015,.24,2.88,.396,black,.32)
		_text(wall,"SGC",Vector3(x+.56,1.58,.514),.294,Color("2c4355"))
		var plaque:=_group(wall,x,.57)
		_stripe(plaque,2.65,.102,0.)
	_box(wall,black,0,1.46,.46,.345,.81,.286)
	for i in 3:
		Kit.cyl(wall,.054,.04,Vector3(0,1.26+i*.18,.619),amber if i==2 else zinc,12,1.,Vector3(90,0,0))
	_panel_sign(_upper,"ASCENSEURS   /   NIVEAUX  27  ·  28",30.,3.96,8.96,6.75,.61,blue,.404)
	for s: float in SIDES:
		_box(_deck,_mark,30.+s*3.44,.018,11.13,.075,.026,3.28)
	_box(_deck,_mark,30.,.018,12.75,6.96,.026,.075)
	var lockers:=_group(_deck,33.015,15.94,-90.)
	for i in 14:
		var x := .808*(i-6.5)
		_box(lockers,dark,x,1.24,0,.797,2.49,.83)
		_box(lockers,_mint if i%2 else blue,x,1.255,.431,.727,2.29,.062)
		for y: float in [.45,2.09]:
			for j in 4:
				_box(lockers,black,x,y+.043*j,.466,.41,.023,.018)
		_box(lockers,zinc,x+.22,1.32,.491,.053,.219,.066)
		_box(lockers,_ivory,x,1.85,.472,.39,.153,.018)
		_text(lockers,"SG   %02d" % (i+1),Vector3(x,1.856,.492),.091,Color("172432"),0,true)
	var bench:=_group(_deck,28.15,19.67)
	_box(bench,dark,0,.36,0,4.,.72,1.15)
	_box(bench,_ivory,0,.76,0,4.19,.13,1.29)
	for i in 3:
		var x := 1.21*(i-1.)
		_box(bench,teal,x,1.067,0,1.08,.49,.78)
		_box(bench,black,x,1.254,0,1.094,.062,.788)
		for s: float in SIDES:
			_box(bench,zinc,x+s*.315,1.234,.394,.071,.148,.04)


func _fittings() -> void:
	# Room identities remain readable with roofs removed.
	for p: Vector2 in [Vector2(-28,18),Vector2(-18.25,17.5)]:
		var width:=4.2 if p.x< -22. else 3.34
		var depth:=1.27 if p.x< -22. else 4.
		var x:=p.x
		var z:=p.y
		for side: float in SIDES:
			_box(_deck,_ivory,x+side*width,.023,z,.062,.018,depth*2.)
			_box(_deck,_ivory,x,.023,z+side*depth,width*2.,.018,.062)
			for end: float in SIDES:
				_box(_deck,_mark,x+side*(width-.4),.025,z+end*depth,.83,.022,.099)
		_text(_deck,"SCIENCES   /   28-A" if p.x< -22. else "OBS   /   28-B",Vector3(x,.028,z+depth+.62),.586,Color("b8d9d9"),-90,true)
	# Drop ceiling cable trays, perimeter reveal and amber inspection lamps.
	for i in 3:
		for x: float in [-32.42,-23.,-15.5,32.61]:
			_rod(_upper,[teal,steel,brass][i],Vector3(x+i*.186,4.12,12.67),Vector3(x+i*.186,4.12,31.5),.076)
		_rod(_upper,[steel,red,zinc][i],Vector3(-33.5,4.31-i*.16,12.65),Vector3(-22.14,4.31-i*.16,12.65),.057)
	for x: float in [-29.9,-25.9,-31.75]:
		_box(_upper,steel,x,4.15,12.63,.087,.589,.25)
	for x: float in [-30.56,-24.96]:
		Kit.omni(_deck,Vector3(x,1.64,18.04),Color("fff2bf"),.36,1.62)
	for x: float in [-30.,-26.,-19.,-16.]:
		for z: float in [26.,30.]:
			_box(_upper,black,x,4.558,z,1.87,.117,.88)
			for j in 6:
				_box(_upper,steel,x,4.493,z+.127*j-.318,1.76,.043,.071)
	for i in 2:
		var base:=_group(_upper,-32.24+8.72*i,12.6)
		_box(base,teal,0,2.09,0,.98,.86,.093)
		_text(base,"28",Vector3(0.,2.13,.06),.54)
		_text(base,"LABORATOIRE",Vector3(0.,1.831,.06),.13,Color("e9edf9"),0.,true)
	# File folders and a task pad are visible even at eye level.
	for i in 5:
		var palette: Material=[brass,blue,teal,_ivory,dark][i]
		_box(_deck,palette,-24.75,1.078+i*.052,18.24,.56,.047,.44,Vector3(0,5.*i,0))
	for i in 3:
		_box(_deck,black,-30.66+i*.13,1.079,18.36,.039,.033,.414,Vector3(0,9.*i,0))
