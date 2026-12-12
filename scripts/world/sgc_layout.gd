extends RefCounted
## Rotation of the supplied plan. Looking north from the two galleries shows
## the live gate. RTS construction, units and the visit share world coordinates.
const FLAG := "sgc_visit_v1"
const Decks := preload("res://scripts/world/sgc_command_decks.gd")
const Wings := preload("res://scripts/world/sgc_wings.gd")
const Interior := preload("res://scripts/world/sgc_interior.gd")
const Detail := preload("res://scripts/world/static_detail.gd")
const ROOM := Rect2(-8,6,16,12)
const CORE := Rect2(-36,-28,72,64)
const POSTS := [
	Rect2(-15.55,-22.,1.1,16.),Rect2(14.45,-22.,1.1,16.),
	Rect2(-15.55,2.,1.1,4.),Rect2(14.45,2.,1.1,4.),
	Rect2(-15.4,5.55,1.4,.9),Rect2(14.,5.55,1.4,.9),
	Rect2(-9.,5.55,1.,.9),Rect2(8.,5.55,1.,.9)
]
const PASSAGES := [
	Rect2(-36,-4,72,8), Rect2(-4,18,8,18), Rect2(-10,18,20,16),
	Rect2(-14,4,28,16), Rect2(-36,8,26,26), Rect2(24,6,12,18),
	Rect2(-16,-22,32,28), Rect2(-36,-28,72,4)
]

static func _north(z: PlanetZone) -> void:
	z.poi.north=EarthSectors.NORTH_CENTER
	for wall: Rect2 in EarthSectors.NORTH_DOORS:
		var center:=wall.get_center()
		z.set_solid_rect(Vector3(center.x,0.,center.y),wall.size.x,wall.size.y)
	# Painted ground is freely buildable. The central aisle, transverse
	# lanes and both approaches are always reserved for pedestrians.
	for row in range(z.n):
		var depth: float=(row+.5)*z.CELL-z.half
		if depth>0.: break
		for col in range(z.n):
			var p:=Vector2((col+.5)*z.CELL-z.half,depth)
			if EarthSectors.NORTH.has_point(p):
				if absf(p.x-roundf(p.x/24.)*24.)>10. or absf(p.x)>34. or absf(absf(depth+70.)-10.)>8.:
					z.nobuild[row*z.n+col]=1
			elif EarthSectors.NORTH_ROUTES[0].has_point(p) or EarthSectors.NORTH_ROUTES[1].has_point(p):
				z.nobuild[row*z.n+col]=1

static func prepare(z: PlanetZone) -> void:
	_north(z)
	z.poi.command=Vector3(0.,0.,12.)
	var solid: Array[Rect2] = Wings.obstacles()
	solid.append_array(POSTS)
	for rect in solid:
		var at := rect.get_center()
		z.set_solid_rect(Vector3(at.x,0,at.y),rect.size.x,rect.size.y)
	# The inner 12 x 8 m are occupied by the live command building itself.
	# Reserve the walls around its footprint from the navigation mesh.
	for row in range(z.n):
		for col in range(z.n):
			var p:=Vector2((col+.5)*z.CELL-z.half,(row+.5)*z.CELL-z.half)
			if not CORE.has_point(p):
				continue
			var idx:=row*z.n+col
			if Rect2(-6,8,12,8).has_point(p):
				continue
			if ROOM.has_point(p):
				z.solid[idx]=1
			for route: Rect2 in PASSAGES:
				if route.has_point(p):
					z.nobuild[idx]=1
					break
	if GameState.headless:
		return
	var low:=Node3D.new()
	low.name="Niveau28"
	z.decor.add_child(low)
	var full:=Node3D.new()
	full.name="Visite"
	full.hide()
	z.decor.add_child(full)
	_hall(low,full)
	Wings.build(low,full)
	Decks.build(low,full)
	preload("res://scripts/world/sgc_annex.gd").build(low,full)

static func barriers(level:int) -> Array[Rect2]:
	var out:=Decks.obstacles(level)
	if level==28:
		out.append_array(Wings.obstacles())
		out.append_array(POSTS)
		out.append_array(EarthSectors.NORTH_DOORS)
		out.append_array([Rect2(-15.,-24.,30.,2.85),Rect2(-5.,-18.45,10.,3.),
			Rect2(-2.81,-15.75,.4,8.3),Rect2(2.41,-15.75,.4,8.3)])
	return out

static func _hall(low:Node3D, full:Node3D) -> void:
	var kit:=Interior.new()
	var belt:=Node3D.new()
	low.add_child(belt)
	var vault:=Node3D.new()
	full.add_child(vault)
	# The ceiling stays off in the tactical view. The bridge crane and
	# longitudinal beams run above both levels of the embarkation room.
	kit._box(vault,kit.dark,0.,12.35,-8.9,31.,.48,30.)
	for rib in 8:
		var at:float=-21.+rib*3.72
		kit._box(vault,kit.black,0.,11.8,at,30.,.62,.42)
		kit._box(vault,kit.steel,0.,11.51,at,30.,.11,.74)
		for side:float in [-1.,1.]:
			kit._box(vault,kit.dark,side*9.5,11.35,at+1.25,3.6,.21,1.04)
			for i in 3:
				kit._box(vault,kit.lamp,side*9.5,11.23,at+.94+i*.3,3.44,.05,.103)
	for s:float in [-1.,1.]:
		for i in 4:
			var x:=s*(12.67+i*.49)
			kit._rod(vault,[kit.blue,kit.dark,kit.red,kit.zinc][i],Vector3(x,11.,-22.),Vector3(x,11.,6.),.157)
		for part in [[-14.,16.],[4.,4.]]:
			var mid: float = part[0]
			var span: float = part[1]
			kit._box(belt,kit.shell,15.*s,.85,mid,.89,1.7,span)
			kit._box(belt,kit.steel,15.*s,1.72,mid,1.05,.10,span)
			kit._box(belt,kit.blue,14.51*s,.62,mid,.12,.57,span)
			kit._box(belt,kit.brass,14.51*s,1.,mid,.1,.075,span)
			kit._box(vault,kit.shell,15.*s,6.93,mid,.89,10.42,span)
		for at:float in [-20.,-15.5,-11.,-6.32,2.32,5.64]:
			kit._box(belt,kit.dark,s*14.48,.84,at,.44,1.74,.55)
			kit._box(vault,kit.dark,s*14.48,6.27,at,.44,9.19,.55)
			kit._box(vault,kit.lamp,s*14.22,3.26,at,.12,2.4,.17)
		kit._box(vault,kit.grey,15.*s,7.82,-2.,.9,8.5,8.)
		kit._box(vault,kit.blue,14.67*s,3.66,-2.,1.37,.57,8.)
		kit._box(vault,kit.amber,14.14*s,3.35,-2.,.18,.09,6.8)
		kit._box(vault,kit.blue,14.4*s,7.7,-8.,.61,1.,27.85)
		kit._box(vault,kit.zinc,14.1*s,7.15,-8.,.17,.13,27.85)
		kit._box(vault,kit.grey,s*11.5,7.7,6.,7.1,8.65,.64)
		for x:float in [8.51,14.52]:
			kit._box(belt,kit.dark,x*s,.91,6.,1.,1.85,.68)
			kit._box(vault,kit.grey,x*s,2.76,6.,1.,1.84,.68)
		kit._box(vault,kit.lamp,s*11.5,3.44,5.69,4.98,.072,.33)
		for k in 10:
			kit._box(belt,kit.brass,s*11.48,.042,3.9+k*1.5,.11,.036,1.05)
	# Close the two storeys above the observation windows.
	kit._box(vault,kit.grey,0.,10.7,6.13,16.4,2.87,.44)
	kit._box(vault,kit.blue,0.,9.52,5.86,16.4,.52,.38)
	kit._box(vault,kit.dark,0.,11.88,6.14,20.,.66,.71)
	kit._text(belt,"SALLE DE CONTRÔLE",Vector3(0.,.05,5.31),.62,Color("#e1c485"),-90.,true)
	kit._text(belt,"TUNNEL   /   28",Vector3(0.,.051,21.15),.69,Color("#b1ced5"),-90.,true)
	Detail.batch(belt)
	Detail.batch(vault)
