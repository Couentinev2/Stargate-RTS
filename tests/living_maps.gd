extends Node
## Geometry regression checks. A path search returning a partial route isn't
## proof of access. Flood the actual occupied map after armies have spawned.
var checks := 0
var failures := 0

func _ready() -> void:
	GameState.headless = true
	_test.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		print("FAIL ",message)
		failures += 1

func _flood(z: PlanetZone) -> PackedByteArray:
	var map := PackedByteArray()
	map.resize(z.n*z.n)
	var start := z.nearest_free_cell(z.cell_of(z.gate_pos+Vector3(0,0,10)))
	var q := PackedInt32Array([start.y*z.n+start.x])
	map[q[0]] = 1
	var i := 0
	# All zones have a sealed outer ring. Orthogonal moves give the same
	# connected components as AStarGrid2D's no-corner-cutting mode.
	while i<q.size():
		var idx := q[i]
		i += 1
		for next: int in [idx+1,idx-1,idx+z.n,idx-z.n]:
			if map[next] == 0 and z.solid[next] == 0 and z.occ[next] == 0:
				q.push_back(next)
				map[next] = 1
	return map

func _near(z: PlanetZone, map: PackedByteArray, p: Vector3, radius: float) -> bool:
	var c := z.cell_of(p)
	var count := ceili(radius / PlanetZone.CELL)
	for row in range(maxi(0,c.y-count),mini(z.n,c.y+count+1)):
		for col in range(maxi(0,c.x-count),mini(z.n,c.x+count+1)):
			if map[row*z.n+col] and Vector2(p.x,p.z).distance_to(Vector2((col+.5)*2.-z.half,(row+.5)*2.-z.half))<=radius:
				return true
	return false

func _check_ore(z: PlanetZone, map: PackedByteArray) -> void:
	var p: Vector3 = z.poi.crossing_mine
	_check(z.res_amount_near(p,"naquadah",8.) >= 1200.,z.id+" mineral vein")
	var slots := 0
	for dx in range(-6,7):
		for dy in range(-6,7):
			var c := z.cell_of(p)+Vector2i(dx,dy)
			if map[c.y*z.n+c.x] and z.can_place(DataDB.buildings["naq_mine"],c,"tauri")=="":
				slots += 1
	_check(slots>=2,z.id+" accessible mine sites "+str(slots))

func _test() -> void:
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG] = true
	GameState.flags[World.LIVING] = true
	var w := World.new()
	w.paused = true
	w.with_ui = false
	w.enable_ai = false
	add_child(w)
	var counts := {"spans":0,"caves":0,"ore":0}
	for z: PlanetZone in w.zone_list:
		if z.id in ["earth","area51"]:
			continue
		var map := _flood(z)
		var free := 0
		for i in map.size():
			if z.solid[i] == 0 and z.occ[i] == 0:
				free += 1
		var ratio := float(map.count(1))/free
		print(z.id,"  connected ", snappedf(ratio*100.,.1),"%  clear ",free, "  deposits ",z.resources.size())
		_check(ratio>.99,z.id+" disconnected ground")
		for rn: ResourceNode in z.resources:
			if rn.kind == "naquadah":
				_check(_near(z,map,rn.position,8.),z.id+" ore out of reach "+str(rn.position))
		for key: String in z.poi:
			if key.begins_with("naq"):
				_check(z.res_amount_near(z.poi[key],"naquadah",10.)>0., z.id+" empty deposit "+key+" at "+str(z.poi[key]))
			if key=="lake":
				continue
			var center: Vector3 = z.poi[key]
			# POI marks the centre, which may itself be a solid structure.
			var tolerance: float = {"pyramid":37.,"nagada":33.,"city":19.,"fortress":16.,"palace":18.,"outpost":14.,"base1":13.,"base2":13.,"spire":9.}.get(key,8.)
			_check(_near(z,map,center,tolerance),z.id+" unreachable "+key+" "+str(center))
			if key.begins_with("bridge") or key=="cave":
				var bridge := key.begins_with("bridge")
				counts["spans" if bridge else "caves"] += 1
				var along := Vector3.RIGHT if (z.id in ["heliopolis","nox","cimmeria"] or (key=="cave" and z.id=="tollan")) else Vector3.BACK
				var length := 14. if bridge else 5.
				_check(z.line_clear(center-along*length,center+along*length),z.id+" "+key+" continuous walkable span")
				_check(z.can_place(DataDB.buildings["barracks"],z.cell_of(center),"tauri")!="",z.id+" "+key+" cannot build on passage")
				if bridge:
					_check(z.height_at(center.x,center.z)>z.water_level+.2,z.id+" elevated crossing")
			if key=="crossing_mine":
				counts.ore += 1
				_check_ore(z,map)
		for a: Artifact in z.artifacts:
			_check(_near(z,map,a.position,4.),z.id+" artifact "+a.type+" out of reach at "+str(a.position))
		for site: Dictionary in w.digs.sites_of(z):
			_check(_near(z,map,site.pos,DigSites.STUDY_RADIUS),z.id+" dig out of reach")
		if not GameState.is_sanctuary(z.id):
			var legal := false
			for dx in range(-13,14,2):
				for dy in range(6,17,2):
					var c := z.cell_of(z.gate_pos)+Vector2i(dx,dy)
					if map[c.y*z.n+c.x] and z.can_place(DataDB.buildings.fob,c,"tauri")=="":
						legal = true
			_check(legal,z.id+" no viable gate base")
	_check(counts.spans>=10 and counts.ore==6 and counts.caves>=3,"new passages and ore totals")
	w.free()
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG] = true
	var original := PlanetZone.new()
	add_child(original)
	original.setup("abydos",1)
	_check(not original.poi.has("bridge") and not original.poi.has("crossing_mine") and original.water_level < -100.,"unversioned map remains dry")
	original.free()
	print("Living maps: ",checks," checks / ",failures," failures. ",counts)
	get_tree().quit(1 if failures else 0)
