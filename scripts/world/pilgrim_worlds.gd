extends RefCounted
## Two halves of a journey. Distances below are metres, using the same grid
## for road paint, levelling, real collisions and the tactical objectives.
const Details := preload("res://scripts/world/static_detail.gd")
const PEAKS := [[-81,0,16],[-69,-73,22],[33,-100,26],[68,-84,18],[90,-12,24],[84,47,21],[30,94,16],[-92,86,24]]
const COTTAGES := [[-74,-4,-20],[-58,-7,6],[-44,0,24],[-77,12,-69],[-47,24,121]]
const PATCHES := [[-44,-21],[-27,9],[-68,34],[18,-61],[36,-49],[37,34],[-7,50]]
const REEDS := [[-15,-56],[12,-60],[48,13],[71,18],[36,38],[-63,12],[-51,6],[-67,28],[32,31],[32,5],[-33,22],[11,58]]

static func _p(x:float,d:float)->Vector3:
	return Vector3(x,0.,d)

static func layout(z:PlanetZone,ctx:Dictionary)->void:
	var kheb:=z.id=="kheb"
	z.water_level=-1.4
	z.gate_pos=_p(0,-52 if kheb else -64)
	var fork:=z.gate_pos+_p(0,18)
	var lanes:Array=ctx.roads
	if kheb:
		z.poi={"village":_p(57,19),"beacon":_p(-54,20),"fob":_p(29,-35),"lake":_p(0,24),"naq1":_p(69,-42),"naq2":_p(-49,74)}
		# Sacred basin, with two traversable banks around the water.
		ZoneGen._flat(z,0,24,23,-5.,13.)
		for m:Array in PEAKS:
			ZoneGen._flat(z,m[0],m[1],4.,m[2],21.)
		# Pass west of the temple then turn onto the stone path through its arch.
		var meadow:=_p(22,-21)
		var landing:=_p(48,36)
		ZoneGen._route(lanes,[z.gate_pos,fork,meadow,_p(42,-8),_p(41,21),landing],2.7)
		ZoneGen._route(lanes,[landing,_p(57,34),z.poi.village],2.15)
		ZoneGen._route(lanes,[landing,_p(43,50),_p(9,68),_p(-38,73)],2.35)
		# The western strand loops past the lantern before rejoining the ore route.
		ZoneGen._route(lanes,[fork,_p(-25,-13),_p(-44,-5),_p(-43,21),_p(-48,30),_p(-41,46),_p(-46,63)],2.15)
		ZoneGen._route(lanes,[_p(-48,30),_p(-54,28),z.poi.beacon],1.65)
		ZoneGen._route(lanes,[meadow,_p(41,-26),_p(59,-38)],2.25)
	else:
		z.poi={"village":_p(-60,10),"beacon":_p(61,12),"fob":_p(-28,-42),"lake":_p(66,71),"naq1":_p(-35,69),"naq2":_p(71,-48)}
		for m:Array in [[-90,-70],[-17,-100],[92,-12],[-70,90],[98,94]]:
			ZoneGen._flat(z,m[0],m[1],6.,14.,22.)
		# Enter between the two eastern cottages. The well and stall stay on
		# the north side of the high street and the mill on the west of the exit.
		var junction:=_p(-33,11)
		ZoneGen._route(lanes,[z.gate_pos,fork,_p(-16,-26),_p(-33,-6),junction,_p(-46,11),z.poi.village],2.55)
		ZoneGen._route(lanes,[z.poi.village,_p(-57,17),_p(-56,30),_p(-43,44),_p(-38,58)],2.35)
		# Bend away from the crater rims on both approaches to the meteorite.
		var crossroads:=_p(30,-6)
		var rim:=_p(50,15)
		ZoneGen._route(lanes,[fork,_p(7,-23),_p(22,-7),crossroads,_p(46,9),rim,z.poi.beacon],2.5)
		ZoneGen._route(lanes,[crossroads,_p(59,-23),_p(66,-38)],1.7)
		ZoneGen._route(lanes,[junction,_p(-14,24),_p(13,16),_p(36,24),_p(46,23),rim],1.9)
		ZoneGen._route(lanes,[fork,_p(-17,-43)],1.8)
	# Shallow ramps keep both routes above the water line. Never place
	# crystals right in the approach from the gate.
	for path:Array in lanes:
		var a:Vector3=path[0]
		var b:Vector3=path[1]
		var count:=ceili(a.distance_to(b)/11.)
		for i in count:
			var p:=a.lerp(b,float(i)/count)
			ZoneGen._flat(z,p.x,p.z,6.5,1.7,9.)
	for id:String in ["fob","village","beacon","naq1","naq2"]:
		var p:Vector3=z.poi[id]
		ZoneGen._flat(z,p.x,p.z,24. if id=="village" else 16.,1.7,10.)
	ZoneGen._flat(z,0,z.gate_pos.z,22.,1.7,10.)
	if not kheb:
		for crater:Array in [[61,3,8],[19,-22,4],[10,1,6],[40,14,3]]:
			ZoneGen._flat(z,crater[0],crater[1],crater[2],3.,6.)
			ZoneGen._flat(z,crater[0],crater[1],crater[2]*.44,-.55,crater[2]*.8)

static func populate(z:PlanetZone,ctx:Dictionary)->void:
	var rng:RandomNumberGenerator=ctx.rng
	z.set_nobuild_disc(z.poi.village,23.)
	z.set_nobuild_disc(z.poi.beacon,14.)
	if z.id=="kheb":
		# Rock pinnacles fill the inaccessible plateaux above the scarp.
		for peak:Array in PEAKS:
			z.set_solid_rect(_p(peak[0],peak[1]),17.,17.)
		z.set_solid_rect(_p(57,7),14.,13.)
		z.set_solid_rect(_p(-54,14),3.8,3.8)
		for s:float in [-1.,1.]:
			z.set_solid_rect(_p(57+5.*s,24),1.,1.)
		for site:Array in REEDS:
			z.set_nobuild_disc(_p(site[0],site[1]),2.2)
	else:
		for h:Array in COTTAGES:
			z.set_solid_rect(_p(h[0],h[1]),8.,8.)
		z.set_solid_rect(_p(-66,23),5.,5.)
		z.set_solid_rect(_p(-68,4),4.,4.)
		z.set_solid_rect(_p(-53,3),6.,3.)
		z.set_solid_rect(_p(61,3),7.,7.)
		for patch:Array in PATCHES:
			z.set_nobuild_disc(_p(patch[0],patch[1]),10.)
	for id:String in ["naq1","naq2"]:
		ZoneGen.scatter(z,ctx,"naquadah","crystal",z.poi[id],5.,5,340.)
	for i in 57:
		var p:=_p(rng.randf_range(-116,116),rng.randf_range(-116,116))
		if ZoneGen._road_dist(ctx,p.x,p.z)<12. or p.distance_to(z.gate_pos)<31. or p.distance_to(z.poi.fob)<24.:
			continue
		if p.distance_to(z.poi.naq1)<24. or p.distance_to(z.poi.naq2)<24.:
			continue
		ZoneGen.scatter(z,ctx,"materials","pine" if z.id=="kheb" or i%6 else "rock_grey",p,8.,rng.randi_range(5,10),85.)
	if not GameState.headless:
		Decor.scatter_props(z,ctx,"forest")
		new()._landmarks(z,ctx)

# All geometry below is cosmetic. Keep its random stream separate from deposits.
var timber:=Kit.mat("pil_wood",Color("75412b"))
var beam:=Kit.mat("pil_beam",Color("351f19"))
var straw:=Kit.tmat("pil_thatch","canvas",Color("cf9344"),.75)
var daub:=Kit.tmat("pil_plaster","sandstone",Color("ffe2ad"),.42)
var slate:=Kit.tmat("pil_stone","rock_grey",Color("abadb4"),.39)
var ash:=Kit.tmat("pil_ash","volcanic_rock",Color("89796d"),.27)
var lacquer:=Kit.mat("pil_lacquer",Color("aa3424"),.43)
var jade:=Kit.tmat("pil_jade","temple_tiles",Color("2f685d"),.33,.21)
var bronze:=Kit.mat("pil_trim",Color("ddab51"),.35,.61)
var lamp:=Kit.mat("pil_lamp",Color("ffde94"),.3,0.,Color("ffb24c"),2.3)
var light:=Kit.mat("pil_white",Color("fffefa"),.12,0.,Color("66fff0"),4.1)
var sparks:=Kit.mat("pil_embers",Color("ffb367"),.27,.03,Color("ff6315"),3.6)
var rng:=RandomNumberGenerator.new()
var z:PlanetZone
var root:Node3D

class Wheel extends Node3D:
	func _process(delta:float)->void:
		if is_visible_in_tree():
			rotate_z(-delta*.38)

class Wisp extends Node3D:
	var epoch:=0.
	var resting:=0.
	func _process(delta:float)->void:
		if is_visible_in_tree():
			epoch+=delta
			position.y=resting+sin(epoch*1.6)*.52
			rotate_y(delta*.6)

func _node(parent:Node3D,p:Vector3,yaw:=0.)->Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.position=p
	n.rotation_degrees.y=yaw
	return n

func _rod(n:Node3D,m:Material,a:Vector3,b:Vector3,r:=.07)->void:
	var item:=Kit.cyl(n,r,a.distance_to(b),(a+b)*.5,m,6)
	item.quaternion=Quaternion(Vector3.UP,a.direction_to(b))

func _box(n:Node3D,m:Material,x:float,y:float,d:float,w:float,h:float,l:float,tilt:=Vector3.ZERO)->void:
	Kit.box(n,Vector3(w,h,l),Vector3(x,y,d),m,tilt)

func _house(h:Array)->void:
	var n:=_node(root,z.snap(_p(h[0],h[1])),h[2])
	_box(n,slate,0,.28,0,7.5,.85,6.5)
	_box(n,daub,0,2.,0,7.,3.,6.)
	_box(n,timber,0,1.54,3.07,1.46,2.5,.18)
	for i in 3:
		_box(n,slate,0,.14+i*.19,3.98-i*.36,2.1,.27,.44)
	for s:float in [-1.,1.]:
		_box(n,beam,0,3.4,3.*s,7.4,.29,.33)
		for x:float in [-3.49,-.94,.94,3.49]:
			_box(n,timber,x,1.98,3.*s,.21,2.9,.22)
		_box(n,beam,s*2.22,2.01,3.08,1.63,1.61,.21)
		_box(n,lamp,s*2.22,2.01,3.2,1.34,1.3,.06)
		_box(n,beam,s*2.22,2.01,3.26,.1,1.42,.08)
		_box(n,beam,s*2.22,2.01,3.26,1.41,.1,.08)
		_box(n,beam,s*2.22,1.19,3.19,1.8,.16,.47)
		# Layered thatch slopes, with a carved ridge and projecting rafters.
		_box(n,timber,0,4.55,s*1.84,8.38,.47,4.56,Vector3(s*33,0,0))
		for k in 4:
			_box(n,straw,0,6.25-k*.61,s*(.52+k*.96),8.55,.31,1.47,Vector3(s*33,0,0))
		for i in 5:
			_box(n,daub,3.39*s,3.66+i*.47,0,.12,.51,5.94-1.06*i)
		_box(n,timber,3.51*s,4.29,0,.19,2.14,.2)
	# Ridge beam, chimney and casks
	_box(n,timber,0,6.63,0,8.85,.31,.4)
	_box(n,slate,2.25,5.91,-1.06,.88,2.61,.94)
	_box(n,beam,2.25,7.19,-1.06,1.08,.29,1.12)
	for i in 2:
		var p:=Vector3(-3.53+i*.79,.64,3.85)
		Kit.cyl(n,.42,1.15,p,timber,10)
		for s:float in [-.38,.38]:
			Kit.cyl(n,.445,.094,p+Vector3.UP*s,beam,10)

func _mill()->void:
	var p:=z.snap(_p(-66,23))
	Kit.cyl(root,2.65,8.6,p+Vector3.UP*4.12,daub,12,.63)
	Kit.cyl(root,2.35,2.85,p+Vector3.UP*9.8,straw,12,.067)
	for y:float in [.36,4.1,8.19]:
		Kit.cyl(root,2.86-y*.11,.35,p+Vector3.UP*y,beam,12)
	var rotor:=Wheel.new()
	rotor.position=p+Vector3(0,7.,3.24)
	z.decor.add_child(rotor)
	Kit.cyl(rotor,.46,2.1,Vector3(0,0,-.56),timber,12,1.,Vector3(90,0,0))
	for i in 4:
		var blade:=_node(rotor,Vector3.ZERO)
		blade.rotation.z=i*PI/2.
		_box(blade,beam,0,3.,0,.17,6.,.19)
		_box(blade,daub,.64,3.76,0,1.15,4.12,.089,Vector3(0,11,0))
		for k in 6:
			_box(blade,timber,.6,1.82+.77*k,.046,1.32,.072,.1,Vector3(0,11,0))
	Details.flatten(rotor)
	Details.batch(rotor)

func _harvest(ctx:Dictionary)->void:
	# Individual rows of cereal heads on the contour of the hills, in two draws.
	var stalks:Array=[]
	var heads:Array=[]
	for field:Array in PATCHES:
		var at:=_p(field[0],field[1])
		var rot:=Basis(Vector3.UP,rng.randf_range(-.46,.46))
		for row in 25:
			for col in 40:
				var p:=z.snap(at+rot*_p((row-12.)*.54+rng.randf_range(-.1,.1),(col-19.5)*.31+rng.randf_range(-.08,.08)))
				if p.y<z.water_level+.28 or ZoneGen._road_dist(ctx,p.x,p.z)<.8:
					continue
				var h:=rng.randf_range(.64,.94)+sin(p.x*.5)*.12
				var tilt:=Basis(Vector3.FORWARD,rng.randf_range(.08,.32))
				stalks.append(Transform3D(tilt.scaled_local(Vector3(.12,h,.12)),p+Vector3.UP*(h*.47)))
				heads.append(Transform3D(tilt.scaled_local(Vector3(.22,.4,.22)),p+tilt.y*h))
		for s:float in [-1.,1.]:
			for i in 6:
				var p:=z.snap(at+rot*_p(s*7.,-6.+i*2.4))
				var q:=z.snap(at+rot*_p(s*7.,-6.+(i+1)*2.4))
				if p.y<z.water_level+.1 or ZoneGen._road_dist(ctx,p.x,p.z)<1.: continue
				_box(root,timber,p.x,p.y+.5,p.z,.16,1.16,.16)
				if i<5 and ZoneGen._road_dist(ctx,q.x,q.z)>1.:
					_rod(root,timber,p+Vector3.UP*.78,q+Vector3.UP*.78,.074)
	Decor._mm(z,Kit.prism_mesh(4,.77),Kit.mat("pil_wheat",Color("bd8c27")),stalks,160.)
	Decor._mm(z,Kit.prism_mesh(4,.36),Kit.mat("pil_ears",Color("ffcd50")),heads,160.)

func _meteor()->void:
	var p:=z.snap(_p(61,3))
	for i in 29:
		var a:=i*2.39996
		var r:=rng.randf_range(1.,4.)
		var q:=z.snap(p+_p(sin(a),cos(a))*r)
		var tilt:=Vector3(rng.randf_range(-20.,18.),i*43.,rng.randf_range(-21.,24.))
		var h:=rng.randf_range(1.55,3.1)*(1.45-r*.18)
		Kit.cyl(root,.95,h,q+Vector3.UP*h*.26,ash,6,.57,tilt)
		Kit.cyl(root,.98,h*.093,q+Vector3.UP*h*.23,sparks,6,.97,tilt)
	Kit.cyl(root,2.14,6.,p+Vector3.UP*2.7,ash,7,.54,Vector3(17,29,-16))
	for i in 7:
		var a:=i*TAU/7.
		var arm:=_node(root,p)
		arm.rotation_degrees=Vector3(17,29,-16)
		_rod(arm,sparks,Vector3(1.88*sin(a),1.,1.88*cos(a)),Vector3(1.14*sin(a),5.42,1.14*cos(a)),.075)
	Kit.omni(root,p+Vector3.UP*3.16,Color("ff6321"),6.9,12.)
	_motes(p+Vector3.UP*2.9,12.,7.,sparks)

func _roof(n:Node3D,r:float,y:float)->void:
	# Curved rows flare up at their corners. The same curve places the
	# exposed rafters and the continuous gold drip edge.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var side:=Basis(Vector3.UP,i*PI*.5)
		for j in 16:
			var angle:float=(j-8.)/8.
			for row in 5:
				var quad:Array[Vector3]=[]
				for off:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
					var t:float=(row+off.y)/5.
					var x:float=angle+off.x*.125
					var radius:=r*(1.-.82*t)
					var h:=y+r*(.32*t*t+.07*t+.14*pow(absf(x),4)*(1.-t))
					quad.append(side*Vector3(radius*x,h,radius))
				for idx:int in [0,1,2,0,2,3]:
					st.add_vertex(quad[idx])
				if row==0:
					_rod(n,bronze,quad[0],quad[1],.105)
				if j==0 or (j%4==0 and row<2):
					_rod(n,bronze if j==0 else beam,quad[0],quad[3],.1 if j==0 else .05)
	st.generate_normals()
	var roof:=MeshInstance3D.new()
	roof.mesh=st.commit()
	jade.cull_mode=BaseMaterial3D.CULL_DISABLED
	roof.material_override=jade
	n.add_child(roof)
	_box(n,beam,0,y+.055,0,r*1.84,.21,r*1.84)
	_box(n,jade,0,y+r*.39,0,r*.37,.18,r*.37)

func _temple()->void:
	var n:=_node(root,z.snap(_p(57,7)))
	_box(n,slate,0,.55,0,13.9,1.47,12.9)
	_box(n,beam,0,1.3,0,14.2,.23,13.1)
	for i in 6:
		_box(n,slate,0,.14+i*.2,8.48-i*.39,6.4,.29,.64)
	for level in 3:
		var r:=7.78-level*1.56
		var y:float=[1.4,7.08,11.73][level]
		var h:float=4.4 if level==0 else 3.2
		var wall:=r*.57
		_box(n,timber,0,y+h*.5,0,wall*2.,h,wall*2.)
		for i in 4:
			var face:=_node(n,Vector3.ZERO,i*90.)
			_box(face,lamp,0,y+h*.6,wall+.04,wall*1.86,h*.56,.12)
			for j in 17:
				_box(face,beam,(j-8)*wall*.121,y+h*.6,wall+.15,.074,h*.58,.074)
			for j in 4:
				_box(face,beam,0,y+h*(.32+.18*j),wall+.14,wall*1.96,.1,.1)
			for j in 4:
				var x:float=wall*1.23*(-1.+j*.5)
				_box(face,lacquer,x,y+.5*h,wall*1.23,.37,h,.37)
				for a:float in [.14,h-.3]:
					_box(face,bronze,x,y+a,wall*1.23,.48,.16,.48)
			_box(face,beam,0,y+h-.12,wall*1.26,r*1.7,.32,.42)
			_box(face,lacquer,0,y+h-.45,wall*1.26,r*1.74,.21,.46)
			if level>0:
				_box(face,timber,0,y,wall*1.41,r*1.69,.29,.95)
				_box(face,lacquer,0,y+.8,wall*1.49,r*1.71,.14,.14)
				for j in 10:
					_box(face,lacquer,(j-5)*r*.17,y+.39,wall*1.49,.11,.86,.11)
		_roof(n,r,y+h)
	_box(n,beam,0,3.05,4.78,2.82,3.43,.42)
	_box(n,lacquer,0,3.,5.,2.47,3.08,.11)
	_box(n,beam,0,3.,5.07,.1,3.1,.09)
	Kit.cyl(n,.24,3.48,Vector3.UP*18.24,bronze,12,.18)
	for j in 7:
		Kit.cyl(n,.74-j*.078,.21,Vector3.UP*(17.14+j*.33),bronze,12,.55)
	Kit.sphere(n,.26,Vector3.UP*20.,light)
	# Pilgrimage arch facing the temple entrance.
	var arch:=_node(root,z.snap(_p(57,24)))
	for s:float in [-1.,1.]:
		Kit.cyl(arch,.38,6.45,Vector3(5.*s,3.15,0),lacquer,12,.79)
		Kit.cyl(arch,.63,1.05,Vector3(5.*s,.47,0),beam)
		Kit.cyl(arch,.45,.27,Vector3(5.*s,1.08,0),bronze)
		_box(arch,beam,6.66*s,6.6,0,2.81,.44,.74,Vector3(0,0,s*12.))
		Kit.cyl(arch,.39,.73,Vector3(4.07*s,4.31,0),lamp,10)
		Kit.cyl(arch,.41,.13,Vector3(4.07*s,3.92,0),bronze,10)
	_box(arch,lacquer,0,4.87,0,12.9,.39,.51)
	_box(arch,lacquer,0,6.04,0,13.72,.46,.67)
	_box(arch,beam,0,6.37,0,11.,.36,.83)
	_box(arch,bronze,0,5.59,0,1.7,1.63,.68)
	_box(arch,beam,0,5.59,.06,1.37,1.36,.69)
	Kit.torus(arch,.34,.447,Vector3(0,5.59,.42),bronze,Vector3(90,0,0),24)
	for i in 7:
		_box(n,slate,0,.018,9.47+1.67*i,5.,.116,1.52)
	for side:float in [-1.,1.]:
		for d:float in [16.,21.,27.]:
			_lantern(z.snap(_p(57.+side*3.98,d)),.74)
	_motes(z.snap(_p(57,16)),10.,3.8,light)

func _lantern(p:Vector3,scale_factor:float)->void:
	var n:=_node(root,p)
	n.scale=Vector3.ONE*scale_factor
	Kit.pyramid(n,1.91,.56,1.91,Vector3.UP*.27,slate,.63)
	Kit.cyl(n,.41,1.24,Vector3.UP*1.06,slate,8,.77)
	Kit.pyramid(n,1.,.42,1.,Vector3.UP*1.79,slate,1.6)
	_box(n,beam,0,2.,0,1.68,.18,1.68)
	_box(n,lamp,0,2.59,0,1.1,1.,1.1)
	for i in 4:
		var side:=_node(n,Vector3.ZERO,i*90.)
		for x in [-.55,0.]:
			_box(side,timber,x,2.59,.56,.1,1.1,.1)
		_box(side,beam,0,2.79,.56,1.17,.08,.08)
	Kit.pyramid(n,2.16,.74,2.16,Vector3.UP*3.44,jade,.14)
	_box(n,bronze,0,3.08,0,2.21,.096,2.21)
	Kit.sphere(n,.23,Vector3.UP*3.97,bronze)
	if scale_factor>1.:
		Kit.omni(n,Vector3(0,2.6,.88),Color("ffb569"),4.,7.)

func _bamboo()->void:
	var stem:=Kit.mat("pil_reed",Color("769144"))
	var leaf:=Kit.mat("pil_leaf",Color("417639"))
	var boughs:Array=[]
	for t:Array in REEDS:
		for i in 9:
			var p:=z.snap(_p(t[0]+rng.randf_range(-1.84,1.84),t[1]+rng.randf_range(-1.9,1.9)))
			var d:=Vector3(rng.randf_range(-.19,.19),1.,rng.randf_range(-.19,.19))
			var h:=rng.randf_range(3.65,8.54)
			_rod(root,stem,p,p+d*h,.096)
			for j in 7:
				var q:=p+d*h*(j+1)/7.
				_rod(root,leaf,q,q+d*.105,.114)
				if j<3: continue
				for k in 3:
					var a:=rng.randf()*TAU
					var axis:=_p(cos(a),sin(a))
					var b:=Basis(Quaternion(Vector3.UP,(axis+Vector3.UP*rng.randf_range(-.26,.62)).normalized()))
					boughs.append(Transform3D(b.scaled_local(Vector3(.47,1.89,.31)),q+axis*.56))
	Decor._mm(z,Kit.prism_mesh(5,.02),leaf,boughs,165.)

func _motes(p:Vector3,r:float,h:float,m:Material)->void:
	var halo:=Wisp.new()
	halo.position=p
	halo.resting=p.y
	z.decor.add_child(halo)
	for i in 52:
		var a:=i*2.39996
		var dist:=r*sqrt(rng.randf())
		Kit.cyl(halo,.047,.143,_p(cos(a),sin(a))*dist+Vector3.UP*rng.randf_range(.25,h),m,4,.29)
	Details.batch(halo)

func _hamlet()->void:
	# A well and a produce stand flank the open meeting point.
	var n:=_node(root,z.snap(_p(-68,4)))
	Kit.cyl(n,1.66,1.12,Vector3.UP*.5,slate,12)
	Kit.cyl(n,1.38,.12,Vector3.UP*1.08,jade,12)
	for i in 12:
		var rim:=_node(n,Vector3.ZERO,30.*i)
		_box(rim,daub,0,1.18,1.51,.78,.29,.41)
	for side:float in [-1.,1.]:
		_box(n,timber,side*1.53,2.4,0,.23,2.72,.23)
		_box(n,straw,side*1.12,3.56,0,2.65,.42,2.4,Vector3(0,0,-side*24.))
	_rod(n,beam,Vector3(-1.69,2.75,0),Vector3(1.71,2.75,0),.159)
	_rod(n,timber,Vector3(0,2.75,0),Vector3(0,1.56,0),.04)
	Kit.cyl(n,.37,.61,Vector3.UP*1.67,timber,10,1.12)
	var stand:=_node(root,z.snap(_p(-53,3)),-18.)
	var red:=Kit.mat("pil_red",Color("be4034"))
	var apples:=Kit.mat("pil_apple",Color("9db232"))
	_box(stand,timber,0,.6,0,5.8,1.2,2.)
	for x:float in [-2.65,2.65]:
		_box(stand,beam,x,1.88,-.55,.19,3.84,.19)
	for j in 9:
		var m:=daub if j%2 else red
		_box(stand,m,(j-4)*.69,3.49,0,.69,.1,3.46,Vector3(14,0,0))
		_box(stand,m,(j-4)*.69,2.89,1.66,.69,.48,.076)
	for j in 4:
		_box(stand,beam,(j-1.5)*1.34,1.29,.21,1.26,.26,1.34)
		for i in 14:
			var pos:=Vector3((j-1.5)*1.34+rng.randf_range(-.5,.5),rng.randf_range(1.45,1.68),rng.randf_range(-.24,.74))
			Kit.sphere(stand,.179,pos,[apples,red,straw,apples][j])

func _landmarks(zone:PlanetZone,ctx:Dictionary)->void:
	z=zone
	rng.seed=hash("pilgrim/"+z.id)
	root=_node(z.decor,Vector3.ZERO)
	root.name="Landmarks"
	if z.id=="kheb":
		for peak:Array in PEAKS:
			for j in 13:
				var a:=j*2.39996
				var r:=sqrt(float(j))*2.1
				var p:=z.snap(_p(peak[0]+r*cos(a),peak[1]+r*sin(a)))
				var h:=rng.randf_range(9.,15.)-.41*r
				Kit.cyl(root,rng.randf_range(2.8,4.4),h,p+Vector3.UP*(.06*h),slate if j%3 else ash,6,.49,Vector3(j%3*5.,j*39.,7.-j))
		_temple()
		_bamboo()
		var p:=z.snap(_p(-54,14))
		_lantern(p,1.83)
		_motes(p,7.2,7.,light)
		var flame:=Wisp.new()
		flame.position=p+Vector3.UP*8.45
		flame.resting=flame.position.y
		z.decor.add_child(flame)
		Kit.sphere(flame,.55,Vector3.ZERO,light,Vector3(.73,1.37,.73))
		Kit.omni(flame,Vector3.ZERO,Color("45ead5"),4.,11.)
		for s:float in [-1.,1.]:
			for i in 3:
				_lantern(z.snap(z.gate_pos+_p(s*(10.+i),2.+7.*i)),.84)
				_lantern(z.snap(_p(-54.+s*4.,14.+i*5.)),.71)
	else:
		for h:Array in COTTAGES:
			_house(h)
		_mill()
		_hamlet()
		_harvest(ctx)
		_meteor()
	Details.flatten(root)
	Details.batch(root)
