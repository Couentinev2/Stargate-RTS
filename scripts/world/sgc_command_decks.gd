extends "res://scripts/world/sgc_interior.gd"
## A cutaway control room for the RTS with its upper briefing deck in walk mode.
## All rectangles are in SGC x/z, relative to the existing gate at (0, 0, -16).

static func spawn(floor_number: int) -> Vector3:
	return Vector3(0.,5.,16.45) if floor_number==27 else Vector3(0.,0.,11.95)

static func obstacles(floor_number: int) -> Array[Rect2]:
	if floor_number==27:
		return [
			Rect2(-10.,6.,20.,.62), Rect2(-10.,33.3,20.,.7),
			Rect2(-10.,6.,.52,28.), Rect2(9.48,6.,.52,28.),
			Rect2(-2.35,9.05,4.7,6.35), Rect2(4.34,6.55,3.56,3.65),
			Rect2(-10.,17.75,3.8,.5), Rect2(-3.8,17.75,3.,.5),
			Rect2(-.95,18.,.5,11.), Rect2(-10.,28.75,9.55,.5),
			Rect2(-7.42,23.,4.6,2.9), Rect2(-4.15,24.9,1.2,1.26), Rect2(-9.6,27.9,8.8,.94),
			Rect2(-.8,17.75,3.05,.5), Rect2(5.2,17.75,4.8,.5),
			Rect2(6.45,18.,3.55,11.), Rect2(1.5,32.25,4.5,1.75),
		]
	return [
		Rect2(-8.,6.,16.,.52), Rect2(-8.,17.5,16.,.5),
		Rect2(-8.,6.,.52,4.), Rect2(7.48,6.,.52,4.),
		Rect2(-8.,14.,.52,4.), Rect2(7.48,14.,.52,4.),
		Rect2(4.34,6.55,3.56,3.65), Rect2(-4.8,8.1,8.4,1.4),
		Rect2(-3.4,9.45,1.3,1.28), Rect2(1.45,9.45,1.3,1.28),
		Rect2(-7.45,6.46,1.8,3.2), Rect2(-7.43,16.35,14.86,1.25),
		Rect2(-4.85,13.1,9.7,1.15)
	]

static func build(low: Node3D, visit: Node3D) -> void:
	var builder = new()
	builder._assemble(low,visit)

var glass := Kit.mat("sgcd_glass",Color(.12,.38,.54,.074),.13,.22)
var walnut := Kit.mat("sgcd_walnut",Color("#743d29"),.63,.03)
var edge := Kit.mat("sgcd_edge",Color("#ae6a3c"),.29,.19)
var paper := Kit.mat("sgcd_paper",Color("#f8edcf"),.78)
var leather := Kit.mat("sgcd_hide",Color("#162d3c"),.47,.03)
var floor_m := Kit.tmat("sgcd_base","concrete_floor",Color("#8296a0"),.25,.08,.62)
var briefing_floor := Kit.tmat("sgcd_carpet","bunker_concrete",Color("#315062"),.4,.01,.88)

func _assemble(low: Node3D, visit: Node3D) -> void:
	var ops := _group(low,"Controle28")
	var tower := _group(visit,"Passerelle28")
	var upper := _group(visit,"Briefing27",Vector3.UP*5.)
	_structure(ops,tower,8.)
	_control(ops,tower)
	_structure(upper,upper,10.)
	_briefing(upper)
	_office(upper)
	_stairs(tower)
	for n: Node3D in [ops,tower,upper]:
		StaticDetail.flatten(n)
		StaticDetail.batch(n)
	# Keep animated people out of the static geometry batch.
	if GalaxyCampaign.enabled():
		var officer:=UnitVisual.new()
		officer.name="Valmont"
		upper.add_child(officer)
		officer.build("sg_general","tauri")
		officer.position=Vector3(-3.53,.047,25.54)
		officer.rotation.y=PI+.33
		officer.scale*=.84

func _group(parent: Node3D, tag: String, offset:=Vector3.ZERO, yaw:=0.) -> Node3D:
	var group:=Node3D.new()
	group.name=tag
	group.position=offset
	group.rotation_degrees.y=yaw
	parent.add_child(group)
	return group

func _legend(n: Node3D, txt: String, pos: Vector3, size: float, angle:=0.,col:=Color("#e1edf0"),condensed:=true) -> void:
	var block:=_group(n,"Signaletique",pos,angle)
	_text(block,txt,Vector3.ZERO,size,col,0.,condensed)

func _strip(n: Node3D, center: Vector3, length: float, portrait:=false, warm:=false) -> void:
	var g:=_group(n,"Reglette",center,90. if portrait else 0.)
	_box(g,dark,0,0,0,length+.16,.18,.61)
	_box(g,black,0,-.094,0,length+.045,.05,.485)
	for s: float in SIDES:
		_box(g,amber if warm else lamp,0,-.129,.108*s,length,.045,.105)
	for x: float in [-.47,-.29,.29,.47]:
		_box(g,steel,x*length,-.167,0,.025,.028,.422)

func _structure(n: Node3D, high: Node3D, w: float) -> void:
	var above:=w>9.
	var tag:="27" if above else "28"
	# The observation windows leave an opening clear of mullions on the ring axis.
	for face: float in SIDES:
		var x: float=face*(w+4.36)*.5
		var panel: float=w-4.36
		_box(n,shell,x,.48,6.28,panel,.96,.5)
		_box(n,blue,x,.61,6.01,panel,.36,.07)
		_box(n,steel,x,.975,6.28,panel,.076,.62)
		for xx: float in [4.4, w-.3]:
			_box(high,grey,xx*face,2.41,6.26,.44,4.82,.52)
			_box(high,blue,xx*face,2.41,6.,.34,4.8,.085)
			_box(high,lamp,xx*face,2.5,6.55,.052,2.05,.046)
		_box(high,dark,(w+4.24)*.5*face,2.45,6.255,.124,2.96,.23)
	for height: float in [.655,3.69]:
		_box(high,dark,0,height,6.24,w*2.-.3,.17,.51)
		_box(high,zinc,0,height+.078,6.51,w*2.-.3,.034,.042)
	_box(n,grey,0,.32,6.24,8.65,.65,.48)
	_box(n,blue,0,.31,6.,8.65,.35,.082)
	_box(n,dark,0,.65,6.23,8.91,.134,.55)
	_box(n,steel,0,.736,6.24,8.65,.044,.6)
	var pane:=Kit.box(high,Vector3(w*2.-.65,2.89,.024),Vector3(0,2.175,6.22),glass)
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(high,shell,0,4.27,6.25,2.*w,1.01,.51)
	_box(high,blue,0,4.23,6.25,2.*w,.65,.59)
	for side: float in SIDES:
		var angle:=0. if side>0 else 180.
		_legend(high,"SALLE DE BRIEFING" if above else "SALLE DE CONTRÔLE",Vector3(0,4.22,6.25+.312*side),.45,angle)
		_legend(high,tag,Vector3((w-1.)*side,4.22,6.25+.312*side),.52,angle,Color("#ffd281"),false)
		for i in 3:
			_box(high,brass,side*(3.1+.34*i),4.24,6.25,.15,.45,.62,Vector3(0,0,-22))
		_box(high,dark,side*(w-1.6),4.21,6.24,1.3,.52,.64)
		_box(high,lamp,side*(w-1.6),4.21,6.25,1.16,.11,.665)
	# Heavy frame, cable trays, service pipes. The lateral portals stay open.
	for s: float in SIDES:
		var outer:=s*(w-.225)
		for zz: float in [8.,16.]:
			_box(n,shell,outer,.606,zz,.45,1.212,4.)
			_box(n,blue,outer,.79,zz,.488,.27,4.)
			_box(n,dark,outer,1.225,zz,.53,.067,4.)
			_box(high,shell,outer,3.,zz,.45,3.53,4.)
			_box(high,dark,outer,3.47,zz,.52,.084,4.)
			for p in 2:
				_box(high,steel,outer,2.16,zz+(p-.5)*3.72,.545,4.32,.09)
		if above:
			_box(n,shell,outer,2.4,12.,.45,4.8,4.)
			_box(n,blue,outer,.79,12.,.49,.27,4.)
			_box(high,dark,outer,2.54,12.,.66,2.,4.28)
			_box(high,black,outer,2.54,12.,.68,1.94,4.18)
			var monitor:=_group(high,"Ecran",Vector3((w-.573)*s,2.56,12.),-90.*s)
			_display(monitor,Vector3.ZERO,3.98,1.79,0 if s<0 else 1)
		else:
			for z: float in [9.88,14.12]:
				_box(n,steel,outer,.69,z,.55,1.38,.24)
				_box(high,dark,outer,2.21,z,.58,1.72,.24)
				_box(high,amber,outer,2.4,z,.6,.42,.12)
			_box(high,grey,outer,3.92,12.,.48,1.82,4.)
			_box(high,dark,outer,3.31,12.,.6,.62,4.26)
			_box(high,lamp,outer,3.,12.,.59,.072,2.72)
			_legend(high,"CONTRÔLE   •   28",Vector3(s*(w+.09),3.31,12.),.31,s*90.)
			_legend(high,"COULOIR   •   28",Vector3(s*(w-.55),3.31,12.),.31,-s*90.)
		_box(high,dark,s*(w-.81),4.47,12.,1.15,.54,11.44)
		for i in 3:
			var x:=s*(w-.51-i*.32)
			_rod(high,[steel,teal,brass][i],Vector3(x,4.07,6.48),Vector3(x,4.07,17.77),.096)
		for z: float in [7.52,10.47,13.46,16.51]:
			_box(high,steel,s*(w-.81),4.,z,1.04,.07,.096)
	# Perforated ceiling. The actual floor above has an open stairwell.
	if above:
		_box(high,black,0,4.91,20.,w*2.,.31,28.)
	else:
		_box(n,floor_m,0,-.035,12.,15.91,.12,11.93)
		for i in range(-3,4):
			_box(n,steel,i*2.,.029,12.,.024,.014,11.55)
	for zz: float in [10.42,14.22,17.61]:
		_box(high,dark,0,4.51,zz,2.*w-.57,.38,.23)
		_box(high,steel,0,4.26,zz,2.*w-.54,.092,.34)
	for zz: float in [8.42,12.36,16.07]:
		for x: float in [-3.55,0.,3.55]:
			if not above and x>0 and zz<10.:
				continue
			_strip(high,Vector3(x,4.39,zz),2.66)
	for x: float in [-3.8,3.8]:
		Kit.omni(high,Vector3(x,3.83,12.1),Color("#c7e4ff"),3.7,10.)



func _stairs(n: Node3D) -> void:
	var a:=Vector3(6.08,0.,8.34)
	_rod(n,zinc,a,a+Vector3.UP*6.06,.105,16)
	for i in 28:
		var deg:=i*13.5-152.
		var arm:=_group(n,"Marche",a+Vector3.UP*(i+1)*5./28.,deg)
		_box(arm,walk,.77,-.04,0,1.43,.086,.246)
		_box(arm,zinc,1.29,-.04,0,.445,.09,.327)
		_box(arm,brass,1.29,.01,0,.417,.01,.042)
		_rod(arm,dark,Vector3(1.46,0,0),Vector3(1.46,1.,0),.035)
		var link:=Vector3(1.46,1.,0)
		_rod(arm,brass,link,link.rotated(Vector3.UP,deg_to_rad(13.5))+Vector3.UP*5./28.,.054)
	for z: float in [6.72,10.02]:
		_rails(n,Vector3(4.47,5.,z),Vector3(7.72,5.,z),steel,1.1)
	_rails(n,Vector3(7.72,5.,6.72),Vector3(7.72,5.,10.02),brass,1.1)
	_rails(n,Vector3(4.47,5.,6.72),Vector3(4.47,5.,10.02),brass,1.1)

func _chair(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var n:=_group(parent,"Siege",pos,yaw)
	Kit.cyl(n,.05,.4,Vector3(0,.25,0),steel,8)
	for i in 5:
		var wheel:=Vector3(.41,.05,0).rotated(Vector3.UP,i*TAU/5.)
		_rod(n,black,Vector3(0,.13,0),wheel,.036)
		Kit.sphere(n,.05,wheel,black)
	_box(n,leather,0,.491,0,.654,.164,.69)
	_box(n,dark,0,.75,.308,.182,.61,.096)
	_box(n,leather,0,.887,.33,.64,.69,.15,Vector3(7,0,0))
	_box(n,blue,0,1.06,.244,.57,.177,.058,Vector3(7,0,0))
	for s: float in SIDES:
		_rod(n,steel,Vector3(s*.332,.47,0),Vector3(s*.37,.75,0),.023)
		_box(n,black,s*.367,.746,-.036,.092,.068,.39)

func _screen(n: Node3D, x: float, z: float, page: int) -> void:
	_box(n,black,x,.944,z,.53,.038,.32)
	_box(n,dark,x,1.091,z,.122,.3,.103)
	_box(n,dark,x,1.284,z,.981,.565,.208,Vector3(-6,0,0))
	_box(n,black,x,1.284,z+.096,.926,.52,.056,Vector3(-6,0,0))
	_display(n,Vector3(x,1.294,z+.129),.862,.457,page,-6.)
	_box(n,black,x,.955,z+.519,.721,.071,.268,Vector3(-6,0,0))
	for i in 4:
		_box(n,steel,x-.056,.996,z+.413+.058*i,.527,.018,.038)
		_box(n,lcd if i>1 else amber,x+.291,.996,z+.413+.058*i,.064,.018,.038)
	_box(n,lcd,x+.39,1.041,z+.161,.025,.019,.02)

func _control(n: Node3D, high: Node3D) -> void:
	# Low stations in two rows and a clear aisle to the observation window.
	for z: float in [8.79,13.65]:
		var first:=z<10.
		var x:=-.6 if first else 0.
		var width:=8.36 if first else 9.65
		_box(n,dark,x,.48,z,width-.06,.857,.84)
		_box(n,steel,x,.874,z,width,.102,1.141)
		_box(n,blue,x,.639,z+.421,width-.09,.178,.063)
		_box(n,black,x,.087,z,width-.13,.139,.901)
		for s: float in SIDES:
			_box(n,brass,x+s*(width*.5-.08),.93,z,.06,.022,1.114)
			for station: int in 2:
				var px:=x+s*(.91+station*1.58)
				_screen(n,px,z-.23,station)
				_box(n,steel,px,.55,z+.448,1.2,.337,.074)
				_box(n,black,px,.56,z+.486,.5,.09,.04)
				_box(n,lcd,px+.32,.56,z+.486,.037,.036,.043)
		_box(n,dark,x,1.03,z-.358,.47,.206,.38)
		for i in 3:
			_box(n,amber if i==0 else led,x-.12+i*.12,1.039,z-.155,.064,.069,.029)
		_papers(n,x,.929,z+.245,.0)
	for side: float in SIDES:
		_chair(n,Vector3(-.32+2.424*side,.036,10.11),-side*14.)
	# A bank of signal cabinets with staggered indicators.
	for pair in 2:
		var rack:=_group(n,"Modules",Vector3(-6.59,0,7.47+pair*1.37),90.)
		_box(rack,black,0,1.12,0,1.24,2.24,.88)
		_box(rack,blue,0,2.224,0,1.32,.118,1.022)
		for k in 7:
			var y:=.278+k*.26
			_box(rack,dark,0,y,.464,1.14,.207,.072)
			_box(rack,zinc,-.3,y,.514,.442,.108,.024)
			for i in 5:
				_box(rack,[teal,amber,lcd,black,led][(k+pair+i)%5],.114+.083*i,y,.537,.035,.048,.024)
	# Rear wall, consoles and a readable emblem when viewed from the RTS camera.
	_box(n,shell,0,.713,17.764,16.,1.423,.459)
	_box(n,blue,0,1.17,17.768,16.,.359,.51)
	_box(n,dark,0,1.462,17.768,16.,.108,.612)
	_box(high,shell,0,3.074,17.763,16.,3.152,.46)
	_box(high,blue,0,3.61,17.763,16.,.574,.531)
	_legend(high,"SGC    •    NIVEAU   28",Vector3(0,3.62,18.04),.453)
	var rear:=_group(n,"Reseau",Vector3(0,0,17.72),180.)
	_box(rear,dark,0,.486,.558,14.51,.94,.933)
	_box(rear,steel,0,1.023,.558,14.56,.12,1.21)
	_text(n,"SGC   •   28",Vector3(0,1.098,17.04),.644,Color("#274555"),-90.)
	_legend(n,"CENTRE   DE   COMMANDEMENT",Vector3(0.,1.173,18.034),.299,0.,Color("#e1c485"))
	for i in range(-2,3):
		var wrap:=_group(high,"Diagnostics",Vector3(2.766*i,2.259,17.426),180.)
		_box(wrap,dark,0,0,0,2.703,1.58,.244)
		_display(wrap,Vector3(0,0,.128),2.597,1.482,absi(i)%2)
	for side: float in SIDES:
		_box(high,dark,side*5.17,3.612,17.44,3.02,.27,.153)
		_box(high,lamp,side*5.17,3.612,17.35,2.846,.057,.055)
	_legend(high,"RÉSEAU DES PORTES",Vector3(0,3.62,17.483),.452,180.)
	Kit.omni(high,Vector3(0,2.16,9.3),Color("#57c6ff"),1.48,4.2)
	Kit.omni(high,Vector3(0,2.62,16.03),Color("#6bcfff"),1.8,5.)

func _papers(parent: Node3D,x: float,y: float,z: float,angle: float) -> void:
	var n:=_group(parent,"Dossier",Vector3(x,y,z),angle)
	_box(n,walnut,0,.015,0,.364,.031,.462)
	_box(n,paper,.024,.036,.022,.307,.019,.397)
	_box(n,blue,.023,.047,-.081,.224,.004,.052)
	for row in 4:
		_box(n,steel,-.006,.047,-.019+.037*row,.184,.004,.012)
	_box(n,brass,.16,.062,.073,.019,.026,.221,Vector3(0,-13,0))
	Kit.cyl(n,.057,.146,Vector3(.297,.079,-.09),shell,14)
	Kit.cyl(n,.051,.003,Vector3(.297,.153,-.09),walnut,14)
	Kit.torus(n,.029,.045,Vector3(.357,.083,-.09),steel,Vector3(90,0,0),12)


func _briefing(n: Node3D) -> void:
	# An opening in the slab around the winding stair.
	for r: Rect2 in [Rect2(-10,6,14.43,28),Rect2(7.78,6,2.22,28),Rect2(4.43,6,3.35,.62),Rect2(4.43,10.08,3.35,23.92)]:
		_box(n,grey,r.get_center().x,-.19,r.get_center().y,r.size.x,.365,r.size.y)
		_box(n,briefing_floor,r.get_center().x,-.008,r.get_center().y,r.size.x,.043,r.size.y)
	_box(n,dark,0,-.211,6.045,20.,.4,.24)
	_box(n,brass,0,-.226,5.915,19.95,.066,.034)
	# Carpet inlay with expansion joints.
	for s: float in SIDES:
		_box(n,steel,s*3.87,.018,12.,.053,.01,9.07)
		_box(n,steel,0,.018,12.+s*4.53,7.74,.01,.053)
		_box(n,blue,s*3.693,.018,12.,.125,.01,8.71)
		_box(n,blue,0,.018,12.+s*4.354,7.51,.01,.124)
	# Polished long meeting table with semicircular ends and an inset cable race.
	for i in 3:
		var h: float=[.751,.797,.835][i]
		var w: float=[1.286,1.324,1.31][i]
		var m: Material=[dark,edge,walnut][i]
		_box(n,m,0,h,12.2,w*2.,.046,3.554)
		for s: float in SIDES:
			Kit.cyl(n,w,.046,Vector3(0,h,12.2+s*1.777),m,36)
	for s: float in SIDES:
		_box(n,walnut,0,.411,12.2+s*1.525,1.575,.751,.372)
		_box(n,steel,0,.075,12.2+s*1.525,1.721,.1,.59)
		for i in 4:
			var z:=10.257+i*1.285
			_chair(n,Vector3(s*1.72,.017,z),s*(90.+(i-1.5)*5.))
			_papers(n,s*.961,.863,z,90.*s+4.*i)
	_box(n,black,0,.867,12.2,.354,.021,4.516)
	for k in 11:
		_box(n,leather,0,.881,10.22+k*.394,.316,.011,.377)
		if k%3==0:
			_box(n,amber,0,.892,10.22+k*.394,.071,.013,.044)
	for s: float in SIDES:
		_box(n,brass,.205*s,.867,12.2,.024,.021,4.47)
		_rod(n,dark,Vector3(0,4.57,12.2+s*2.33),Vector3(0,3.99,12.2+s*2.33),.038)
	_box(n,dark,0,4.051,12.2,.64,.19,4.891)
	_box(n,lamp,0,3.95,12.2,.332,.043,4.79)
	Kit.omni(n,Vector3(0,3.,12.2),Color("#ffdbb0"),1.15,6.)
	# Door to office left, corridor to lifts right.
	for section: Vector2 in [Vector2(-8.1,3.8),Vector2(-2.3,3.),Vector2(1.2,2.1),Vector2(7.6,4.8)]:
		_wall(n,section.x,18.,section.y)
	for p: float in [-5.,3.724]:
		var length:=2.4 if p<0 else 2.95
		_box(n,shell,p,3.845,18.,length,1.89,.5)
		_box(n,blue,p,3.22,18.,length,.58,.56)
		_legend(n,"BUREAU DU GÉNÉRAL" if p<0 else "ASCENSEUR",Vector3(p,3.22,17.689),.247,180.)
		_legend(n,"BRIEFING",Vector3(p,3.22,18.303),.277)
		_box(n,lamp,p,2.886,18.,length-.26,.041,.153)
		for side: float in SIDES:
			_box(n,dark,p+side*length*.5,1.47,18.,.122,2.94,.57)
			_box(n,brass,p+side*length*.5,1.19,18.,.128,.28,.61)
	# Structural post over connecting wall.
	_wall(n,-.29,18.,1.13)
	_legend(n,"27",Vector3(-.29,2.42,17.69),.531,180.,Color("#cfdfde"),false)
	_legend(n,"27",Vector3(-.29,2.42,18.31),.531,0.,Color("#cfdfde"),false)

func _wall(n: Node3D,x: float,z: float,w: float,yaw:=0.) -> void:
	var slab:=_group(n,"Cloison",Vector3(x,0,z),yaw)
	_box(slab,shell,0,2.402,0,w,4.803,.466)
	_box(slab,grey,0,.732,0,w,1.42,.489)
	_box(slab,blue,0,1.28,0,w,.235,.505)
	_box(slab,dark,0,.151,0,w,.276,.527)
	_box(slab,steel,0,3.94,0,w,.088,.51)
	for k in range(1,ceili(w/2.8)):
		_box(slab,steel,w*(float(k)/ceili(w/2.8)-.5),2.45,0,.056,4.62,.489)

func _office(n: Node3D) -> void:
	_wall(n,-9.759,26.,16.,90.)
	_wall(n,9.759,26.,16.,90.)
	_wall(n,-.702,23.545,11.09,90.)
	_wall(n,-5.19,29.,9.614)
	_wall(n,6.708,23.545,11.09,90.)
	_wall(n,0.,33.74,20.)
	_wall(n,8.31,29.,3.39)
	# Service wall map, warm reading lights and brass trims.
	_box(n,leather,6.421,2.365,23.51,.167,2.718,7.22)
	for i in 3:
		var monitor:=_group(n,"Bureau",Vector3(6.319,2.365,21.199+i*2.31),-90.)
		_display(monitor,Vector3.ZERO,2.21,2.52,0 if i==1 else 1)
	for z: float in [19.94,23.51,27.09,30.66]:
		_strip(n,Vector3(2.812,4.203,z),3.77)
	for z: float in [20.38,26.43,31.21]:
		_strip(n,Vector3(-5.13,4.247,z),4.87,false,true)
		Kit.omni(n,Vector3(-5.2,3.62,z),Color("#ffce9f"),2.61,9.21)
		Kit.omni(n,Vector3(3.18,3.62,z),Color("#c2e5ff"),2.38,8.88)
	# Framed astronomical charts and an inset carpet in the office.
	_box(n,blue,-5.13,.025,23.38,6.29,.024,6.76)
	for side: float in SIDES:
		_box(n,brass,-5.13+side*2.96,.041,23.38,.026,.011,6.46)
		_box(n,brass,-5.13,.041,23.38+side*3.22,5.96,.011,.026)
		var panel:=_group(n,"Tableaux",Vector3(-5.23+4.244*side,2.35,23.148),-90.*side)
		_box(panel,walnut,0,0,0,4.15,1.86,.123)
		_box(panel,edge,0,0,.067,4.04,1.77,.035)
		_box(panel,leather,0,0,.095,3.91,1.67,.044)
		for ring in 4:
			Kit.torus(panel,.224+ring*.151,.232+ring*.151,Vector3(0,0,.131),steel,Vector3(90,0,0),36)
		for k in 92:
			var x:=sin(7.227*k)*1.717
			var y:=cos(12.093*k+.414*side)*.692
			Kit.sphere(panel,.013 if k%7 else .026,Vector3(x,y,.141),paper if k%6 else brass)
	# General's desk, blotter, reading lamp and files.
	_box(n,walnut,-5.13,.793,23.878,4.447,.133,1.63)
	_box(n,edge,-5.13,.712,23.878,4.491,.067,1.674)
	_box(n,walnut,-5.13,.485,23.33,4.24,.47,.127)
	for s: float in SIDES:
		var x:=-5.13+1.616*s
		_box(n,walnut,x,.392,23.91,.914,.781,1.433)
		_box(n,dark,x,.097,23.91,.946,.137,1.466)
		for k in 3:
			_box(n,edge,x,.227+k*.192,24.639,.832,.17,.045)
			_box(n,brass,x,.243+k*.192,24.679,.234,.035,.036)
	_box(n,leather,-5.123,.864,24.104,1.731,.022,.845)
	_papers(n,-5.02,.884,24.,163.)
	_box(n,black,-3.539,.93,23.838,.532,.154,.311)
	for i in 3:
		_box(n,zinc,-3.623+i*.103,1.01,23.825,.06,.047,.192)
	_chair(n,Vector3(-5.105,.017,25.28),177.)
	Kit.cyl(n,.185,.049,Vector3(-6.915,.891,23.622),brass)
	_rod(n,brass,Vector3(-6.915,.914,23.622),Vector3(-6.915,1.343,23.622),.028)
	Kit.cyl(n,.252,.274,Vector3(-6.915,1.43,23.622),teal,16,.64)
	Kit.cyl(n,.211,.023,Vector3(-6.915,1.285,23.622),amber,16)
	Kit.omni(n,Vector3(-6.801,1.21,23.622),Color("#ffc687"),.814,1.72)
	# Files behind the desk, framed star chart, mission emblem.
	var files:=_group(n,"Archives",Vector3(-5.13,0.,28.8),180.)
	_box(files,walnut,0,.562,.438,8.166,1.135,.805)
	_box(files,edge,0,1.151,.438,8.277,.075,.898)
	for side: float in SIDES:
		var x:=side*2.84
		_box(files,dark,x,2.27,.174,2.247,2.258,.064)
		for k in 4:
			_box(files,walnut,x,1.22+.723*k,.447,2.296,.076,.642)
		for s: float in SIDES:
			_box(files,walnut,x+s*1.116,2.296,.433,.069,2.176,.654)
		for j in 3:
			for k in 10:
				var h:=.438+.046*((k*5+j)%4)
				var bx:=x-.882+k*.193
				_box(files,[teal,blue,dark,walnut][(k+j)%4],bx,1.261+h*.5+.723*j,.45,.166,h,.465)
				_box(files,paper,bx,1.42+.723*j,.688,.122,.084,.018)
	_box(files,blue,0,2.58,.141,2.84,2.526,.099)
	Kit.torus(files,.834,.882,Vector3(0,2.78,.253),brass,Vector3(90,0,0))
	Kit.torus(files,.734,.757,Vector3(0,2.78,.254),zinc,Vector3(90,0,0))
	_text(files,"SGC",Vector3(0,2.828,.307),.516)
	_text(files,"COMMANDEMENT",Vector3(0,1.714,.287),.248,Color("#f9d091"),0,true)
	var elevator:=_group(n,"Ascenseur",Vector3(3.74,0.,33.213),180.)
	# Recess the upper landing into the rear wall with the level 28 surround.
	_box(elevator,blue,0.,2.39,-.103,4.46,4.82,.482)
	_box(elevator,dark,0.,4.51,.13,4.48,.32,.69)
	_hatch(elevator,0.,0.,0.,3.816,3.16,"27")
	for side: float in SIDES:
		_box(elevator,steel,side*2.185,1.76,.246,.12,3.5,.38)
		_box(elevator,brass,side*2.185,.68,.448,.12,.18,.036)
		_box(elevator,lamp,side*2.185,1.99,.448,.043,1.35,.036)
	_box(elevator,steel,0.,3.505,.17,4.48,.14,.78)
	_box(elevator,blue,0.,3.96,.232,4.46,.77,.396)
	_legend(elevator,"ASCENSEUR    /    27  ·  28",Vector3(0,3.96,.446),.405)
	_box(n,blue,3.74,.036,31.28,4.17,.039,2.036)
	_text(elevator,"27",Vector3(0.,.064,1.88),1.33,Color("#e6c781"),-90.)
