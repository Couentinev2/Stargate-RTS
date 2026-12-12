class_name DigSites
extends RefCounted
## Archaeology: ruins scattered on the worlds beyond the gate. Engineers (the scientists) standing at
## a site study it; soldiers keep them alive while they do. Each finished study is a discovery:
## a find for the Archive and a reward. Some sites draw a Jaffa patrol while the team is busy.

const STUDY_TIME: float = 30.0        # seconds of one engineer's work
const STUDY_RADIUS: float = 7.0
const MAX_STUDENTS: int = 3
const SKIP_ZONES: Array = ["earth", "area51"]

## Original flavour text. reward: reveal (map of the planet), naquadah / materials / supplies, or
## xp (everyone on the planet learns from it).
const FINDS: Array = [
	{"name": "Wall of star charts", "text": "A wall of carved constellations. Matched to our sky, it maps this whole world.", "reward": "reveal"},
	{"name": "Sealed ore vault", "text": "Behind a fallen lintel, a vault of refined naquadah left by whoever built this place.", "reward": "naquadah", "n": 150},
	{"name": "Builder's workshop", "text": "Stone benches, metal tools and ingots, all still usable.", "reward": "materials", "n": 250},
	{"name": "Buried storehouse", "text": "Sealed jars and crates under the sand. Most of the contents kept.", "reward": "supplies", "n": 250},
	{"name": "Hall of inscriptions", "text": "Rows of text in three scripts. The team reads the battle accounts and learns from them.", "reward": "xp"},
	{"name": "Fallen observatory", "text": "A cracked lens and a ring of sighting stones. Their alignment charts the land around.", "reward": "reveal"},
	{"name": "Reliquary", "text": "A small chamber lined with naquadah plates, untouched for a thousand years.", "reward": "naquadah", "n": 200},
	{"name": "Quarry of the builders", "text": "Cut blocks stacked and never used. Good stone, and easy to carry off.", "reward": "materials", "n": 300}]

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
			if not ok:
				continue
			placed.append(p)
			var s: Dictionary = {"zone": z, "pos": z.snap(p), "progress": 0.0, "done": false, "find": k % FINDS.size(),
				"ambush": placed.size() == 2 and not GameState.is_sanctuary(z.id), "ambushed": false, "node": null, "label": null}
			k += 1
			sites.append(s)
			z.set_nobuild_disc(s["pos"], 4.0)
			if DisplayServer.get_name() != "headless":
				_build_visual(s)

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
		if s["zone"] == z and not s["done"] and Vector2(p.x - s["pos"].x, p.z - s["pos"].z).length() <= radius:
			return s
	return {}

func sites_of(z: PlanetZone) -> Array:
	return sites.filter(func(s: Dictionary) -> bool: return s["zone"] == z)

## Once a second.
func tick() -> void:
	for s: Dictionary in sites:
		var z: PlanetZone = s["zone"]
		if s["node"] != null:
			(s["node"] as Node3D).visible = z.reveal_all or z.is_explored_at(s["pos"])
		if s["done"]:
			continue
		var students: int = 0
		for u: Unit in z.units_near(s["pos"], STUDY_RADIUS):
			if u.alive and u.faction == "tauri" and u.worker and u.state == Unit.S.IDLE and students < MAX_STUDENTS:
				students += 1
				if u.vis != null:
					u.vis.work(1.0)
					u.vis._work = 1.1
		if students == 0:
			continue
		if s["progress"] <= 0.0:
			EventBus.alert.emit("The engineers begin to study the ruins on %s. Keep them safe." % str(z.def.get("name", z.id)), "info", z.id, s["pos"])
		s["progress"] = float(s["progress"]) + float(students)
		if s["ambush"] and not s["ambushed"] and float(s["progress"]) >= STUDY_TIME * 0.45:
			s["ambushed"] = true
			_ambush(s)
		_update_label(s)
		if float(s["progress"]) >= STUDY_TIME:
			_complete(s)

func _ambush(s: Dictionary) -> void:
	var z: PlanetZone = s["zone"]
	var away: Vector3 = (s["pos"] - z.gate_pos)
	away.y = 0.0
	away = away.normalized().rotated(Vector3.UP, 0.9)
	var from: Vector3 = z.clamp_pos(s["pos"] + away * 46.0, 8.0)
	for i: int in 3:
		var j: Unit = world.spawn_unit("jaffa", "goauld", z, from + Vector3(float(i) * 2.0, 0, 0))
		j.order_move(s["pos"], false, true)
	EventBus.alert.emit("A Jaffa patrol has seen the dig on %s! Defend the engineers." % str(z.def.get("name", z.id)), "danger", z.id, from)

func _complete(s: Dictionary) -> void:
	var z: PlanetZone = s["zone"]
	s["done"] = true
	var f: Dictionary = FINDS[int(s["find"])]
	var gain: String = ""
	match str(f["reward"]):
		"reveal":
			z.reveal_all = true
			gain = "The whole of %s is mapped." % str(z.def.get("name", z.id))
		"xp":
			for u: Unit in z.units:
				if u.alive and u.faction == "tauri":
					u.gain_xp(400.0)
			gain = "Everyone on the planet gains experience."
		_:
			GameState.add_res("tauri", str(f["reward"]), float(f["n"]), false, "Archaeology")
			gain = "+%d %s." % [int(f["n"]), str(f["reward"]).capitalize()]
	GameState.flags["digs_done"] = found()
	EventBus.alert.emit("Discovery (%d of %d): %s. %s %s" % [found(), total(), str(f["name"]), str(f["text"]), gain], "discovery", z.id, s["pos"])
	Audio.play_ui("discovery")
	_update_label(s)

# ------------------------------------------------------------------ visuals

func _build_visual(s: Dictionary) -> void:
	var z: PlanetZone = s["zone"]
	var n: Node3D = Node3D.new()
	n.position = s["pos"]
	z.decor.add_child(n)
	var stone: Material = Kit.tmat("dig_stone", "sandstone_blocks", Color(0.78, 0.74, 0.66), 0.3)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(str(s["pos"]))
	# a ring of broken pillars around a cracked floor and a carved slab
	Kit.cyl(n, 3.4, 0.16, Vector3(0, 0.05, 0), stone, 10)
	for i: int in 6:
		var a: float = TAU * float(i) / 6.0 + 0.3
		var h: float = rng.randf_range(0.7, 3.2)
		var p: Vector3 = Vector3(cos(a) * 3.0, h * 0.5, sin(a) * 3.0)
		Kit.cyl(n, 0.34, h, p, stone, 8)
		Kit.box(n, Vector3(0.9, 0.2, 0.9), Vector3(p.x, 0.12, p.z), stone)
		if h > 2.6:
			Kit.box(n, Vector3(0.95, 0.24, 0.95), Vector3(p.x, h + 0.1, p.z), stone)
	Kit.cyl(n, 0.32, 2.0, Vector3(1.2, 0.3, -1.6), stone, 8, 1.0, Vector3(0, 30, 90))
	Kit.box(n, Vector3(1.5, 2.0, 0.3), Vector3(0, 1.0, -0.4), stone, Vector3(-8, 15, 0))
	var glyph: Material = Kit.mat("dig_glyph", Color(0.5, 0.8, 1.0), 0.3, 0.0, Color(0.35, 0.7, 1.0), 2.2)
	for r: int in 3:
		for c: int in 3:
			Kit.box(n, Vector3(0.16, 0.2, 0.04), Vector3(-0.42 + float(c) * 0.42, 0.55 + float(r) * 0.5, -0.2).rotated(Vector3.UP, deg_to_rad(15.0)), glyph, Vector3(-8, 15, 0))
	var l: Label3D = Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0011
	l.font = UiTheme.font_stencil()
	l.font_size = 18
	l.outline_size = 6
	l.modulate = Color(0.6, 0.85, 1.0)
	l.outline_modulate = Color(0.02, 0.05, 0.1, 0.9)
	l.position = Vector3(0, 4.2, 0)
	n.add_child(l)
	n.visible = false
	s["node"] = n
	s["label"] = l
	_update_label(s)

func _update_label(s: Dictionary) -> void:
	if s["label"] == null:
		return
	var l: Label3D = s["label"]
	if s["done"]:
		l.text = "STUDIED"
		l.modulate = Color(0.6, 0.65, 0.7, 0.7)
	elif float(s["progress"]) > 0.0:
		l.text = "RUINS  %d%%" % int(100.0 * float(s["progress"]) / STUDY_TIME)
	else:
		l.text = "RUINS"

# ------------------------------------------------------------------ save / load

func save() -> Array:
	var out: Array = []
	for s: Dictionary in sites:
		out.append([float(s["progress"]), bool(s["done"]), bool(s["ambushed"])])
	return out

func restore(d: Array) -> void:
	for i: int in mini(d.size(), sites.size()):
		var s: Dictionary = sites[i]
		s["progress"] = float(d[i][0])
		s["done"] = bool(d[i][1])
		s["ambushed"] = bool(d[i][2])
		_update_label(s)
