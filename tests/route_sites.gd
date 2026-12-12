extends Node
## Independent samples on painted roads, away from gate plazas and bridges.
const ROAD_POINTS := {
	"abydos": Vector2(97,-35), "chulak": Vector2(-139,38), "tollan": Vector2(-76,-74),
	"heliopolis": Vector2(-18,27), "cimmeria": Vector2(-48,48), "nox": Vector2(-63,10),
	"tollana": Vector2(-29,34), "heruur": Vector2(0,-9), "edora": Vector2(-16,-26),
	"kheb": Vector2(42,-8), "langara": Vector2(49,26)
}
var checks := 0
var failures := 0
var w: World

func _ready() -> void:
	GameState.headless = true
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",label)

func _off_road(z: PlanetZone, cell: Vector2i, def: Dictionary) -> bool:
	for c: Vector2i in z.footprint(cell,Vector2i(def["size"][0],def["size"][1])):
		if z.nobuild[c.y*z.n+c.x] == PlanetZone.ROAD:
			return false
	return true

func _road(z: PlanetZone) -> void:
	var p: Vector2 = ROAD_POINTS[z.id]
	var c := z.cell_of(Vector3(p.x,0,p.y))
	_check(z.nobuild[c.y*z.n+c.x] == PlanetZone.ROAD,z.id+" painted road at "+str(p))
	_check(not z.astar.is_point_solid(c),z.id+" road walkable at "+str(p))
	if GameState.is_sanctuary(z.id):
		_check(z.can_place(DataDB.buildings.fob,z.cell_of(z.poi.fob),"tauri").begins_with("Its people"),z.id+" sanctuary")
		return
	_check(z.can_place(DataDB.buildings.quarters,c,"tauri") == "Road",z.id+" reject road construction")
	_check(z.can_place_sized(DataDB.buildings.quarters,c,"goauld",Vector2i.ONE).is_empty(),z.id+" AI placement unaffected")
	# Catch regressions where only the centre of a building is checked.
	var overlap := false
	for offset: Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
		for distance in range(1,7):
			var side := c+offset*distance
			if z.nobuild[side.y*z.n+side.x] == 0 and z.can_place(DataDB.buildings.quarters,side,"tauri") == "Road":
				overlap = true
	_check(overlap,z.id+" road protected along the footprint edge")

func _base(z: PlanetZone) -> void:
	var marker := z.cell_of(z.poi.fob)
	var reason := z.can_place(DataDB.buildings.fob,marker,"tauri")
	var near_gate := w.find_site("fob","tauri",z,z.gate_pos+z.gate_dir*30.,true)
	_check(near_gate.x >= 0,z.id+" legal outpost within gate radius")
	_check(reason.is_empty(),z.id+" marked outpost "+str(z.poi.fob)+" "+reason)
	if reason.is_empty():
		_check(_off_road(z,marker,DataDB.buildings.fob),z.id+" road-free outpost footprint")
		w.place_building("fob","tauri",z,marker,true)

func _mine(z: PlanetZone, key: String) -> void:
	# Test a separate footprint at each deposit, alongside the completed FOB.
	var site := w.find_site("naq_mine","tauri",z,z.poi[key],true)
	var label := z.id+" "+key
	_check(site.x >= 0,label+" mine placement")
	if site.x < 0:
		return
	var p := z.cell_center(site)
	_check(p.distance_to(z.poi[key]) < 24.,label+" near designated vein "+str(p))
	_check(_off_road(z,site,DataDB.buildings.naq_mine),label+" road-free mine footprint")
	_check(z.res_amount_near(p,"naquadah",14.) > 0.,label+" has ore in range")
	w.place_building("naq_mine","tauri",z,site,true)

func _run() -> void:
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG] = true
	GameState.flags[World.LIVING] = true
	w = World.new()
	w.with_ui = false
	w.enable_ai = false
	w.paused = true
	add_child(w)
	for id: String in ROAD_POINTS:
		var z: PlanetZone = w.zones[id]
		_road(z)
		print(id," • ",z.nobuild.count(PlanetZone.ROAD)," road cells • FOB ",z.poi.fob)
		if GameState.is_sanctuary(id):
			continue
		_base(z)
		var deposits := 0
		for key: String in z.poi:
			if key.begins_with("naq") or key == "crossing_mine":
				_mine(z,key)
				deposits += 1
		_check(deposits > 0,id+" has mining sites")
	for id: String in ["earth","area51"]:
		_check(not w.zones[id].nobuild.has(PlanetZone.ROAD),id+" base unaffected")
	w.free()
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG] = true
	var legacy := PlanetZone.new()
	add_child(legacy)
	legacy.setup("abydos",1)
	_check(not legacy.nobuild.has(PlanetZone.ROAD),"legacy campaign unaffected")
	legacy.free()
	print("Route sites • ",checks," checks / ",failures," failures")
	get_tree().quit(int(failures > 0))
