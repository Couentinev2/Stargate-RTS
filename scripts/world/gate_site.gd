extends RefCounted
## All dimensions are in ring space. The DHD and the local architecture share
## the existing no-build clearing, without changing pathfinding or gate triggers.
const StaticDetail := preload("res://scripts/world/static_detail.gd")
const Offworld := preload("res://scripts/world/offworld.gd")
const DHD := Vector3(5.6,0,9.5)
const SLOPE := 1.26 / 4.2

static func elevation(p: Vector3) -> float:
	if p.z > 5.8 or p.z < -2.5 or absf(p.x) > 5.75:
		return 0.0
	var run := clampf((5.75-p.z)*SLOPE,0.,1.26)
	var stairs := run * (1.-smoothstep(2.64,3.17,absf(p.x)))
	var shoulders := 1.26 * (1.-smoothstep(1.3,2.45,p.z)) * (1.-smoothstep(4.5,5.75,absf(p.x)))
	return maxf(stairs,shoulders) * smoothstep(-2.5,-1.65,p.z)

static func build(parent: Node3D, zone: PlanetZone, dome: StandardMaterial3D, keys: StandardMaterial3D) -> void:
	var id := zone.id
	var data: Array = Offworld.LANDS[id]
	var n := Node3D.new()
	n.name = "Threshold"
	parent.add_child(n)
	var stone := Kit.tmat("landing_"+id,data[1],Color(data[4]),.28,.04,.86)
	var dark := Kit.tmat("basalt_"+id,"rock_grey",Color(data[2]).darkened(.34),.28,.12)
	var slab := Kit.tmat("slab_"+id,"concrete_wall",Color(data[2]).lightened(.17),.21,.11)
	var brass := Kit.mat("rim_"+id,Color(data[3]),.39,.47)
	var luminous := id in ["tollana","heliopolis","nox","tollan"]
	var fire := Kit.mat("lamps_"+id,Color(data[3]),.23,.32,Color(data[3]),1.9 if luminous else .22)
	# Layered plinth with inclined returns and matching stair nosings.
	Kit.pyramid(n,11.9,.84,4.96,Vector3(0,.24,-.04),dark,.89)
	Kit.box(n,Vector3(10.78,.12,4.3),Vector3(0,.68,-.04),brass)
	Kit.pyramid(n,10.7,.45,4.26,Vector3(0,.95,-.04),stone,.91)
	for x in range(-3,4):
		Kit.box(n,Vector3(1.43,.16,3.7),Vector3(x * 1.45,1.18,-.26),slab)
	for i in 7:
		var z := 5.42 - i * .6
		var h := .18 * (i+1)
		Kit.box(n,Vector3(5.42,h+.1,.65),Vector3(0,h*.5-.05,z),stone)
		Kit.box(n,Vector3(5.48,.045,.62),Vector3(0,h-.011,z+.037),slab)
		for side in [-1.,1.]:
			Kit.box(n,Vector3(.084,.011,.566),Vector3(side*2.47,h+.016,z+.04),brass)
	# At RTS distance the two illuminated rails draw the eye to the horizon.
	for s: float in [-1.,1.]:
		var pitch := Vector3(rad_to_deg(atan(SLOPE)),0,0)
		Kit.box(n,Vector3(.49,.54,4.7),Vector3(2.96*s,.57,3.60),dark,pitch)
		Kit.box(n,Vector3(.53,.105,4.64),Vector3(2.96*s,.88,3.68),slab,pitch)
		Kit.box(n,Vector3(.12,.02,4.52),Vector3(2.96*s,.946,3.693),brass,pitch)
		for k in 5:
			Kit.box(n,Vector3(.27,.023,.075),Vector3(2.96*s,1.385-.26*k,2.26+.864*k),fire,pitch)
		var foot := Vector3(s*4.24,0,0)
		Kit.pyramid(n,2.02,1.63,3.23,foot + Vector3(0,1.926,-.11),stone,.68)
		Kit.box(n,Vector3(1.56,.134,2.34),foot+Vector3(0,2.74,-.11),brass)
		Kit.pyramid(n,1.7,.35,2.48,foot+Vector3(0,2.96,-.11),slab,.80)
		Kit.box(n,Vector3(.82,1.47,.095),foot+Vector3(0,1.95,1.293),dark,Vector3(-17,0,0))
		for step in 3:
			for f: float in [-1.,1.]:
				Kit.box(n,Vector3(.388,.084,.087),foot+Vector3(f*.156,1.60+step*.36,1.468-step*.113),fire,Vector3(-17,0,f*32))
		for i in 4:
			Kit.box(n,Vector3(.087,.48,.05),foot+Vector3(s*(.82-i*.20),.34,2.38),brass,Vector3(-17,0,0))
	_surroundings(n,id,stone,dark,slab,brass,fire)
	StaticDetail.batch(n)
	_dial(parent,dome,keys,stone,dark,brass)

static func _dial(parent: Node3D, dome: StandardMaterial3D, keys: StandardMaterial3D, plinth: Material, base: Material, inlay: Material) -> void:
	var d := Node3D.new()
	d.name = "DHD"
	d.position = DHD
	d.rotation_degrees.y = 14.
	parent.add_child(d)
	var cast := Kit.tmat("dial_steel","metal_plates",Color("#708192"),.7,.56,.48)
	var lip := Kit.mat("dial_lip",Color("#b4a78d"),.32,.6)
	var gap := Kit.mat("dial_inset",Color("#171924"),.61,.28)
	var mark := Kit.mat("dial_constellations",Color("#e8daa4"),.35,.23,Color("#ffc673"),.24)
	Kit.cyl(d,1.8,.19,Vector3(0,.016,0),plinth,12,.89)
	Kit.torus(d,1.36,1.445,Vector3(0,.09,0),inlay)
	Kit.cyl(d,.78,.21,Vector3(0,.19,0),base,12,.84)
	Kit.cyl(d,.654,.96,Vector3(0,.745,0),cast,12,.68)
	for k in 12:
		var a := TAU * k/12.
		Kit.box(d,Vector3(.12,.89,.14),Vector3(sin(a)*.55,.694,cos(a)*.55),lip,Vector3(-13.,rad_to_deg(a),0))
	var face := Node3D.new()
	face.position = Vector3(0,1.37,0)
	face.rotation_degrees.x = 24.
	d.add_child(face)
	Kit.cyl(face,.62,.41,Vector3(0,-.213,0),cast,38,1.96)
	Kit.cyl(face,1.245,.145,Vector3.ZERO,gap,38)
	Kit.torus(face,1.12,1.255,Vector3(0,.074,0),cast,Vector3.ZERO,76)
	for radius: float in [.435,.763,1.11]:
		Kit.torus(face,radius-.016,radius+.016,Vector3(0,.117,0),lip,Vector3.ZERO,76)
	# Two staggered rings of nineteen radial keys, each with an engraved constellation.
	for k in 38:
		var inner := k < 19
		var a := TAU * (float(k % 19) + (.5 if inner else 0.)) / 19.
		var radius := .598 if inner else .932
		var axis := Vector3(sin(a),0,cos(a))
		var tangent := Vector3(axis.z,0,-axis.x)
		var width := .16 if inner else .26
		var centre := axis*radius + Vector3.UP*.103
		Kit.box(face,Vector3(width,.073,.284),centre,keys,Vector3(0,rad_to_deg(a),0))
		var prev := centre + Vector3.UP*.04 - axis*.091 + tangent*width*.28
		for j in 3:
			var v := sin(float(11*k + j*4 + 1))
			var nxt := centre + Vector3.UP*.04 + axis*(.061*j-.03) + tangent*width*.308*v
			var line := nxt-prev
			Kit.box(face,Vector3(.015,.008,line.length()+.006),(nxt+prev)*.5,mark,Vector3(0,rad_to_deg(atan2(line.x,line.z)),0))
			prev = nxt
	Kit.cyl(face,.397,.12,Vector3(0,.117,0),cast,38,.86)
	Kit.torus(face,.309,.371,Vector3(0,.175,0),lip)
	Kit.sphere(face,.322,Vector3(0,.166,0),dome,Vector3(1,.72,1))
	StaticDetail.flatten(d)
	StaticDetail.batch(d)

static func _surroundings(n: Node3D, id: String, stone: Material, dark: Material, slab: Material, metal: Material, fire: Material) -> void:
	for s: float in [-1.,1.]:
		var p := Vector3(10.*s,0.,-.3)
		match id:
			"tollana":
				# Two swept porcelain vanes carry the avenue lights.
				var white := Kit.mat("tollana_fin",Color("#e6f2f1"),.29,.18)
				var glass := Kit.mat("tollana_mirror",Color("#215679"),.18,.43)
				Kit.cyl(n,2.04,.38,p+Vector3.UP*.13,slab,12,.85)
				Kit.cyl(n,1.65,.17,p+Vector3.UP*.37,glass,12,.93)
				Kit.cyl(n,1.58,.085,p+Vector3.UP*.461,fire,12,.93)
				for i in 3:
					var root := p + Vector3((i-1.)*.63*s,.44,.32*i-.44)
					var tip := root + Vector3((.75-i*.44)*s,8.2-1.55*i,-1.82)
					var fin := Kit.pyramid(n,.92,root.distance_to(tip),1.51,(root+tip)*.5,white if i!=1 else glass,.18)
					fin.quaternion = Quaternion(Vector3.UP,root.direction_to(tip))
					Kit.box(n,Vector3(.159,root.distance_to(tip)*.92,.119),(root+tip)*.5+Vector3(0,0,.53),fire,Vector3(-18.-i*4.,0,(-5.+i*3.)*s))
				for k in 5:
					Kit.box(n,Vector3(.37,.093,1.9),p+Vector3(-.8*s,.035,3.2+2.5*k),glass)
					Kit.box(n,Vector3(.081,.03,1.75),p+Vector3(-.8*s,.089,3.2+2.5*k),fire)
			"cimmeria":
				var snow := Kit.tmat("northern_ice","snow",Color("#e1f4ff"),.35)
				var rune := Kit.mat("northern_runes",Color("#567d91"),.44,.11,Color("#71d6ff"),1.06)
				PropLib.instance(n,"boulder_01",p+Vector3(s*.75,-.2,1.),s,1.68,Color("#b7c7cb"))
				Kit.cyl(n,1.43,4.98,p+Vector3.UP*2.35,stone,6,.68)
				Kit.cyl(n,1.05,.46,p+Vector3.UP*4.92,snow,6,.56)
				for i in 4:
					var q := p+Vector3(0,1.54+i*.89,1.15-i*.073)
					Kit.box(n,Vector3(.096,.79,.09),q,rune,Vector3(-5,0,0))
					for f: float in [-1.,1.]:
						Kit.box(n,Vector3(.49,.088,.095),q+Vector3(.19*f,.094,0),rune,Vector3(-5,0,(-1. if i%2==0 else 1.)*f*42))
				for i in 6:
					var q := p + Vector3(s*sin(3.56*i)*1.35,.09,1.36+i*.86)
					Kit.sphere(n,.7+i*.077,q,snow,Vector3(1.45,.41,.82))
			"heliopolis":
				for i in 2:
					var foot := p+Vector3(1.22*i*s,0,i*8.)
					var h := (6.2 if s > 0 else 3.9) - i*2.41
					Kit.pyramid(n,3.05,.87,3.05,foot+Vector3.UP*.35,dark,.74)
					Kit.pyramid(n,1.94,h,1.94,foot+Vector3.UP*(.72+h*.5),stone,.81)
					for j in int(h/.48):
						Kit.box(n,Vector3(.22+.064*((j*7)%4),.08,.132),foot+Vector3(.22*sin(j*1.8),1.+j*.48,.97-.087*j/h),fire)
					if h > 5.:
						Kit.box(n,Vector3(2.13,.27,2.13),foot+Vector3.UP*(.78+h),metal)
						Kit.torus(n,.794,.953,foot+Vector3.UP*(1.96+h),fire,Vector3(90,0,0))
					else:
						Kit.box(n,Vector3(1.57,1.77,3.),foot+Vector3(-.45*s,.48,2.89),stone,Vector3(-16,31*s,19))
					PropLib.instance(n,"rock_moss_set_01",foot+Vector3(0,-.23,1.2),s*.71,.53,Color("#78a691"))
			"tollan":
				for i in 6:
					var foot := p + Vector3(s*(sin(4.1*i)*1.88+.8),0,1.61*i-1.4)
					var h := .9 + (6.-i)*(.61+.46*sin(1.5*i+1.7*s))
					Kit.cyl(n,1.26,h+.21,foot+Vector3.UP*(h*.5-.1),stone,6,.90)
					Kit.cyl(n,.93,.14,foot+Vector3.UP*(h-.01),dark,6)
				for i in 4:
					var foot := Vector3(s*7.32,0,1.+i*4.7)
					Kit.pyramid(n,1.36,2.4,1.25,foot+Vector3.UP*1.17,dark,.62)
					Kit.box(n,Vector3(.94,.22,.92),foot+Vector3.UP*2.39,fire)
					Kit.pyramid(n,1.13,.46,1.1,foot+Vector3.UP*2.72,stone,.5)
				Kit.omni(n,p+Vector3(0,2.,4.),Color("#ff651d"),2.28,8.5)
			"abydos","heruur":
				# Eroded winged sun relief on the two shoulders of the staircase.
				var crest := Vector3(s*4.1,.93,2.119)
				Kit.cyl(n,.193,.105,crest,metal,16,1.,Vector3(90,0,0))
				for f: float in [-1.,1.]:
					for k in 5:
						Kit.box(n,Vector3(.107,.14+.04*k,.11),crest+Vector3(f*(.27+.138*k),.02*k,0),metal,Vector3(-12,0,f*-17))
