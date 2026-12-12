extends RefCounted
## Portrait miniatures. The coastal metropolis and the long-range surveyor
## share a patinated metal vocabulary but have independent silhouettes.
const Detail := preload("res://scripts/world/static_detail.gd")
const SIDES := [-1.,1.]
const AXIAL := Vector3(90,0,0)
static var _templates := {}

static func _teal() -> Material: return Kit.mat("deep_teal",Color("#296867"),.54,.34)
static func _copper() -> Material: return Kit.mat("deep_copper",Color("#ae663d"),.43,.44)
static func _bone() -> Material: return Kit.tmat("deep_bone","metal_plates",Color("#ede1cb"),.56,.31,.73)
static func _brass() -> Material: return Kit.mat("deep_brass",Color("#c8915c"),.38,.53)
static func _black() -> Material: return Kit.mat("deep_hull",Color("#233740"),.56,.44)
static func _slate() -> Material: return Kit.tmat("deep_slate","metal_plates",Color("#879a9c"),.66,.51,.61)
static func _plating() -> Material: return Kit.mat("deep_oxide",Color("#846956"),.53,.44)
static func _glass() -> Material: return Kit.mat("deep_glass",Color("#0b384b"),.16,.36,Color("#116782"),.51)
static func _blue() -> Material: return Kit.mat("deep_core",Color("#68edff"),.31,.17,Color("#28baff"),2.86)
static func _hot() -> Material: return Kit.mat("deep_hot",Color("#fff0ce"),.23,.06,Color("#ff9b3d"),1.57)
static func _ice() -> Material: return Kit.mat("deep_ice",Color("#ceffff"),.25,.19,Color("#94eeff"),4.2)

static func model(index: int) -> Node3D:
	if _templates.has(index):
		return _templates[index].instantiate()
	var n := Node3D.new()
	n.name = "SeaCrown" if index==0 else "Wayfarer"
	if index==0:
		_city(n)
	else:
		var cradle := Node3D.new()
		n.add_child(cradle)
		cradle.rotation.y = PI*.5
		_ship(cradle)
	Detail.flatten(n)
	Detail.batch(n)
	var scene := PackedScene.new()
	for part: Node in n.get_children():
		part.owner = n
	if scene.pack(n)==OK:
		_templates[index] = scene
	return n

static func _arm(n: Node3D,angle: float) -> Node3D:
	var pivot := Node3D.new()
	n.add_child(pivot)
	pivot.rotation.y = angle
	return pivot

static func _line(n: Node3D,a: Vector3,b: Vector3,w: float,mat: Material) -> void:
	var rod := Kit.box(n,Vector3(w,w,a.distance_to(b)),(a+b)*.5,mat)
	rod.quaternion = Quaternion(Vector3.BACK,a.direction_to(b))

## Faceted harbour towers with a glazed setback and hammered metal crown.
static func _tower(n: Node3D,p: Vector3,r: float,h: float,lit: bool) -> void:
	Kit.cyl(n,r,h*.77,p+Vector3.UP*h*.384,_bone() if lit else _teal(),6,.76)
	Kit.cyl(n,r*.91,.10,p+Vector3.UP*h*.67,_copper(),6,.89)
	Kit.cyl(n,r*.75,h*.21,p+Vector3.UP*h*.836,_glass(),6,.93)
	Kit.cyl(n,r*.84,.068,p+Vector3.UP*h*.89,_blue() if lit else _hot(),6,.89)
	Kit.cyl(n,r*.85,h*.13,p+Vector3.UP*h*.962,_copper(),6,.28)
	if h<1.:
		return
	for j in 3:
		var dir := Vector3(cos(j*TAU/3.),0,sin(j*TAU/3.))
		_line(n,p+dir*r*.93,p+dir*r*.62+Vector3.UP*h*.93,.079,_brass())
		_line(n,p+dir*r*.93+Vector3.UP*h*.22,p+dir*r*.72+Vector3.UP*h*.67,.036,_blue())

static func _city(n: Node3D) -> void:
	# Terraces stand just above the waterline. Five deepwater fingers
	# alternate with five shorter inhabited islands, leaving open inlets.
	for deck: Array in [[4.16,.7,.08,_black()],[4.33,.16,.38,_copper()],[4.2,.18,.53,_teal()],[3.41,.29,.75,_bone()],[2.7,.32,1.,_teal()],[1.77,.46,1.23,_glass()]]:
		Kit.cyl(n,deck[0],deck[1],Vector3.UP*deck[2],deck[3],20,.955)
	for ring: Array in [[4.12,.49,_blue()],[3.56,.61,_brass()],[3.34,.86,_copper()],[2.66,1.12,_hot()],[1.76,1.38,_blue()]]:
		Kit.torus(n,ring[0]-.036,ring[0]+.036,Vector3.UP*ring[1],ring[2])
	for j in 10:
		var arm := _arm(n,j*TAU/10.+.18)
		var long := j%2==0
		var tail := 9.94 if long else 7.32
		var district := 6.4 if long else 5.52
		ShipModels._loft(arm,_teal(),0.,[[3.2,.81,.32,.11],[4.5,.93,.38,.07],[district,1.16,.33,.09],[tail-.48,.46,.25,.06],[tail,.08,.09,.12]])
		ShipModels._loft(arm,_copper(),0.,[[3.4,.69,.064,.46],[district,1.09,.095,.44],[tail-.68,.51,.051,.34],[tail-.14,.12,.041,.26]])
		Kit.cyl(arm,1.11,.31,Vector3(0,.55,district),_black(),8,.91)
		Kit.cyl(arm,1.03,.107,Vector3(0,.74,district),_bone(),8,.83)
		Kit.torus(arm,.91,.97,Vector3(0,.731,district),_blue())
		_tower(arm,Vector3(0,.75,district),.44,1.22 if long else 1.73,true)
		_tower(arm,Vector3(0,.6,3.72),.53,2.46 if long else 1.46,not long)
		for s: float in SIDES:
			_line(arm,Vector3(s*.78,.47,4.1),Vector3(s*1.13,.46,district),.097,_brass())
			_line(arm,Vector3(s*1.13,.46,district),Vector3(s*.27,.32,tail-.44),.066,_bone())
			_line(arm,Vector3(s*.29,.54,4.13),Vector3(s*.29,.56,district-.87),.047,_hot())
			_tower(arm,Vector3(.66*s,.73,district-.17),.179,.57+.19*s,false)
			if long:
				_line(arm,Vector3(.11*s,.51,7.25),Vector3(.27*s,.39,9.36),.069,_blue())
				ShipModels._loft(arm,_teal(),s*1.34,[[6.32,.17,.16,.11],[7.06,.27,.28,.11],[8.51,.041,.16,.09]])
				_line(arm,Vector3(.84*s,.39,6.91),Vector3(1.41*s,.39,7.14),.22,_copper())
		Kit.cyl(arm,.121,.19,Vector3(0,.43,tail-.48),_ice(),6,.71)
		# The upper ring is deliberately irregular in skyline.
		var h := 2.09+.64*sin(j*2.6)+.79*float(j%2)
		_tower(arm,Vector3(.69,.83,2.59),.378,h,j%3==0)
		_tower(arm,Vector3(-.24,1.,2.1),.285,1.32+.48*sin(j*1.34),true)
		# Stacked canal-side porticos occupy the ledges between the towers.
		for i in 3:
			var p := Vector3(.24+i*.32,.86,3.17-.055*i)
			Kit.box(arm,Vector3(.24,.36+i*.1,.33),p,_bone())
			Kit.box(arm,Vector3(.24,.064,.34),p+Vector3.UP*(.13+i*.046),_hot())
			Kit.pyramid(arm,.26,.14,.36,p+Vector3.UP*(.24+i*.052),_teal(),.67)
	# Central observatory, with separated ribs around a blue light well.
	Kit.cyl(n,1.38,2.86,Vector3.UP*2.74,_teal(),10,.52)
	Kit.cyl(n,.82,2.21,Vector3.UP*4.32,_glass(),10,.61)
	Kit.cyl(n,.59,.21,Vector3.UP*5.35,_copper(),10,.86)
	Kit.cyl(n,.37,1.54,Vector3.UP*6.14,_blue(),8,.21)
	Kit.cyl(n,.125,.69,Vector3.UP*6.89,_ice(),8,.02)
	for j in 10:
		var arm := _arm(n,j*TAU/10.)
		var end := 6.81 if j%2==0 else 5.17
		_line(arm,Vector3(0,1.36,1.42),Vector3(0,4.37,.83),.172,_copper())
		_line(arm,Vector3(0,4.37,.83),Vector3(0,end,.34),.12,_bone())
		_line(arm,Vector3(.12,1.71,1.29),Vector3(.1,4.97,.59),.062,_blue())
		if j%2==0:
			_line(arm,Vector3(0,2.37,2.27),Vector3(0,4.63,.74),.144,_teal())
	for k in 4:
		Kit.torus(n,.79-.05*k,.86-.05*k,Vector3.UP*(4.18+.26*k),_hot() if k==1 else _brass())

## Long octagonal pressure hull with a dorsal orrery, split sails,
## polished keel and inset amber decks. Local Z becomes world +X.
static func _ship(n: Node3D) -> void:
	ShipModels._loft(n,_black(),0.,[[-10.,.23,.23,-.14],[-8.2,.88,.51,-.15],[-5.66,1.08,.68,-.11],[-2.34,1.23,.79,-.06],[1.,1.83,1.04,.0],[5.,2.08,1.13,.0],[8.56,1.52,.74,-.13],[9.15,1.18,.49,-.14]])
	ShipModels._loft(n,_plating(),0.,[[-9.81,.19,.1,.06],[-8.03,.89,.26,.27],[-4.84,1.08,.33,.38],[-2.69,.84,.22,.53],[-2.31,.56,.078,.68]])
	ShipModels._loft(n,_slate(),0.,[[-6.51,.51,.05,.67],[-2.84,.69,.25,.77],[.04,.92,.46,.94],[3.38,1.41,.42,1.12],[7.11,.96,.29,.67],[7.99,.29,.07,.53]])
	ShipModels._loft(n,_brass(),0.,[[-8.87,.32,.15,-.53],[-4.97,.65,.16,-.74],[1.,1.29,.24,-.94],[4.,1.57,.25,-.99],[7.87,.54,.11,-.87]])
	# Signal chamber. Twin graduated rings penetrate the reinforced hull.
	for z in [1.94,2.62]:
		var at := Vector3(0,.74,z)
		Kit.torus(n,1.89,2.12,at,_copper(),AXIAL)
		Kit.torus(n,1.76,1.83,at,_blue(),AXIAL)
		for i in 15:
			var a := i*PI/14.
			var p := at+Vector3(cos(a),sin(a),0)*2.
			Kit.box(n,Vector3(.32,.18,.28),p,_brass() if i%3==0 else _black(),Vector3(0,0,rad_to_deg(a)))
			if i%3==0:
				Kit.box(n,Vector3(.36,.062,.058),p+Vector3.BACK*.14,_hot(),Vector3(0,0,rad_to_deg(a)))
	for s: float in SIDES:
		# Stepped, swept-back fins leave two slender channels on each side.
		ShipModels._wing(n,_slate(),s,[[1.,0.,-3.56,7.46,1.47],[2.1,.05,-1.94,7.61,1.03],[3.6,.21,1.53,7.91,.73],[4.38,.54,4.58,8.46,.44],[4.86,1.1,7.47,8.83,.16]])
		ShipModels._wing(n,_plating(),s,[[1.38,.52,-2.12,1.75,.65],[2.3,.48,-.38,3.27,.41],[3.68,.53,2.36,5.44,.24],[4.63,.93,6.65,7.85,.12]])
		ShipModels._wing(n,_copper(),s,[[1.61,.32,-2.59,-2.,.24],[3.49,.41,1.21,1.68,.24],[4.61,.84,6.43,6.88,.21]])
		ShipModels._wing(n,_black(),s,[[1.21,-.42,2.3,6.74,.59],[2.39,-.79,4.12,7.19,.52],[3.46,-1.39,6.92,8.51,.27]])
		_line(n,Vector3(s*1.66,.41,-2.5),Vector3(s*3.49,.52,1.44),.068,_hot())
		_line(n,Vector3(s*3.49,.52,1.44),Vector3(s*4.71,.92,6.91),.076,_copper())
		# Recessed galleys and progressively larger ceramic hull scales.
		for j in 13:
			var t := j/12.
			var x := (.78+t*.48)*s
			var z := -8.47+t*6.18
			Kit.box(n,Vector3(.219,.47+.29*t,.36),Vector3(x,.02,z),_slate() if j%3 else _brass(),Vector3(0,-s*4.,0))
			for k in 2:
				Kit.box(n,Vector3(.03,.046,.21),Vector3(x+s*.114,.03+.138*k,z),_hot() if (j+k)%4!=0 else _glass())
		_line(n,Vector3(.39*s,.38,-8.71),Vector3(.68*s,.79,-3.23),.101,_bone())
		_line(n,Vector3(.21*s,.44,-8.07),Vector3(.29*s,.78,-5.21),.05,_hot())
		# Armoured hatch covers and a thin telemetry bus along the foredeck.
		for i in 7:
			var z := -7.56+i*.51
			var p := Vector3(s*(.43+i*.024),.56+.045*i,z)
			Kit.box(n,Vector3(.39,.094,.39),p,_plating() if i%2 else _slate(),Vector3(-4.,0,-s*8.))
			Kit.box(n,Vector3(.031,.039,.27),p+Vector3.UP*.048,_hot() if i%3==0 else _brass())
		_line(n,Vector3(.31*s,.79,-4.73),Vector3(.31*s,1.19,-1.14),.073,_copper())
		_line(n,Vector3(.13*s,.79,-4.73),Vector3(.13*s,1.19,-1.14),.036,_blue())
		for i in 6:
			var k := i/5.
			_line(n,Vector3(s*(1.72+k*.64),.78, .19+k*2.9),Vector3(s*(2.39+k*1.06),.72,1.43+k*3.95),.082,_brass() if i%2 else _slate())
		# Port and starboard launch pods, swept clear of the control rings.
		for i in 2:
			var x := s*(2.31+1.36*i)
			var h := .07+.42*i
			var z := 8.71-.44*i
			var r := .64-.18*i
			ShipModels._loft(n,_black(),x,[[1.84+i*1.93,.16,.18,h+.14],[4.39+i*1.2,r*1.08,r,h],[z-.73,r*1.35,r,h],[z,r,r*.93,h]])
			for j in 7:
				var depth := z-.41-j*(.63-.25*i)
				var w := r*(1.15-.032*j)
				Kit.cyl(n,w,.39-.14*i,Vector3(x,h,depth),_plating() if j%2==0 else _slate(),8,.91,AXIAL)
				Kit.box(n,Vector3(.08,.061,.27),Vector3(x,h+w*.96,depth),_hot() if j%2==0 else _brass())
			_nozzle(n,Vector3(x,h,z),r)
		for j in 6:
			var z := 3.39+j*.59
			Kit.box(n,Vector3(.63,.28,.48),Vector3(1.33*s,1.-j*.057,z),_copper() if j%3==0 else _plating(),Vector3(0,0,-s*19.))
			Kit.box(n,Vector3(.061,.066,.33),Vector3(1.56*s,.919-j*.057,z),_blue())
		_nozzle(n,Vector3(.68*s,-.06,9.21),.65)
	# Command deck and navigation optics.
	for j in 4:
		var p := Vector3(0,1.36+.21*j,.22+.11*j)
		Kit.pyramid(n,1.88-j*.29,.23,2.33-j*.39,p,_plating(),.89)
		Kit.pyramid(n,1.89-j*.29,.041,2.34-j*.39,p+Vector3.UP*.088,_hot(),.93)
	Kit.cyl(n,.29,.26,Vector3(0,2.16,.58),_black(),8,.76)
	Kit.sphere(n,.19,Vector3(0,2.33,.58),_blue(),Vector3(1,.64,1))
	Kit.cyl(n,.17,.08,Vector3(.0,-.14,-10.),_blue(),8,.77,AXIAL)
	for j in 8:
		var p := Vector3(0,1.47-j*.075,3.5+j*.51)
		Kit.box(n,Vector3(.58,.14,.31),p,_brass())
		Kit.box(n,Vector3(.15,.031,.22),p+Vector3.UP*.087,_blue())

static func _nozzle(n: Node3D,p: Vector3,r: float) -> void:
	Kit.cyl(n,r*1.14,.71,p,_slate(),10,.9,AXIAL)
	for j in 3:
		Kit.torus(n,r*(.91-.04*j),r*(1.13-.04*j),p+Vector3.BACK*(.04+j*.19),_copper() if j==0 else _black(),AXIAL)
	Kit.cyl(n,r*.81,.23,p+Vector3.BACK*.37,_blue(),12,.86,AXIAL)
	Kit.cyl(n,r*.56,.29,p+Vector3.BACK*.47,_ice(),10,.41,AXIAL)
	Kit.torus(n,r*.76,r*.89,p+Vector3.BACK*.45,_blue(),AXIAL)
