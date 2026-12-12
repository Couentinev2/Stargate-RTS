extends RefCounted
## Versioned expedition geography. Coordinates are actual metres after ZoneGen's
## map scaling. The same vertex heights drive rendering, A* and building checks.
## Water cuts are made first, roads and bridgeheads are graded into them last.
const ARCH := preload("res://scripts/world/crossing_art.gd")
var z: PlanetZone
var roads: Array = []
var spans: Array = []
var copses: Array = []
var rock_mask := PackedByteArray()
var lanes := PackedByteArray()

func shape(zone: PlanetZone, ctx: Dictionary) -> void:
	z = zone
	rock_mask.resize(z.n*z.n)
	lanes.resize(z.n*z.n)
	var anchor := z.gate_pos
	match z.id:
		"abydos":
			# The two caravan tracks drop into different arms of a wadi.
			# West is the shorter crossing to the tablets, east has room for a column.
			z.water_level = -4.6
			_channel([[-260,-10],[-179,12],[-132,0],[-80,0],[-26,14],[32,7],[78,0],[145,0],[180,-11],[260,12]],8.)
			_ridge([[-228,-104],[-202,-88],[-151,-100],[-133,-82]],18.,16.)
			_ridge([[-64,-69],[-38,-66],[-10,-51]],17.,18.)
			_ridge([[18,-58],[41,-57],[46,-79]],12.,13.)
			_ridge([[145,-111],[158,-62],[185,-53],[240,-61]],20.,21.)
			_ridge([[-65,51],[-39,67],[-3,70],[37,90],[77,81]],19.,21.)
			_ridge([[177,152],[135,180],[78,193]],18.,18.)
			_ridge([[-178,162],[-161,207],[-93,214]],14.,14.)
			_bridge(110,0,1.0,7.)
			_bridge(-108,0,1.0,5.)
			_mine(13,-25,1.25)
			_road([z.poi.pyramid,anchor,_p(0,-118)],4.)
			_road([_p(0,-118),z.poi.cartouche_trail,_p(-92,-40),_p(-108,-19),_p(-108,19),z.poi.cartouche],2.8)
			# The two caravans meet outside the west opening in Nagada's wall.
			_road([_p(0,-118),z.poi.nagada_trail,_p(81,-54),_p(110,-20),_p(110,20)],4.)
			_road([_p(110,20),_p(120,60)],4.,[_p(110,20),_p(114,48),_p(120,60)])
			_paint([_p(120,60),_p(129,64),_p(144,70)],2.5)
			_road([_p(0,-118),z.poi.fob],1.8)
			_road([_p(-91,-40),_p(-38,-21),_p(12,-15),_p(74,-27),_p(97,-34)],2.3)
			_road([_p(-108,19),_p(-67,90),_p(32,146)],2.1)
			_road([_p(32,146),_p(121,91)],2.1,[_p(32,146),_p(108,98),_p(116,83),_p(120,60)])
			_cave(-143,63,1.)
		"chulak":
			# The main avenue is exposed. A narrow wooded crossing opens onto
			# a safer village approach and the long west flank behind the palace.
			_channel([[-260,-3],[-180,13],[-123,0],[-45,0],[-11,-10],[26,-7],[71,-7],[104,9],[148,28],[260,34]],7.)
			_ridge([[-235,-38],[-210,-66],[-175,-66]],14.,15.)
			_ridge([[-116,-33],[-93,-55],[-49,-63]],10.,12.)
			_ridge([[53,-104],[60,-67],[91,-37],[150,-30]],14.,18.)
			_ridge([[34,112],[16,166],[67,189]],17.,15.)
			_ridge([[-108,110],[-124,152],[-172,189]],20.,16.)
			_bridge(-76,0,1.,6.)
			_bridge(46,-7,1.,7.)
			_bridge(-184,12,1.,4.)
			_mine(-24,32,2.)
			_road([_p(0,-73),anchor,z.poi.palace_trail,z.poi.palace],5.)
			# The northern bypass has a single footpath to the hearth between huts.
			_road([_p(0,-73),z.poi.village_trail,_p(-76,-20),_p(-76,20)],3.1)
			_road([_p(-76,20),z.poi.village],3.1,[_p(-76,20),_p(-124,36),_p(-143,39),_p(-158,38)])
			_paint([_p(-158,38),_p(-156,49),_p(-154,57)],1.45)
			_road([z.poi.village,_p(-184,33)],2.6,[_p(-158,38),_p(-176,36),_p(-184,33)])
			_road([_p(-184,33),_p(-184,-7),_p(-145,-86),_p(-56,-184),z.poi.palace],2.6)
			_road([_p(0,-73),_p(46,-27),_p(46,14),z.poi.fob,_p(-26,43),_p(-76,20)],3.)
			_road([z.poi.fob,z.poi.spire],2.)
			copses = [[-119,16],[-42,-21],[-107,-101],[24,-41],[73,29],[-73,68],[99,82]]
		"tollan":
			# A single reliable east-west lava river replaces incidental cuts
			# through the military roads without disturbing the spire's plateau.
			_raise_shelf(-.34)
			_channel([[-210,16],[-136,-18],[-78,-18],[-29,-28],[43,-28],[82,-14],[138,-17],[204,-50]],9.)
			_ridge([[-82,-154],[-71,-125],[-81,-99]],18.,17.)
			_ridge([[52,-123],[75,-88],[111,-83]],17.,19.)
			_ridge([[-67,58],[-51,92],[-14,83],[31,81]],15.,16.)
			_bridge(16,-28,1.35,7.)
			_bridge(-104,-18,1.35,5.)
			_mine(48,23,2.)
			_road([anchor,_p(16,-51),_p(16,-5),_p(34,22),z.poi.outpost,z.poi.naq1],3.6)
			_road([anchor,_p(-53,-74),z.poi.city,_p(-104,-40)],3.,
				[anchor,_p(-53,-74),_p(-94,-74),_p(-104,-66),_p(-104,-40)])
			_paint([_p(-94,-74),_p(-114,-74)],2.)
			_road([_p(-104,-40),_p(-104,4),z.poi.naq2],3.)
			_road([_p(-104,4),_p(-46,14),_p(34,22)],2.4)
			_road([anchor,z.poi.spire],2.3)
			_cave(-43,14,1.2)
		"heliopolis":
			# The sea has eaten the archive's western approach. The two
			# ruined viaducts make a loop around the central rock shelf.
			_raise_shelf(.57,-115.,126.)
			_channel([[-119,-206],[-102,-143],[-65,-82],[-65,-13],[-49,28],[-49,98],[-87,148],[-126,206]],9.)
			_ridge([[25,-94],[72,-82],[89,-39]],14.,19.)
			_ridge([[3,19],[27,49],[5,74]],17.,16.)
			_ridge([[-177,31],[-156,53],[-158,119]],18.,18.)
			_bridge(-49,74,3.8,6.,true)
			_bridge(-65,-54,3.,5.,true)
			_mine(-8,102,3.)
			_road([anchor,_p(-18,27),_p(-30,74),_p(-70,74),z.poi.ruins],3.)
			_road([anchor,_p(-46,-54),_p(-84,-54),z.poi.spire],2.6)
			_road([_p(-84,-54),_p(-123,21),_p(-110,89)],2.7,
				[_p(-84,-54),_p(-123,21),_p(-128,63),_p(-124,78),_p(-117,83)])
			_road([_p(-30,74),_p(-21,103),z.poi.naq2,z.poi.naq1],2.2)
		"cimmeria":
			_raise_shelf(.88,-105.,89.)
			_channel([[-40,-168],[-34,-85],[-34,13],[-25,30],[-25,70],[-9,85],[12,171]],6.)
			_ridge([[27,-82],[55,-58],[87,-51]],13.,14.)
			_ridge([[-118,68],[-93,61],[-76,76]],13.,17.)
			_ridge([[31,29],[58,34],[77,17]],10.,11.)
			_bridge(-34,-14,3.,5.,true)
			_bridge(-25,48,2.8,6.,true)
			_mine(9,45,2.8)
			_road([anchor,z.poi.hammer,_p(-19,-14),_p(-48,-14),_p(-64,8)],2.6)
			_road([z.poi.hammer,z.poi.fob],2.4)
			_road([z.poi.village,_p(-50,48)],2.3,[_p(-64,8),_p(-64,15),_p(-57,22),_p(-52,32),_p(-50,48)])
			_road([_p(-50,48),_p(-6,48),_p(3,21),z.poi.hammer],2.3)
			_road([_p(-50,48),z.poi.naq1],2.0)
			copses = [[21,8],[59,3],[-95,-22],[-68,49],[44,59]]
		"nox":
			# Follow the brook from the old grove down to the hidden lake.
			_raise_shelf(.45,-150.,25.)
			_channel([[-66,-151],[-38,-107],[-34,-42],[-34,17],[-9,41],[38,57],[72,63]],5.)
			_ridge([[29,-78],[31,-29],[51,-14],[90,-19]],13.,13.)
			_ridge([[-114,-9],[-99,22],[-109,71]],13.,14.)
			_bridge(-34,-10,1.45,4.,true)
			_road([anchor,_p(-4,-31),_p(-18,-10),_p(-51,-10)],2.)
			_road([_p(-51,-10),z.poi.grove],2.,[_p(-51,-10),_p(-63,10),_p(-65,26),z.poi.grove])
			_road([_p(-4,-31),_p(5,9),_p(42,15),_p(65,27)],1.9)
			copses = [[-65,-43],[-2,18],[25,-14],[50,78],[-74,91]]
		"tollana":
			# A broad civic viaduct joins the gate and the Hall of the Curia.
			_raise_shelf(.7,-146.,157.,-33.)
			_channel([[-164,48],[-96,58],[-47,-4],[-12,-22],[62,-22],[112,-34],[167,-19]],7.)
			_ridge([[58,-123],[81,-86],[118,-75]],14.,14.)
			_ridge([[99,33],[101,80],[72,102]],13.,12.)
			_bridge(20,-22,1.65,8.)
			_road([anchor,_p(0,-55),_p(20,-41),_p(20,-3)],4.2)
			# Curve around the two western towers and feed the plaza from the side.
			_road([_p(20,-3),_p(20,31),_p(34,57)],4.2,
				[_p(20,-3),_p(10,9),_p(10,43),_p(16,54),_p(26,57),_p(34,57)])
			_paint([_p(10,30),_p(25,30)],2.4)
			_road([_p(20,-3),_p(-29,34),_p(-56,68)],2.65,[_p(10,9),_p(-29,34),_p(-51,63)])
			copses = [[-18,-51],[53,-53],[0,77],[82,2],[-44,35]]
		"heruur":
			# A wall of mesas protects the fortress. The western vault has
			# a narrow route to the mine beside the enemy approach.
			_raise_shelf(-1.)
			_ridge([[-194,-6],[-166,-37],[-109,-32]],16.,16.)
			_ridge([[-73,-32],[-50,-34],[-27,-52]],14.,18.)
			_ridge([[34,-53],[63,-36],[112,-31],[165,-22],[210,-47]],16.,19.)
			_ridge([[-29,101],[22,109],[65,94],[95,124]],19.,17.)
			_ridge([[111,37],[137,64],[196,81]],17.,19.)
			_mine(-56,17,1.45)
			_road([z.poi.fortress,anchor,z.poi.fob],4.1)
			# A shoulder on the east side of the avenue fits a command post.
			_flat(z.gate_pos+_p(15,28,1.6),8.5,6.)
			_road([z.poi.naq1,_p(-91,-53),_p(-91,-12),_p(-65,10),_p(-45,38),z.poi.village],2.6)
			_road([_p(0,-9),_p(-45,38)],2.5)
			_cave(-91,-32,2.)
	if not roads.is_empty():
		ctx["render_roads"] = roads
		ctx["lanes"] = lanes
	if z.poi.has("cave"):
		_flat(z.poi.cave,7.0,3.0)
	if z.poi.has("crossing_mine"):
		_flat(z.poi.crossing_mine,16.5,5.)
	if not spans.is_empty():
		# Walkable height stays level on top of the bridge. Render the bed
		# separately so the stream is continuous beneath it.
		var bed := z.heights.duplicate()
		for span: Dictionary in spans:
			_deck(span,bed)
		ctx["riverbed"] = bed


static func _p(x: float, depth: float, h := 0.) -> Vector3:
	return Vector3(x,h,depth)

func _mine(x: float, depth: float, h: float) -> void:
	z.poi["crossing_mine"] = _p(x,depth,h)

func _cave(x: float, depth: float, h: float) -> void:
	z.poi["cave"] = _p(x,depth,h)

func _bridge(x: float, depth: float, h: float, half_width: float, eastward := false) -> void:
	var p := _p(x,depth,h)
	var key := ["bridge","bridge_flank","bridge_west"][spans.size()] as String
	z.poi[key] = p
	spans.append({"p":p,"side":half_width,"east":eastward})

## Keep the original far sea and lake, lifting only the random wet patches
## that used to make dry inland routes unpredictable.
func _raise_shelf(minimum: float, north := -999., east := 999., west := -999.) -> void:
	for row in z.n+1:
		var depth := PlanetZone.CELL * row-z.half
		if depth < north - 8.:
			continue
		for col in z.n+1:
			var x := PlanetZone.CELL * col-z.half
			var i := row*(z.n+1)+col
			if z.heights[i] >= minimum:
				continue
			var edge := minf(depth-north,minf(east-x,x-west))
			z.heights[i] = lerpf(z.heights[i],minimum,smoothstep(-8.,3.,edge))

func _flat(p: Vector3, radius: float, fall: float) -> void:
	_grade(p,p,radius,fall,"shelf")

func _ridge(path: Array, radius: float, height: float) -> void:
	_line(path,radius*.38,radius*.68,height,"rock")

func _channel(path: Array, radius: float) -> void:
	_line(path,radius*.74,radius*.88,z.water_level-3.7,"channel")

func _line(path: Array, radius: float, fall: float, h: float, mode: String) -> void:
	for i in path.size()-1:
		var a: Array = path[i]
		var b: Array = path[i+1]
		_grade(_p(a[0],a[1],h),_p(b[0],b[1],h),radius,fall,mode)

func _paint(path: Array, width: float) -> void:
	for i in path.size()-1:
		roads.append([path[i],path[i+1],width])

## Detours around buildings only move the surface paint. Keep the original
## grading and lane mask for pathfinding, resource seeds and existing saves.
func _road(path: Array, width: float, painted: Array = []) -> void:
	_paint(path if painted.is_empty() else painted, width)
	for i in path.size()-1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i+1]
		# Only lift flooded roadbeds, and only to the low-water mark. Bridge
		# cores are raised to their exact elevations in _deck.
		_grade(a,b,width+1.5,3.5,"lane")

## Rasterize the bounding rectangle of each landform rather than evaluating
## all the distance fields on every vertex of the planet.
func _grade(a: Vector3, b: Vector3, radius: float, fall: float, mode: String) -> void:
	var origin := Vector2(a.x,a.z)
	var ab := Vector2(b.x,b.z) - origin
	var span := maxf(ab.length_squared(),.0001)
	var extent := Vector3.ONE*(radius+fall+4.)
	var low := z.cell_of(a.min(b)-extent)
	var high := z.cell_of(a.max(b)+extent)
	for row in range(low.y,high.y+2):
		var depth := PlanetZone.CELL * row-z.half
		for col in range(low.x,high.x+2):
			var x := PlanetZone.CELL * col-z.half
			var ap := Vector2(x,depth)-origin
			var t := clampf(ap.dot(ab)/span,0.,1.)
			var d := (ap-ab*t).length()
			if d > radius + fall + 2.5:
				continue
			var i := row*(z.n+1)+col
			var h := z.heights[i]
			var target := lerpf(a.y,b.y,t)
			var cell := row*z.n+col if row<z.n and col<z.n else -1
			match mode:
				"lane":
					if cell >= 0 and d <= radius:
						lanes[cell] = 1
						rock_mask[cell] = 0
					if h > z.water_level + .6:
						continue
					target = z.water_level + .6
				"channel":
					d += sin(depth*.23+x*.18)*.84 + sin(depth*.71+x*.41)*.37
				"rock":
					var vein := sin(x*.18+depth*.32) + sin(depth*.36-x*.19)*.74
					d += vein * 1.24
					if cell>=0 and d < radius+fall*.57:
						rock_mask[cell] = 1
					target = maxf(h,target * (1.+.13*vein+.11*sin(.57*x+.41*depth)))
			z.heights[i] = lerpf(target,h,smoothstep(radius,radius+fall,d))

func _deck(span: Dictionary, bed: PackedFloat32Array) -> void:
	var p: Vector3 = span.p
	var w: float = span.side
	var low := z.cell_of(p-Vector3.ONE*24.)
	var high := z.cell_of(p+Vector3.ONE*24.)
	for y in range(low.y,high.y+1):
		for x in range(low.x,high.x+1):
			var d := Vector2(x*PlanetZone.CELL-z.half-p.x,y*PlanetZone.CELL-z.half-p.z).abs()
			if span.east:
				d = Vector2(d.y,d.x)
			# Keep hulls inside the parapets when path smoothing cuts corners.
			var lateral := (y*PlanetZone.CELL-z.half-p.z) if span.east else (x*PlanetZone.CELL-z.half-p.x)
			var along := (x*PlanetZone.CELL-z.half-p.x) if span.east else (y*PlanetZone.CELL-z.half-p.z)
			if absf(absf(lateral+1.)-w)<1.5 and absf(along+1.)<15.:
				rock_mask[y*z.n+x] = 1
			var id := y*(z.n+1)+x
			var fall := maxf(smoothstep(w+1.,w+4.,d.x),smoothstep(15.,22.,d.y))
			z.heights[id] = lerpf(p.y,z.heights[id],fall)
			if d.x <= w+4.:
				var wet := lerpf(z.water_level-2.6,z.heights[id],smoothstep(7.,14.,d.y))
				bed[id] = lerpf(wet,z.heights[id],smoothstep(w+1.,w+4.,d.x))
			if d.x <= w+3. and d.y <= 18.:
				z.nobuild[y*z.n+x] = 1
				lanes[y*z.n+x] = 1

func populate() -> void:
	for i in rock_mask.size():
		if rock_mask[i] != 0:
			z.solid[i] = 1
			z.nobuild[i] = 1
	if z.poi.has("crossing_mine"):
		var p: Vector3 = z.poi.crossing_mine
		# Open apron on all sides for placement of a 3x3 mine.
		for delta: Vector2 in [Vector2(-3,-2),Vector2(0,0),Vector2(2,3),Vector2(-2,3),Vector2(3,-2)]:
			ZoneGen.add_resource(z,"naquadah","crystal",p+_p(delta.x,delta.y),300.)
	if z.poi.has("cave"):
		var mouth: Vector3 = z.poi.cave
		z.set_nobuild_disc(mouth,10.)
		for side: float in [-1.,1.]:
			var delta := _p(0,side*8.) if z.id == "tollan" else _p(side*8.,0.)
			var dims := Vector2(9,5) if z.id == "tollan" else Vector2(5,9)
			z.set_solid_rect(mouth+delta,dims.x,dims.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(z.id + "/copse")
	for site: Array in copses:
		for k in 20:
			var p := z.snap(_p(site[0]+rng.randfn()*5.,site[1]+rng.randfn()*5.))
			if z.in_bounds(p,8.) and lanes[_index(p)] == 0 and p.distance_to(z.gate_pos) > 22.:
				ZoneGen.add_resource(z,"materials","pine",p,70.)

func _index(p: Vector3) -> int:
	var c := z.cell_of(p)
	return c.y*z.n+c.x

func finish() -> void:
	if z == null or GameState.headless:
		return
	for span: Dictionary in spans:
		ARCH.bridge(z,span)
	if z.poi.has("cave"):
		ARCH.cave(z,z.poi.cave)
