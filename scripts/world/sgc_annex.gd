extends "res://scripts/world/sgc_interior.gd"
## Northern construction hall. The high gantry and ceiling are for the walking camera.

static func build(low: Node3D,full: Node3D) -> void:
	new()._assemble(low,full)

var paint:=Kit.mat("annex_boundary",Color("#abbfc5"),.82)
var ink:=Kit.mat("annex_gold",Color("#dda853"),.65,.08,Color("#e09125"),.12)
var roof:=Kit.tmat("annex_grid","metal_plates",Color("#496074"),.19,.32)

func _group(parent: Node3D,x: float,z: float,angle:=0.) -> Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.position=Vector3(x,0,z)
	n.rotation_degrees.y=angle
	return n

func _assemble(low: Node3D,full: Node3D) -> void:
	var deck:=Node3D.new()
	var vault:=Node3D.new()
	deck.name="AileNord"
	vault.name="AileNordPlafond"
	low.add_child(deck)
	full.add_child(vault)
	for i in 6:
		var x:float=(i%3-1)*24.
		var z:float=-80. if i<3 else -60.
		_bay(_group(deck,x,z),i+1)
		Kit.omni(deck,Vector3(x,10.6,z),Color("#dceaff"),11.4,26.)
	_floor(deck)
	_perimeter(deck,vault,0.,-92.,80.,0.)
	_perimeter(deck,vault,0.,-48.,40.,180.)
	for s: float in SIDES:
		_perimeter(deck,vault,s*40.,-70.,44.,-90.*s)
		_perimeter(deck,vault,s*34.,-48.,12.,180.)
		_passage(deck,vault,s*24.)
	_gantry(vault)
	for n: Node3D in [deck,vault]:
		StaticDetail.flatten(n)
		StaticDetail.batch(n)

func _bay(n: Node3D,index: int) -> void:
	# Survey marks sit on the slab, leaving the working surface empty.
	for s: float in SIDES:
		_box(n,paint,s*10.,.022,0.,.087,.023,16.)
		_box(n,paint,0.,.022,s*8.,20.,.023,.087)
		for k: float in SIDES:
			_box(n,ink,s*9.93,.039,k*7.06,.27,.023,2.19)
			_box(n,ink,s*8.91,.039,k*7.93,2.16,.023,.27)
			_box(n,paint,s*8.91,.023,k*6.89,.52,.02,.064)
			_box(n,paint,s*8.91,.023,k*6.89,.064,.02,.52)
		for j in range(-2,3):
			_box(n,paint,3.*j,.024,s*7.76,.062,.019,.34)
	_text(n,"N 0"+str(index),Vector3(0.,.057,0.),2.36,Color("#93acb8"),-90.)

func _floor(n: Node3D) -> void:
	_box(n,blue,0.,.015,-70.,15.82,.035,2.49)
	_text(n,"AILE   NORD",Vector3(0.,.063,-70.),2.11,Color("#f6d698"),-90.)
	for s: float in SIDES:
		_box(n,ink,s*7.83,.044,-70.,.14,.022,2.49)
		for i in 7:
			_box(n,paint,s*(14.+i*3.64),.019,-70.,1.87,.022,.095)
		for i in 3:
			_box(n,ink,s*(8.41+.51*i),.034,-70.,.18,.024,1.68,Vector3(0,26.,0))
		for i in 10:
			_box(n,paint,s*12.,.022,-88.+i*4.,.086,.022,1.95)

func _perimeter(deck: Node3D,vault: Node3D,x: float,z: float,w: float,yaw: float) -> void:
	var low:=_group(deck,x,z,yaw)
	var high:=_group(vault,x,z,yaw)
	_box(low,grey,0,.91,-.18,w,1.92,.53)
	_box(low,blue,0,.82,.095,w,.69,.067)
	_box(low,brass,0,1.16,.138,w,.085,.03)
	_box(low,dark,0,1.84,.006,w,.21,.32)
	_box(high,shell,0,8.53,-.19,w,13.24,.56)
	_box(high,blue,0,7.61,.18,w,1.17,.24)
	_box(high,steel,0,8.25,.22,w,.17,.32)
	_box(high,dark,0,12.12,.35,w,.83,.52)
	var count:=roundi(w/8.)
	for i in count:
		var dx:float=w*((i+.5)/count-.5)
		_box(low,steel,dx,.96,.17,.64,1.9,.22)
		_box(low,amber,dx,1.13,.29,.13,.63,.04)
		_box(high,grey,dx,8.48,.27,1.,13.25,.86)
		_box(high,dark,dx,8.48,.68,.56,13.25,.17)
		_box(high,lamp,dx,4.53,.78,.198,3.17,.04)
		_box(high,steel,dx,13.03,1.74,.655,4.68,.72,Vector3(-48.,0,0))
		if i%2==0:
			Kit.omni(deck,Vector3(x,0.,z)+Vector3(dx,3.51,2.16).rotated(Vector3.UP,deg_to_rad(yaw)),Color("#efbe84"),4.4,12.)

func _passage(deck: Node3D,vault: Node3D,x: float) -> void:
	for s: float in SIDES:
		_box(deck,ink,x+3.38*s,.018,-37.,.097,.023,24.)
		for z: float in [-27.,-36.,-45.]:
			for k in 3:
				_box(deck,paint,x+.46*s,.026,z+.57*k,1.04,.025,.157,Vector3(0,-27.*s,0))
	_box(vault,grey,x,9.69,-48.1,8.,10.94,.41)
	for k in 4:
		var z:float=-27.91-6.66*k
		_box(vault,dark,x,4.34,z,8.,.42,.52)
		_box(vault,lamp,x,4.11,z,4.39,.056,.23)
		Kit.omni(deck,Vector3(x,3.78,z),Color("#bad9fb"),3.12,10.)
		for s: float in SIDES:
			_box(vault,steel,x+3.21*s,3.79,z,1.84,.27,.42,Vector3(0.,0.,-40.*s))
		if k in [1,2]:
			continue
		var sign:=_group(vault,x,z)
		_box(sign,blue,0,3.66,0,4.51,.81,.12)
		_text(sign,"AILE NORD",Vector3(0,3.66,.071),.574)
		var back:=_group(sign,0.,0.,180.)
		_text(back,"SGC   /   PORTE",Vector3(0,3.66,.071),.451)
	_box(deck,blue,x,.018,-31.6,5.52,.03,1.49)
	_text(deck,"AILE NORD",Vector3(x,.045,-31.6),.79,Color("#ffda92"),-90.)

func _gantry(vault: Node3D) -> void:
	_box(vault,roof,0,15.28,-70,80.,.48,44.)
	for k in 6:
		var z:float=-90.+8.*k
		_box(vault,dark,0,14.72,z,80.,.69,.47)
		_box(vault,steel,0,14.39,z,80.,.14,.86)
		for x: float in [-32.,-16.,0.,16.,32.]:
			_box(vault,dark,x,14.25,z,6.,.39,1.04)
			for s: float in SIDES:
				_box(vault,lamp,x,14.04,z+.27*s,5.7,.048,.19)
	for s: float in SIDES:
		_box(vault,brass,s*12.,14.53,-70.,.56,.99,44.)
		_box(vault,dark,s*12.,14.07,-70.,.91,.12,44.)
		for column: float in [16.,24.,32.]:
			_vent(vault,s*column,5.03,-91.77,1.49)
		for j in 3:
			_rod(vault,[teal,red,steel][j],Vector3(s*39.,9.14+j*.44,-92.),Vector3(s*39.,9.14+j*.44,-48.),.19,12)
	var sign:=_group(vault,0.,-91.)
	_box(sign,blue,0,7.62,0,19.,3.38,.43)
	_box(sign,lamp,0,9.31,.22,17.5,.079,.09)
	_text(sign,"AILE  NORD",Vector3(0,7.61,.236),2.72)
