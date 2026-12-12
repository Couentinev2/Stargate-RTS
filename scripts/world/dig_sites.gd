class_name DigSites
extends RefCounted
## Archaeology stays local to each site. Up to three idle researchers can
## cooperate. Work is retained when a squad has to withdraw.
const STUDY_TIME: float = 30.0
const STUDY_RADIUS: float = 7.0
const MAX_STUDENTS: int = 3
const TRANSLATION_WORK := 10.0
const TRANSLATION_BONUS := 25
const SKIP_ZONES: Array = ["earth", "area51"]

## The index is part of the save format. All yields must have a use in the
## expedition, including when materials and supplies are unlimited.
const FINDS: Array = [
	{"name":"Mur des constellations", "text":"La position des étoiles permet de superposer les relevés du MALP au plan gravé dans la roche.", "reward":"chart", "n":100},
	{"name":"Réserve scellée", "text":"Derrière un linteau effondré, les bâtisseurs ont dissimulé une réserve de naquadah raffiné.", "reward":"naquadah", "n":150},
	{"name":"Atelier des bâtisseurs", "text":"Les leviers portent encore des marques de réglage. Le génie transmet son relevé aux équipes sur place.", "reward":"xp", "n":250},
	{"name":"Entrepôt enseveli", "text":"Les jarres portent le sceau d’un percepteur goa’uld. Le tribut n’a jamais quitté l’entrepôt.", "reward":"naquadah", "n":100},
	{"name":"Salle des inscriptions", "text":"Trois récits d’une même bataille, en trois langues. L’équipe reconstitue les manœuvres des deux camps.", "reward":"xp", "n":400},
	{"name":"Observatoire en ruine", "text":"Une lentille fendue révèle des courbes de niveau gravées dans le dallage.", "reward":"chart", "n":100},
	{"name":"Reliquaire", "text":"Le métal qui tapisse la crypte est du naquadah. La dernière inscription date de plus de mille ans.", "reward":"naquadah", "n":200},
	{"name":"Carrière des bâtisseurs", "text":"Dans le chariot du contremaître, des éclats de minerai sont encore triés par pureté.", "reward":"naquadah", "n":125}]

var world: World
var sites: Array = []      # {zone, pos, progress, done, find, ambush, ambushed, node, label}

func setup(w: World) -> void:
	world = w
	var k: int = 0
	for z: PlanetZone in w.zone_list:
		if SKIP_ZONES.has(z.id):
			continue
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = hash("dig_" + z.id)
		var placed: Array = []
		for attempt: int in 80:
			if placed.size() >= 2:
				break
			var a: float = rng.randf() * TAU
			var r: float = rng.randf_range(55.0, maxf(60.0, minf(z.half - 24.0, 125.0)))
			var p: Vector3 = z.gate_pos + Vector3(cos(a), 0, sin(a)) * r
			if not z.in_bounds(p, 16.0) or z.pos_blocked(p) or z.height_at(p.x, p.z) < z.water_level + 0.6:
				continue
			var ok: bool = true
			# keep the approach in front of the gate clear: bases and formations use it
			if Vector3(cos(a), 0, sin(a)).dot(z.gate_dir) > 0.6:
				ok = false
			for q: Vector3 in placed:
				if q.distance_to(p) < 60.0:
					ok = false
			for key: String in z.poi:
				if z.poi[key] is Vector3 and (z.poi[key] as Vector3).distance_to(p) < 30.0:
					ok = false
			for b: Building in z.buildings:
				if b.position.distance_to(p) < 22.0:
					ok = false
			if not ok or _on_lane(z, p):
				continue
			placed.append(p)
			var s: Dictionary = {"zone": z, "pos": z.snap(p), "progress": 0.0, "done": false, "find": k % FINDS.size(),
				"number": placed.size(), "translation": 0.0, "reported": false, "rate": 0,
				"ambush": placed.size() == 2 and not GameState.is_sanctuary(z.id), "ambushed": false, "node": null, "label": null}
			k += 1
			sites.append(s)
			z.set_nobuild_disc(s["pos"], 4.0)
			if DisplayServer.get_name() != "headless":
				_build_visual(s)

func _on_lane(z: PlanetZone, p: Vector3) -> bool:
	var center := z.cell_of(p)
	for y in range(center.y - 2, center.y + 3):
		for x in range(center.x - 2, center.x + 3):
			if z.nobuild[y * z.n + x] == PlanetZone.ROAD:
				return true
	return false

func total() -> int:
	return sites.size()

func found() -> int:
	var c: int = 0
	for s: Dictionary in sites:
		if s["done"]:
			c += 1
	return c

func site_at(z: PlanetZone, p: Vector3, radius: float = 5.0) -> Dictionary:
	for s: Dictionary in sites:
		if s["zone"] == z and not s["done"] and known(s) and Vector2(p.x - s["pos"].x, p.z - s["pos"].z).length() <= radius:
			return s
	return {}

func sites_of(z: PlanetZone) -> Array:
	return sites.filter(func(s: Dictionary) -> bool: return s["zone"] == z)

static func known(site: Dictionary) -> bool:
	var z: PlanetZone = site.zone
	return z.reveal_all or z.is_explored_at(site.pos)

## A survey can ask for an uncharted site. Normal commands and the cursor may
## only use locations the team already knows about.
func nearest_study(z: PlanetZone, origin: Vector3, undiscovered: bool = false) -> Dictionary:
	var target := {}
	var best := INF
	for site: Dictionary in sites:
		if site.zone != z or site.done or (not undiscovered and not known(site)):
			continue
		var distance := Vector2(site.pos.x - origin.x, site.pos.z - origin.z).length_squared()
		if distance < best:
			target = site
			best = distance
	return target

## Stop outside the stone ring and within working distance. A* can return a
## partial path by default, so check a complete route from the gate instead.
func approach(site: Dictionary) -> Vector3:
	var z: PlanetZone = site.zone
	var pos: Vector3 = site.pos
	var start := z.nearest_free_cell(z.cell_of(z.gate_pos + z.gate_dir * 10.0))
	var facing := Vector2(z.gate_pos.x - pos.x, z.gate_pos.z - pos.z).angle()
	for i in 16:
		var angle := facing + (1.0 if i % 2 else -1.0) * ceilf(i * 0.5) * TAU / 16.0
		var p := z.snap(pos + Vector3(cos(angle), 0, sin(angle)) * 4.8)
		if not z.pos_blocked(p) and not z.astar.get_id_path(start, z.cell_of(p), false).is_empty():
			return p
	return z.nearest_free_pos(pos)

static func study_rate(u: Unit) -> int:
	if u.faction != "tauri" or not u.alive or u.in_transit or u.flying or u.probe:
		return 0
	match u.type_id:
		"sg_scholar": return 3
		"archaeologist": return 2
	return 1 if u.worker else 0

static func translated(site: Dictionary) -> bool:
	return float(site.translation) >= TRANSLATION_WORK

## Once a second. Don't let an engineer arriving first lock a better
## specialist out of the three available places.
func tick() -> void:
	for s: Dictionary in sites:
		var z: PlanetZone = s.zone
		var seen := known(s)
		if s.node != null:
			s.node.visible = seen
		if s.done:
			continue
		var crew: Array[Unit] = []
		for u: Unit in z.units_near(s.pos, STUDY_RADIUS):
			if u.zone == z and u.state == Unit.S.IDLE and u.stun_t <= 0.0 and study_rate(u) > 0:
				crew.append(u)
		if seen and not s.reported:
			s.reported = true
			if crew.is_empty() and z.is_visible_at(s.pos) and not z.reveal_all:
				EventBus.alert.emit("Vestiges sur %s · Envoyez un archéologue ou un ingénieur. Archives [F6]" % UiTheme.world_name(z.id), "discovery", z.id, s.pos)
		if crew.is_empty():
			if s.rate > 0:
				s.rate = 0
				_update_label(s)
			continue
		if crew.size() > MAX_STUDENTS:
			crew.sort_custom(func(a: Unit, b: Unit) -> bool: return study_rate(a) > study_rate(b))
		s.rate = 0
		var expert_work := 0
		for i in mini(crew.size(), MAX_STUDENTS):
			var u := crew[i]
			world.phase.break_phase(u)
			var rate := study_rate(u)
			s.rate += rate
			if rate > 1:
				expert_work += rate
			# Turn towards the inscription using normal idle steering.
			u.face_heading = atan2(s.pos.x - u.position.x, s.pos.z - u.position.z)
			if u.vis != null:
				u.vis.work(1.0)
				u.vis._work = 1.1
		if s.progress <= 0.0:
			EventBus.alert.emit("Fouilles sur %s · Protégez l’équipe pendant le relevé." % UiTheme.world_name(z.id), "info", z.id, s.pos)
		s.translation += minf(STUDY_TIME - float(s.progress), float(expert_work))
		s.progress = minf(STUDY_TIME, float(s.progress) + float(s.rate))
		if exposed(s) and float(s.progress) >= STUDY_TIME * 0.45:
			s.ambushed = true
			_ambush(s)
		if float(s.progress) >= STUDY_TIME:
			_complete(s)
		else:
			_update_label(s)

static func exposed(s: Dictionary) -> bool:
	if not s.ambush or s.ambushed:
		return false
	return GameState.owner_of(s.zone.id) not in ["tauri", "allied"] and not GameState.accord_active(s.zone.id)

func _ambush(s: Dictionary) -> void:
	var z: PlanetZone = s["zone"]
	var away: Vector3 = (s["pos"] - z.gate_pos)
	away.y = 0.0
	away = away.normalized().rotated(Vector3.UP, 0.9)
	var from: Vector3 = z.clamp_pos(s["pos"] + away * 46.0, 8.0)
	for i: int in 3:
		var j: Unit = world.spawn_unit("jaffa", "goauld", z, from + Vector3(float(i) * 2.0, 0, 0))
		j.order_move(s["pos"], false, true)
	EventBus.alert.emit("Une patrouille jaffa a repéré les fouilles sur %s ! Protégez l’équipe." % str(z.def.get("name", z.id)), "danger", z.id, from)

static func reward_text(s: Dictionary) -> String:
	var f: Dictionary = FINDS[int(s.find)]
	var text := ""
	match f.reward:
		"chart": text = "Terrain cartographié · +%d XP aux unités sur place" % f.n
		"xp": text = "+%d XP aux unités sur place" % f.n
		"naquadah": text = "+%d naquadah" % f.n
	if translated(s):
		text += " · Traduction +%d naquadah" % TRANSLATION_BONUS
	return text

func _complete(s: Dictionary) -> void:
	var z: PlanetZone = s.zone
	s.done = true
	s.rate = 0
	var f: Dictionary = FINDS[int(s.find)]
	if f.reward == "chart":
		# Reveal geography once. Enemy locations still require line of sight.
		z.fog_exp.fill(1)
		z.update_fog(z.active and not world.headless)
		if z.active and not world.headless:
			z._apply_visibility()
	if f.reward in ["chart","xp"]:
		for u: Unit in z.units:
			if u.alive and u.faction == "tauri" and not u.in_transit:
				u.gain_xp(float(f.n))
	var ore := int(f.n) if f.reward == "naquadah" else 0
	if translated(s):
		ore += TRANSLATION_BONUS
	if ore > 0:
		GameState.add_res("tauri", "naquadah", ore, false, "Archaeology")
	GameState.flags["digs_done"] = found()
	s.result = reward_text(s)
	EventBus.alert.emit("%s · %s. Rapport [F6]" % [f.name, s.result], "discovery", z.id, s.pos)
	Audio.play_ui("discovery")
	_update_label(s)

# ------------------------------------------------------------------ visuals

func _build_visual(s: Dictionary) -> void:
	var z: PlanetZone = s["zone"]
	var n: Node3D = Node3D.new()
	n.position = s["pos"]
	z.decor.add_child(n)
	const Offworld = preload("res://scripts/world/offworld.gd")
	var palette: Array = Offworld.LANDS[z.id]
	var stone := Kit.tmat("dig_"+z.id,palette[1],Color(palette[4]),.29)
	var rim := Kit.mat("dig_rim_"+z.id,Color(palette[3]),.44,.42)
	var inset := Kit.tmat("dig_glass","metal_plates",Color("#314051"),.52,.32,.57)
	var glyph := Kit.mat("dig_glyph", Color("#6fcfee"), .3, .28, Color("#71dafe"), 1.76)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(s["pos"]))
	# Two concentric survey rings and fallen sighting posts mark the limits of the site.
	Kit.cyl(n,3.52,.37,Vector3(0,-.09,0),stone,24,.94)
	for r: float in [1.7,2.41,3.1]:
		Kit.torus(n,r-.044,r+.044,Vector3.UP*.1,rim)
	for i in 24:
		var a := TAU*i/24.
		var p := Vector3(sin(a),0,cos(a))
		Kit.box(n,Vector3(.12,.044,.41),p*2.76+Vector3.UP*.118,rim,Vector3(0,rad_to_deg(a),0))
		if i%4 != 0:
			continue
		var h := rng.randf_range(.7,3.2)
		Kit.cyl(n,.59,.39,p*3.+Vector3.UP*.14,inset,8,.81)
		Kit.cyl(n,.424,h,p*3.+Vector3.UP*(.34+h*.5),stone,8,.74)
		Kit.cyl(n,.355,.08,p*3.+Vector3.UP*(.29+h),rim,8)
		Kit.cyl(n,.39,.153,p*3.+Vector3.UP*(.391+h),stone,8)
		if h > 2.1:
			Kit.sphere(n,.11,p*3.+Vector3.UP*(.53+h),glyph)
	var pivot := Node3D.new()
	n.add_child(pivot)
	pivot.rotation.y = rng.randf_range(-.42,.42)
	Kit.pyramid(pivot,2.4,.57,1.96,Vector3.UP*.35,stone,.78)
	Kit.box(pivot,Vector3(2.04,.14,1.65),Vector3.UP*.68,rim)
	# A broken armillary and a survey tablet give different profiles to the two digs.
	if int(s["find"]) % 2 == 0:
		Kit.torus(pivot,.85,1.01,Vector3.UP*1.86,inset,Vector3(86,0,0))
		Kit.torus(pivot,.77,.82,Vector3.UP*1.86,rim,Vector3(47,33,12))
		Kit.torus(pivot,.58,.62,Vector3.UP*1.86,glyph,Vector3(-32,40,-29))
		Kit.sphere(pivot,.22,Vector3.UP*1.86,glyph)
	else:
		Kit.box(pivot,Vector3(1.37,2.09,.44),Vector3.UP*1.65,inset)
		for i in 7:
			var p := Vector3(0,.92+.25*i,.242)
			for j in 4:
				Kit.box(pivot,Vector3(.169,.052,.052),p+Vector3((j-1.5)*.25,0,0),glyph,Vector3(0,0,rng.randi_range(-2,2)*38))
		Kit.pyramid(pivot,1.52,.53,.81,Vector3.UP*2.91,rim,.08)
	Kit.cyl(n,.32,2.,Vector3(1.42,.35,-1.6),stone,8,1.,Vector3(0,30,90))
	preload("res://scripts/world/static_detail.gd").flatten(n)
	preload("res://scripts/world/static_detail.gd").batch(n)
	# Six inlaid lights follow the reading of the inscription. The final
	# pattern remains lit as a visual record of a previously studied site.
	var lights: Array[MeshInstance3D] = []
	for i in 6:
		var angle := i * TAU / 6.0 + PI / 6.0
		var at := Vector3(sin(angle),0,cos(angle)) * 2.76 + Vector3.UP * .17
		var light := Kit.box(n,Vector3(.32,.064,.51),at,glyph,Vector3(0,rad_to_deg(angle),0))
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lights.append(light)
	s["lights"] = lights
	var l: Label3D = Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0011
	l.font = UiTheme.font_stencil()
	l.font_size = 20
	l.outline_size = 8
	l.modulate = Color(0.6, 0.85, 1.0)
	l.outline_modulate = Color(0.02, 0.05, 0.1, 0.9)
	l.position = Vector3(0, 4.2, 0)
	l.visibility_range_end = 138.0
	l.visibility_range_end_margin = 8.0
	n.add_child(l)
	n.visible = false
	s["node"] = n
	s["label"] = l
	_update_label(s)

func _update_label(s: Dictionary) -> void:
	if s["label"] == null:
		return
	var l: Label3D = s["label"]
	var lit_count := floori(float(s.progress) * 6.0 / STUDY_TIME)
	for i in 6:
		s.lights[i].visible = i < lit_count
	if s["done"]:
		l.text = "SITE ÉTUDIÉ"
		l.modulate = Color(0.6, 0.65, 0.7, 0.7)
	elif float(s["progress"]) > 0.0:
		var status := "%d s" % ceili((STUDY_TIME - float(s.progress)) / float(s.rate)) if s.rate > 0 else "EN PAUSE"
		l.text = "FOUILLES  %d %%  ·  %s" % [int(100.0 * float(s.progress) / STUDY_TIME), status]
		l.modulate = UiTheme.GOLD if s.rate > 0 else UiTheme.DIM
	else:
		l.text = "VESTIGES"

# ------------------------------------------------------------------ save / load

func save() -> Array:
	var out: Array = []
	for s: Dictionary in sites:
		out.append([float(s.progress), bool(s.done), bool(s.ambushed), float(s.translation), bool(s.reported), str(s.get("result",""))])
	return out

func restore(d: Array) -> void:
	for i: int in mini(d.size(), sites.size()):
		var s: Dictionary = sites[i]
		s["progress"] = float(d[i][0])
		s["done"] = bool(d[i][1])
		s["ambushed"] = bool(d[i][2])
		s.translation = float(d[i][3]) if d[i].size() > 3 else 0.0
		s.reported = bool(d[i][4]) if d[i].size() > 4 else known(s)
		if d[i].size() > 5 and not str(d[i][5]).is_empty():
			s.result = str(d[i][5])
		else:
			s.erase("result")
		s.rate = 0
		_update_label(s)
