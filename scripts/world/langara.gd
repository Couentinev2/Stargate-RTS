extends RefCounted
## Kelowna. A passenger terminal and a copper generating plant stand on
## opposite shores. The long southern route grants access to the richest seam.
const Batch := preload("res://scripts/world/static_detail.gd")
const SIDES := [-1.,1.]
const HOUSES := [Vector2(-20,-9),Vector2(20,-9),Vector2(-28,4),Vector2(-15,10),Vector2(18,10)]

static func layout(z: PlanetZone, ctx: Dictionary) -> void:
	z.gate_pos=Vector3(0,0,-68)
	z.water_level=-2.1
	z.poi={"fob":Vector3(24,0,-42),"lake":Vector3(0,0,18),
		"village":Vector3(-72,0,24),"beacon":Vector3(74,0,44),
		"naq1":Vector3(-32,0,-36),"naq2":Vector3(2,0,96)}
	# Grade only the travelled areas, keeping the lake basin and upland slopes.
	for shelf: Array in [[0,-66,28,3],[-32,-36,19,3],[24,-42,25,3],
			[-49,-6,18,3],[-74,15,41,3],[-111,5,23,3],
			[56,-7,23,2],[74,32,35,2],[-50,56,20,2.4],[47,64,19,2],
			[-21,76,19,2],[16,77,20,2],[2,96,26,2],
			[-91,-85,15,7],[82,-85,26,6],[0,18,22,-6]]:
		ZoneGen._flat(z,shelf[0],shelf[1],shelf[2],shelf[3],13.)
	var plaza:=Vector3(0,0,-47)
	var roads: Array=ctx.roads
	ZoneGen._route(roads,[z.gate_pos,plaza],3.8)
	# Turn south beyond the tram buffers, entering the forecourt between the
	# residential blocks. The eastern highway skirts the planned outpost.
	ZoneGen._route(roads,[plaza,Vector3(-20,0,-30),Vector3(-41,0,-14),
			Vector3(-41,0,22),Vector3(-44,0,24),z.poi.village,Vector3(-90,0,24)],2.65)
	ZoneGen._route(roads,[plaza,Vector3(18,0,-29),Vector3(40,0,-13),Vector3(55,0,-9),
			Vector3(49,0,26),Vector3(54,0,44),z.poi.beacon],2.85)
	ZoneGen._route(roads,[z.poi.village,Vector3(-66,0,49),Vector3(-24,0,78),
			Vector3(2,0,81),Vector3(43,0,66),Vector3(54,0,44)],2.25)
	ZoneGen._route(roads,[Vector3(2,0,81),Vector3(2,0,86)],1.7)

static func populate(z: PlanetZone, ctx: Dictionary) -> void:
	var town:=z.snap(z.poi.village)
	var mill:=z.snap(z.poi.beacon)
	z.set_nobuild_disc(town,35.)
	z.set_nobuild_disc(mill,28.)
	z.set_solid_rect(town+Vector3(0,0,-12),26.,10.)
	z.set_solid_rect(town+Vector3(-16,0,-21),76.,4.)
	z.set_nobuild_disc(town+Vector3(-45,0,-21),12.)
	for home: Vector2 in HOUSES:
		z.set_solid_rect(town+Vector3(home.x,0,home.y),9.,7.)
	z.set_solid_rect(mill+Vector3(0,0,-14),30.,18.)
	for s: float in SIDES:
		z.set_solid_rect(z.gate_pos+Vector3(10*s,0,1),3.,3.)
		z.set_solid_rect(town+Vector3(10*s,0,-5),1.,1.)
		z.set_solid_rect(mill+Vector3(8*s,0,5),1.,1.)
	for i in 2:
		var deposit: Vector3=z.poi.naq1 if i==0 else z.poi.naq2
		ZoneGen.scatter(z,ctx,"naquadah","crystal",deposit,5.7,5+i,330.+i*150.)
	ZoneGen.scatter(z,ctx,"supplies","cache",Vector3(56,0,-32),6.,5,160.)
	ZoneGen.scatter(z,ctx,"materials","rock_grey",Vector3(-70,0,70),7.,7,280.)
	# Broken belts of timber outside the road loop. Leave the expansion pads free.
	var rng: RandomNumberGenerator=ctx.rng
	for k in 78:
		var p:=Vector3(rng.randf_range(-136,136),0,rng.randf_range(-136,136))
		if p.distance_to(z.gate_pos)<36. or p.distance_to(z.poi.fob)<35. or p.distance_to(z.poi.naq1)<24. or p.distance_to(z.poi.naq2)<26.:
			continue
		if ZoneGen._road_dist(ctx,p.x,p.z)>11.:
			ZoneGen.scatter(z,ctx,"materials","pine",p,8.5,7,85.)
	if not GameState.headless:
		new()._assemble(z,town,mill)
		Decor.scatter_props(z,ctx,"forest")

var stone:=Kit.tmat("kla_sand","concrete_wall",Color("#e6cca7"),.22,.03,.78)
var tile:=Kit.tmat("kla_street","concrete_floor",Color("#9e9e93"),.29,.03,.72)
var roof:=Kit.tmat("kla_zinc","corrugated",Color("#2b6768"),.19,.29,.72)
var coal:=Kit.mat("kla_slate",Color("#233141"),.47,.42)
var iron:=Kit.mat("kla_steel",Color("#566166"),.38,.45)
var copper:=Kit.mat("kla_copper",Color("#c4693c"),.34,.57)
var brass:=Kit.mat("kla_brass",Color("#ecc074"),.39,.45)
var blue:=Kit.mat("kla_blue",Color("#1b5368"),.17,.24,Color("#3691b6"),.17)
var lamp:=Kit.mat("kla_light",Color("#ffe3a0"),.24,.09,Color("#ffd07d"),1.45)
var flux:=Kit.mat("kla_flux",Color("#a3f9ff"),.18,.19,Color("#4de9fa"),2.3)
var red:=Kit.mat("kla_rail",Color("#923529"),.38,.32)

func _group(parent: Node3D,at: Vector3,tag:String) -> Node3D:
	var root:=Node3D.new()
	parent.add_child(root)
	root.name=tag
	root.position=at
	return root

func _block(n:Node3D,m:Material,x:float,y:float,d:float,w:float,h:float,l:float,tilt:=0.) -> void:
	Kit.box(n,Vector3(w,h,l),Vector3(x,y,d),m,Vector3(0,0,tilt))

func _assemble(z:PlanetZone,town:Vector3,mill:Vector3) -> void:
	flux=flux.duplicate()
	z.decor.set_meta("kelowna_lights",flux)
	var terminal:=_group(z.decor,town,"GareKelowna")
	var power:=_group(z.decor,mill,"Centrale")
	var gate:=_group(z.decor,z.gate_pos,"PorteLangara")
	_station(terminal)
	for i in HOUSES.size():
		var v:Vector2=HOUSES[i]
		_residence(_group(terminal,Vector3(v.x,0,v.y),"Maison"),i)
	_generator(power)
	for s: float in SIDES:
		_pylon(gate,10*s,1.,6.)
		_pylon(terminal,10*s,-5.,3.3)
		_pylon(power,8*s,5.,3.3)
	for n:Node3D in [gate,terminal,power]:
		Batch.flatten(n)
		Batch.batch(n)
	_rail(z,town)
	set_power(z,GameState.flags.has("langara_power"))

static func set_power(zone: PlanetZone, enabled: bool) -> void:
	if not zone.decor.has_meta("kelowna_lights"): return
	var coil: StandardMaterial3D=zone.decor.get_meta("kelowna_lights")
	coil.albedo_color=Color("#a3f9ff") if enabled else Color("#573b31")
	coil.emission=Color("#4de9fa") if enabled else Color("#f06321")
	coil.emission_energy_multiplier=2.3 if enabled else .22
	for light in zone.decor.get_node("Centrale").find_children("*","OmniLight3D",true,false):
		light.visible=enabled

func _pylon(n:Node3D,x:float,d:float,h:float) -> void:
	var r:=h*.18
	_block(n,coal,x,.23,d,r*2.3,.46,r*2.3)
	Kit.pyramid(n,r*1.94,h*.85,r*1.94,Vector3(x,h*.425+.36,d),stone,.58)
	_block(n,coal,x,h*.84,d,r*1.39,.32,r*1.39)
	_block(n,lamp,x,h*.93,d,r,h*.14,r)
	Kit.pyramid(n,r*1.45,.49,r*1.45,Vector3(x,h+.23,d),roof,.18)
	for side:float in SIDES:
		_block(n,brass,x+side*r*.55,h*.73,d+r*.53,.13,h*.78,.27)

func _station(n:Node3D) -> void:
	_block(n,tile,0,-.11,-4.,52.,.28,18.)
	for i in 3:
		_block(n,stone,0,.11+i*.2,-11.,26.-.45*i,.28,13.-.84*i)
	_block(n,stone,0,3.72,-12,24.,6.5,8.)
	# Concourse windows between buttresses, patinated roofs and entrance awnings.
	for s: float in SIDES:
		_block(n,coal,s*8,4.,-7.98,8.,4.9,.17)
		for i in 6:
			var x:=s*(4.45+i*1.31)
			_block(n,blue,x,3.86,-7.86,1.14,4.36,.13)
			_block(n,lamp,x,5.85,-7.74,.99,.21,.13)
			_block(n,stone,x+s*.61,3.63,-7.55,.23,5.86,.79)
		_block(n,iron,s*8,3.,-7.33,8.31,.13,1.45)
		_block(n,brass,s*8,3.12,-6.59,8.31,.08,.11)
		_block(n,coal,s*8,6.91,-12.,8.4,.38,8.9)
		Kit.pyramid(n,8.25,1.69,8.9,Vector3(s*8,7.88,-12.),roof,.43)
		for i in 3:
			_block(n,brass,s*8,6.58-i*.23,-7.48,8.,.074,.24)
	# Stepped clock tower, with brass hands.
	_block(n,stone,0,5.1,-11.,8.3,9.7,8.)
	_block(n,coal,0,5.22,-6.93,5.9,8.8,.38)
	_block(n,blue,0,3.03,-6.62,4.85,4.69,.28)
	for i in range(-2,3):
		_block(n,brass,i*1.14,3.,-6.42,.095,4.58,.12)
	for s:float in SIDES:
		for i in 3:
			var h:=10.3+i*.85
			_block(n,stone,s*(3.97-i*.39),h*.5,-7.,.47,h,1.08)
			_block(n,brass,s*(3.97-i*.39),h-.24,-7.,.58,.25,1.24)
		_block(n,brass,s*2.45,8.,-6.68,.12,6.1,.23)
	for i in 3:
		_block(n,stone,0,10.47+i*.87,-11.,6.05-i*1.18,1.18,6.2-i*1.12)
		_block(n,roof,0,10.94+i*.87,-11.,6.25-i*1.18,.24,6.43-i*1.12)
	_block(n,brass,0,14.43,-11.,.2,3.46,.2)
	_block(n,lamp,0,16.18,-11.,.31,.31,.31)
	var face:=Vector3(0,8.13,-6.54)
	Kit.cyl(n,1.99,.3,face,brass,32,1.,Vector3(90,0,0))
	Kit.cyl(n,1.79,.32,face+Vector3.BACK*.05,lamp,32,1.,Vector3(90,0,0))
	for i in 12:
		var angle:=TAU*i/12.
		_block(n,coal,sin(angle)*1.52,8.13+cos(angle)*1.52,-6.25,.092,.32,.12,-30.*i)
	_block(n,coal,.54,8.42,-6.18,.13,1.37,.12,-61.)
	_block(n,coal,-.42,8.37,-6.17,.17,1.09,.12,60.)
	_block(n,roof,0,4.7,-5.85,6.94,.29,2.45)
	_block(n,brass,0,4.68,-4.54,7.05,.13,.19)
	Kit.omni(n,Vector3(0,4.37,-5.49),Color("#ffd789"),2.5,6.)

func _residence(n:Node3D,i:int) -> void:
	var levels:=2+(i%3)
	var paint:=roof if i in [1,2,4] else copper
	_block(n,tile,0,.09,0,10.,.32,8.)
	_block(n,stone,0,.31+levels*1.22,0,8.9,levels*2.44,6.79)
	for row in levels:
		var y:=1.56+row*2.44
		for side:float in SIDES:
			for col in 5:
				var x:=1.57*(col-2)
				var glow:bool=(col*13+row*17+i*11)%7<2
				_block(n,lamp if glow else blue,x,y,3.42*side,1.17,1.49,.09)
			_block(n,blue,side*4.45,y,0,.117,1.52,4.76)
		_block(n,paint,0,y+.92,0,9.13,.17,7.02)
	var high:=levels*2.44+.48
	_block(n,coal,0,high,0,9.52,.34,7.32)
	Kit.pyramid(n,9.47,1.74,7.25,Vector3(0,high+1.,0),paint,.51)
	_block(n,stone,2.2,high+1.6,-.9,.92,2.95,1.14)
	_block(n,coal,2.2,high+3.1,-.9,1.12,.35,1.28)
	_block(n,coal,0,1.33,3.51,1.65,2.27,.18)
	_block(n,paint,0,2.76,3.79,3.28,.18,1.3)

func _generator(n:Node3D) -> void:
	_block(n,tile,0,-.15,-11.,36.,.44,30.)
	for i in 3:
		_block(n,iron if i==2 else stone,0,.27+i*.39,-14.,31.-i,.49,20.-i)
	# Two generator galleries flank a round coupler with glowing induction coils.
	for s: float in SIDES:
		var x:=s*10.
		_block(n,stone,x,4.32,-14.,8.83,6.1,16.)
		_block(n,coal,x,4.5,-5.93,7.98,4.75,.21)
		for i in 5:
			var at:=x-3.2+i*1.6
			_block(n,blue,at,4.58,-5.78,1.42,4.22,.19)
			_block(n,flux,at,6.26,-5.65,1.16,.17,.12)
		_block(n,iron,x,7.59,-14.,9.35,.56,16.25)
		for i in 4:
			var depth:=-7.8-4*i
			_block(n,blue,x,8.41,depth,8.66,1.16,2.9)
			_block(n,copper,x,8.83,depth,9.1,.35,3.76)
			_block(n,stone,s*14.48,4.35,depth,.4,6.2,.7)
		var stack:=Vector3(x,0,-19.)
		Kit.cyl(n,2.46,13.,stack+Vector3.UP*13.,coal,16,.58)
		for j in 7:
			var radius:=2.25-.13*j
			Kit.cyl(n,radius+.19,.51,stack+Vector3.UP*(9.95+j*1.5),copper,16)
		Kit.cyl(n,1.47,.24,stack+Vector3.UP*19.35,lamp,16)
		Kit.cyl(n,1.77,.57,stack+Vector3.UP*19.74,iron,16)
		Kit.cyl(n,1.32,.16,stack+Vector3.UP*20.07,coal,16)
		for i in 2:
			var z:=-9.-i*3.1
			Kit.cyl(n,.79,8.,Vector3(s*7.,10.,z),copper,16,1.,Vector3(0,0,90))
			Kit.cyl(n,.79,2.,Vector3(s*11.,9.,z),copper,16)
			Kit.sphere(n,.795,Vector3(s*11.,10.,z),copper)
			for dx in [5.6,8.,10.33]:
				Kit.cyl(n,.882,.23,Vector3(s*dx,10.,z),brass,16,1.,Vector3(0,0,90))
	var core:=Vector3(0,0,-12.5)
	Kit.cyl(n,5.78,2.,core+Vector3.UP*2.,iron,18)
	Kit.cyl(n,4.65,11.,core+Vector3.UP*8.,coal,20)
	for i in 5:
		var p:=core+Vector3.UP*(4.+i*1.89)
		Kit.cyl(n,4.91,.57,p,copper,24)
		Kit.cyl(n,4.72,.38,p+Vector3.UP*.51,flux,24)
	for i in 12:
		var angle:=TAU*i/12.
		var offset:=Vector3(sin(angle),0,cos(angle))*5.03
		Kit.cyl(n,.23,10.4,core+offset+Vector3.UP*8.,brass,8)
	Kit.cyl(n,5.4,.72,core+Vector3.UP*13.49,copper,24)
	Kit.cyl(n,4.85,2.1,core+Vector3.UP*14.87,roof,24,.65)
	Kit.cyl(n,3.21,.37,core+Vector3.UP*15.99,brass,24)
	Kit.sphere(n,2.6,core+Vector3.UP*16.,flux,Vector3(1,.57,1))
	Kit.omni(n,Vector3(0,5.,-6.7),Color("#68f7ff"),4.,8.)
	# Survey target inset into the pavement, flush with the walkable surface.
	for i in 3:
		Kit.cyl(n,3.95-i*.62,.045,Vector3.UP*(.093+i*.039),[brass,coal,tile][i],24)
	for i in 8:
		var a:=TAU*i/8.
		var p:=Vector3(sin(a)*3.,.168,cos(a)*3.)
		Kit.box(n,Vector3(.44,.032,.18),p,flux,Vector3(0,-45.*i,0))

class Shuttle:
	extends Node3D
	var time:=.0
	func _process(dt: float) -> void:
		if not GameState.flags.has("langara_power"): return
		if not is_visible_in_tree() or (GameState.world!=null and (GameState.world.paused or GameState.world.user_paused)):
			return
		time=fmod(time+dt,28.)
		var phase:=fmod(time,14.)
		var u:=smoothstep(1.,12.,phase)
		position.x=lerpf(-43.,11.,u if time<14. else 1.-u)

func _rail(z: PlanetZone,town:Vector3) -> void:
	var rail:=_group(z.decor,town+Vector3(0,0,-21.),"Tram")
	_block(rail,tile,-16,.035,0,76.,.22,3.84)
	for i in 76:
		_block(rail,coal,i-53.5,.21,0,.27,.17,2.77)
	for s: float in SIDES:
		_block(rail,iron,-16,.36,.82*s,76.,.18,.18)
		_block(rail,brass,-16,.45,.82*s,76.,.06,.15)
		_block(rail,red,-16+37.*s,.85,0,.62,1.54,3.32)
	for i in 8:
		var x:float=-52.+10.*i
		_block(rail,coal,x,3.12,-1.88,.24,6.35,.23)
		_block(rail,iron,x,6.21,-.74,.23,.21,2.78)
		_block(rail,lamp,x,6.03,.24,.34,.15,.73)
	_block(rail,coal,-16,6.,0,72.,.07,.07)
	Batch.batch(rail)
	var train:=Shuttle.new()
	rail.add_child(train)
	for s:float in SIDES:
		var x:=s*4.04
		_block(train,coal,x,1.09,0,7.72,.87,2.49)
		_block(train,red,x,2.64,0.,7.83,2.51,2.88)
		_block(train,brass,x,2.22,0.,7.89,.19,2.94)
		_block(train,iron,x,3.99,0.,7.79,.27,3.01)
		Kit.pyramid(train,7.79,.58,3.,Vector3(x,4.39,0),roof,.82)
		_block(train,blue,s*7.99,3.06,0,.11,1.07,2.49)
		for side:float in SIDES:
			_block(train,lamp,s*7.99,1.83,.97*side,.12,.36,.37)
			for i in 5:
				_block(train,lamp if i%3==1 else blue,x+1.48*(i-2),3.06,side*1.47,1.26,1.11,.09)
			for dx:float in [-2.54,2.54]:
				Kit.cyl(train,.49,.37,Vector3(x+dx,.9,1.09*side),iron,12,1.,Vector3(90,0,0))
	Batch.batch(train)
