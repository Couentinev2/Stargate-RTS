class_name World
extends Node3D
## The whole simulated galaxy: five PlanetZones, the gate network, economy trickles, discovery, ownership and win/loss.

var artifacts: Array = []
var _art_t: float = 0.0
var zones: Dictionary = {}
var zone_list: Array = []
var active_zone: PlanetZone = null
var cam: RtsCamera = null
var sun: DirectionalLight3D
var world_env: WorldEnvironment
var ai: AIDirector = null
var controller: Node = null
var hud: Node = null
var headless: bool = false
var paused: bool = false      # menus and modal screens
var user_paused: bool = false # P key
const SPEEDS: Array = [0.5, 1.0, 1.5, 2.0]
var speed: float = 1.0
const AUTOSAVE_EVERY: float = 300.0
var next_autosave_t: float = 0.0
var sim_steps: int = 1
var fixed_dt: float = 0.0
var enable_ai: bool = true
## Set for the guided "Episode 1" mission (GameState.flags["tutorial_mode"] before the world is created).
var tutorial: Tutorial = null
var with_ui: bool = true
var dial_queue: Array = []      # [from, to, faction]
var last_alert_zone: String = ""
var last_alert_pos: Vector3 = Vector3.ZERO
var loss_timer: float = 0.0
var _sec_t: float = 0.0
var _poi_t: float = 0.0
var _attack_alert_t: Dictionary = {}
var _iris_alert_t: float = -100.0
var abydos_raid_seen: bool = false
var abydos_raid_clear_t: float = 0.0
const HAMMER_RANGE: float = 60.0   # Thor's Hammer covers the gate valley of Cimmeria
const NOX_HEAL: float = 12.0       # hp per second for Tau'ri on the Nox world
const PERSUADE_HP: float = 0.35     # enemy Jaffa below this share of health can be talked round
const PERSUADE_RANGE: float = 9.0
const PERSUADE_CHANCE: float = 0.2  # per second, per wounded Jaffa in range of a Free Jaffa
var orbital: Orbital = null
var weather: Weather = null
var load_data: Dictionary = {}   # set before add_child to rebuild a saved game
var transits: Array = []        # [unit, dest zone id, seconds left]: SGC <-> Area 51 transport
const TRANSPORT_TIME: float = 30.0
const ABYDOS_TRADE: float = 45.0   # naquadah per minute from the Abydos alliance
const KINSEY_TIME: float = 300.0   # seconds the Goa'uld must hold every world before the program is shut down

func _ready() -> void:
	headless = GameState.headless
	GameState.world = self
	if not load_data.is_empty():
		SaveGame.apply_game_state(load_data)
	world_env = WorldEnvironment.new()
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 220.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.2
	sun.light_angular_distance = 0.8
	add_child(sun)
	var idx: int = 0
	for id: String in DataDB.zone_ids:
		var z: PlanetZone = PlanetZone.new()
		add_child(z)
		z.setup(id, idx)
		zones[id] = z
		zone_list.append(z)
		idx += 1
	if GameState.flags.has("tutorial_mode"):
		tutorial = Tutorial.new(self)
		enable_ai = false
	if load_data.is_empty():
		if tutorial != null:
			tutorial.spawn_start()
		else:
			_spawn_start()
	_spawn_artifact_sites(not load_data.is_empty())
	digs = DigSites.new()
	digs.setup(self)
	orbital = Orbital.new()
	orbital.name = "Orbital"
	add_child(orbital)
	orbital.setup(self)
	weather = Weather.new()
	weather.name = "Weather"
	add_child(weather)
	weather.setup(self)
	cam = RtsCamera.new()
	add_child(cam)
	cam.setup(self)
	ai = AIDirector.new()
	ai.setup(self)
	if not load_data.is_empty():
		SaveGame.restore(self, load_data)
	for f: String in ["tauri", "goauld"]:
		recompute_pop(f)
	for z: PlanetZone in zone_list:
		update_ownership(z, true)
	set_active_zone(str(load_data.get("active", "earth")))
	if load_data.has("cam"):
		cam.focus = load_data["cam"]["focus"]
		cam.yaw = float(load_data["cam"]["yaw"])
		cam.dist = float(load_data["cam"]["dist"])
		cam._t_dist = cam.dist
		cam._t_focus = cam.focus
		cam._t_yaw = cam.yaw
	load_data = {}
	if with_ui and not headless:
		controller = PlayerController.new()
		add_child(controller)
		controller.setup(self)
		hud = Hud.new()
		add_child(hud)
		hud.setup(self, controller)
	EventBus.alert.connect(_on_alert)
	EventBus.age_changed.connect(_on_age_changed)
	Settings.changed.connect(apply_graphics)
	apply_graphics()

func _exit_tree() -> void:
	# the tutorial holds the auto-iris off until its last step; never leave the player's setting changed
	if tutorial != null and tutorial._iris_saved:
		Settings.iris_auto = true

# ------------------------------------------------------------------ setup

func _spawn_start() -> void:
	var earth: PlanetZone = zones["earth"]
	place_near("sgc_command", "tauri", earth, earth.poi["command"], true)
	for i: int in 5:
		spawn_unit("engineer", "tauri", earth, Vector3(-9.0 + float(i) * 2.2, 0, 9.0))
	for i: int in 4:
		spawn_unit("rifleman", "tauri", earth, Vector3(-4.0 + float(i) * 2.2, 0, 13.0))
	var ch: PlanetZone = zones["chulak"]
	place_near("palace", "goauld", ch, ch.poi["palace"], true)
	place_near("training_grounds", "goauld", ch, ch.poi["base1"], true)
	place_near("slave_quarters", "goauld", ch, ch.poi["base2"], true)
	place_near("slave_quarters", "goauld", ch, ch.poi["base2"] + Vector3(10, 0, 0), true)
	place_near("storehouse", "goauld", ch, ch.poi["base1"] + Vector3(-18, 0, -14), true)
	place_near("goauld_mine", "goauld", ch, ch.poi["naq1"] + Vector3(12, 0, 10), true)
	place_near("staff_cannon", "goauld", ch, ch.gate_pos + Vector3(-17, 0, 14), true)
	place_near("staff_cannon", "goauld", ch, ch.gate_pos + Vector3(17, 0, 14), true)
	for i: int in 8:
		spawn_unit("slave", "goauld", ch, ch.poi["palace"] + Vector3(-10.0 + float(i) * 2.5, 0, 22.0))
	for i: int in 6:
		spawn_unit("jaffa", "goauld", ch, ch.gate_pos + Vector3(-8.0 + float(i) * 3.0, 0, 22.0))
	for i: int in 2:
		spawn_unit("serpent", "goauld", ch, ch.poi["palace"] + Vector3(-3.0 + float(i) * 6.0, 0, 20.0))
	var tl: PlanetZone = zones["tollan"]
	place_near("garrison", "goauld", tl, tl.poi["outpost"], true)
	place_near("storehouse", "goauld", tl, tl.poi["naq1"] + Vector3(-12, 0, -4), true)
	place_near("goauld_mine", "goauld", tl, tl.poi["naq1"] + Vector3(-10, 0, 6), true)
	place_near("staff_cannon", "goauld", tl, tl.poi["naq1"] + Vector3(-4, 0, -12), true)
	place_near("staff_cannon", "goauld", tl, tl.poi["outpost"] + Vector3(-14, 0, -10), true)
	place_near("staff_cannon", "goauld", tl, tl.poi["outpost"] + Vector3(4, 0, -16), true)
	for i: int in 4:
		spawn_unit("slave", "goauld", tl, tl.poi["outpost"] + Vector3(8.0 + float(i) * 2.0, 0, 12.0))
	for i: int in 6:
		spawn_unit("jaffa", "goauld", tl, tl.poi["outpost"] + Vector3(-8.0 + float(i) * 2.5, 0, -12.0))
	spawn_unit("serpent", "goauld", tl, tl.poi["outpost"] + Vector3(0, 0, -14.0))
	# Heru'ur's domain: a rival System Lord's fortress, held for the Goa'uld side
	if zones.has("heruur"):
		var hz: PlanetZone = zones["heruur"]
		place_near("garrison", "goauld", hz, hz.poi["fortress"], true)
		place_near("slave_quarters", "goauld", hz, hz.poi["base1"], true)
		place_near("storehouse", "goauld", hz, hz.poi["base2"], true)
		place_near("goauld_mine", "goauld", hz, hz.poi["naq1"] + Vector3(10, 0, 4), true)
		place_near("staff_cannon", "goauld", hz, hz.gate_pos + Vector3(-16, 0, -12), true)
		place_near("staff_cannon", "goauld", hz, hz.gate_pos + Vector3(16, 0, -12), true)
		for i: int in 4:
			spawn_unit("slave", "goauld", hz, hz.poi["base1"] + Vector3(-4.0 + float(i) * 2.5, 0, 10.0))
		for i: int in 8:
			var hg: Unit = spawn_unit("horus_guard", "goauld", hz, hz.poi["fortress"] + Vector3(-9.0 + float(i) * 2.6, 0, 18.0))
			hg.stance = Unit.STANCE_DEFENSIVE

func spawn_unit(type: String, faction: String, z: PlanetZone, p: Vector3) -> Unit:
	var u: Unit = Unit.new()
	z.ent_root.add_child(u)
	u.setup(z, type, faction, z.nearest_free_pos(p) if not bool(DataDB.units[type].get("flying", false)) else p)
	GameState.factions[faction]["pop"] = int(GameState.factions[faction]["pop"]) + u.pop
	if faction == "tauri" and TEAM_TYPES.has(type):
		assign_team(u)
	return u

var digs: DigSites
const TEAM_TYPES: Array = ["rifleman", "heavy", "missile"]
const TEAM_SIZE: int = 4
var _team_t: float = 0.0

## Tau'ri soldiers serve in field teams of four. A new soldier fills a short team on the same
## planet, else founds the lowest free team number.
func assign_team(u: Unit) -> void:
	var count: Dictionary = {}
	var here: Dictionary = {}
	for o: Unit in all_units("tauri"):
		if o != u and o.alive and o.team > 0:
			count[o.team] = int(count.get(o.team, 0)) + 1
			if o.zone == u.zone:
				here[o.team] = true
	var best: int = 0
	for t: int in here:
		if int(count[t]) < TEAM_SIZE and (best == 0 or t < best):
			best = t
	if best == 0:
		best = 1
		while count.has(best):
			best += 1
	u.team = best
	_team_t = 0.0

## Anyone on foot can serve in a team: soldiers, engineers, Free Jaffa, allied militia.
static func can_team(u: Unit) -> bool:
	return u.alive and u.faction == "tauri" and not u.probe and not bool(u.def.get("flying", false))

## The player's own mix: the given people become one new team (lowest free number). Returns the number.
func form_team(units: Array) -> int:
	var members: Array = units.filter(func(u: Unit) -> bool: return can_team(u))
	if members.is_empty():
		return 0
	var used: Dictionary = {}
	for o: Unit in all_units("tauri"):
		if o.alive and o.team > 0 and not members.has(o):
			used[o.team] = true
	var n: int = 1
	while used.has(n):
		n += 1
	for m: Unit in members:
		m.team = n
	_refresh_team_tags()
	return n

func team_members(team: int) -> Array:
	var out: Array = []
	for o: Unit in all_units("tauri"):
		if o.alive and o.team == team:
			out.append(o)
	return out

## Once a second: the senior member of each team (highest rank, then oldest) carries its tag.
func _refresh_team_tags() -> void:
	var lead: Dictionary = {}
	var us: Array = all_units("tauri")
	for o: Unit in us:
		if not o.alive or o.team <= 0:
			continue
		var l: Unit = lead.get(o.team)
		if l == null or o.rank > l.rank or (o.rank == l.rank and o.uid < l.uid):
			lead[o.team] = o
	for o2: Unit in us:
		if o2.team > 0:
			o2.show_team_tag(lead.get(o2.team) == o2)

func place_building(type: String, faction: String, z: PlanetZone, cell: Vector2i, prebuilt: bool) -> Building:
	var b: Building = Building.new()
	z.ent_root.add_child(b)
	b.setup(z, type, faction, cell, prebuilt)
	return b

## Find the closest valid cell to `p` (terrain / overlap rules only) and place the building there.
func place_near(type: String, faction: String, z: PlanetZone, p: Vector3, prebuilt: bool, strict: bool = false) -> Building:
	var c: Vector2i = find_site(type, faction, z, p, strict)
	if c.x < 0:
		return null
	return place_building(type, faction, z, c, prebuilt)

func find_site(type: String, faction: String, z: PlanetZone, p: Vector3, strict: bool) -> Vector2i:
	var bdef: Dictionary = DataDB.buildings[type]
	var c0: Vector2i = z.cell_of(p)
	for r: int in range(0, 26):
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c: Vector2i = c0 + Vector2i(dx, dy)
				var err: String = z.can_place(bdef, c, faction)
				if err == "" or (not strict and (err.begins_with("Must be") or err.begins_with("Only one") or err.begins_with("Can only"))):
					return c
	return Vector2i(-1, -1)

# ------------------------------------------------------------------ active planet / rendering

func set_active_zone(id: String) -> void:
	if not zones.has(id):
		return
	if active_zone != null:
		if active_zone.id == id:
			return
		cam.store_focus()
		active_zone.set_active(false)
	active_zone = zones[id]
	active_zone.set_active(true)
	var p: Dictionary = active_zone.env_preset
	world_env.environment = p["env"]
	sun.rotation_degrees = p["sun_rot"]
	sun.light_color = p["sun_color"]
	sun.light_energy = float(p["sun_energy"])
	sun.shadow_enabled = bool(p["shadow"]) and Settings.graphics > 0
	Audio.active_zone = id
	Audio.loops_stop_all()
	Audio.set_ambient("desert" if active_zone.biome == "nevada" else active_zone.biome)
	cam.set_zone(active_zone)
	EventBus.active_zone_changed.emit(id)

func apply_graphics() -> void:
	var g: int = Settings.graphics
	for z: PlanetZone in zone_list:
		var e: Environment = z.env_preset["env"]
		e.ssao_enabled = g >= 1
		e.ssil_enabled = g >= 2
		e.volumetric_fog_enabled = g >= 2 and z.biome != "bunker"
		e.sdfgi_enabled = g >= 3 and z.biome != "bunker"
		e.glow_enabled = true
	sun.shadow_enabled = g > 0 and active_zone != null and bool(active_zone.env_preset["shadow"])
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if g >= 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

# ------------------------------------------------------------------ simulation

var prof_sim_us: int = 0

func _process(delta: float) -> void:
	if paused or user_paused or GameState.over:
		return
	var dt: float = fixed_dt if fixed_dt > 0.0 else minf(delta, 0.1)
	# game speed: scale the step, split into sub-steps of at most 0.1 s so fast speed stays stable
	var total: float = dt * speed
	var sub: int = maxi(1, ceili(total / 0.1 - 0.001))
	for i: int in sim_steps * sub:
		var t0: int = Time.get_ticks_usec()
		sim_tick(total / float(sub))
		prof_sim_us += Time.get_ticks_usec() - t0
		if GameState.over:
			break
	if cam != null:
		Audio.listener_pos = cam.focus
	# autosave every 5 minutes of game time (only in a real game with UI)
	if with_ui and not headless and GameState.time >= next_autosave_t:
		if next_autosave_t > 0.0:
			SaveGame.write(self, "autosave")
		next_autosave_t = (floorf(GameState.time / AUTOSAVE_EVERY) + 1.0) * AUTOSAVE_EVERY

func sim_tick(dt: float) -> void:
	GameState.time += dt
	for z: PlanetZone in zone_list:
		z.tick(dt, headless)
	if enable_ai and ai != null:
		ai.tick(dt)
	if tutorial != null:
		tutorial.tick(dt)
	_sec_t += dt
	if _sec_t >= 1.0:
		_sec_t -= 1.0
		_second()
	_poi_t += dt
	if _poi_t >= 0.5:
		_poi_t = 0.0
		_check_pois()
	for a: Artifact in artifacts.duplicate():
		if a.alive:
			a.tick(dt)
	_tick_transits(dt)
	orbital.tick(dt)
	_art_t += dt
	if _art_t >= 1.0:
		_art_t = 0.0
		_artifact_ai()

func _second() -> void:
	GameState.roll_income()
	# Abydonian trade: once allied, Nagada ships naquadah through the gate while the Goa'uld don't hold Abydos
	if GameState.flags.has("abydos_allied") and GameState.owner_of("abydos") != "goauld":
		GameState.add_res("tauri", "naquadah", ABYDOS_TRADE / 60.0, false, "Abydonian trade")
	# planet control bonuses (Abydos counts when allied too)
	for id: String in zones:
		var bf: String = GameState.bonus_faction(id)
		if bf == "":
			continue
		var bonus: Dictionary = DataDB.planets[id].get("bonus", {})
		for k: String in bonus:
			if GameState.RES.has(k):
				GameState.add_res(bf, k, float(bonus[k]) / 60.0, false, "Planet bonus: " + str(DataDB.planets[id]["name"]))
	# loss by Senator Kinsey: Goa'uld hold every offworld planet
	var all_g: bool = true
	for id: String in zones:
		if id != "earth" and not GameState.is_sub(id) and not GameState.is_sanctuary(id) and not bool(DataDB.planets[id].get("no_kinsey", false)) and GameState.owner_of(id) != "goauld":
			all_g = false
	if all_g:
		loss_timer += 1.0
		if int(loss_timer) == 1:
			EventBus.alert.emit("Apophis holds every world! Senator Kinsey moves to shut the program down in 5 minutes.", "danger", "earth", Vector3.ZERO)
		if loss_timer >= KINSEY_TIME:
			GameState.end_game(false, "The Goa'uld held every world for too long. Senator Kinsey has the Stargate program shut down.")
	else:
		loss_timer = 0.0
	_check_alliance()
	_persuade()
	_refresh_team_tags()
	digs.tick()
	_world_powers()

func _check_pois() -> void:
	var ab: PlanetZone = zones["abydos"]
	if not GameState.flags.has("cartouche"):
		for u: Unit in ab.units_near(ab.snap(ab.poi["cartouche"]), 11.0):
			if u.faction == "tauri" and not u.probe:
				GameState.flags["cartouche"] = true
				EventBus.alert.emit("The Abydos cartouche! Our linguist's notes match these glyphs. \"Translate the Cartouche\" unlocked at the Research Lab.", "discovery", "abydos", ab.poi["cartouche"])
				GameState.discover("tollan", GameState.STAGE_KNOWN, "A cartouche address has been decoded!")
				break
	var he: PlanetZone = zones["heliopolis"]
	if not GameState.flags.has("ruins"):
		for u: Unit in he.units_near(he.snap(he.poi["ruins"]), 13.0):
			if u.faction == "tauri" and not u.probe:
				GameState.flags["ruins"] = true
				GameState.add_res("tauri", "naquadah", 200.0, false, "Heliopolis salvage")
				GameState.discover("cimmeria", GameState.STAGE_KNOWN, "The meeting hall lists a world under Asgard protection.")
				EventBus.alert.emit("The meeting hall of the four races! Salvaged +200 Naquadah from the ruins.", "discovery", "heliopolis", he.poi["ruins"])
				Audio.play_ui("discovery")
				break

func _check_alliance() -> void:
	if GameState.flags.has("abydos_allied"):
		return
	var ab: PlanetZone = zones["abydos"]
	if not ab.has_command("tauri"):
		return
	var hostile: int = ab.count_units("goauld", true)
	if hostile > 0:
		abydos_raid_seen = true
		abydos_raid_clear_t = 0.0
	elif abydos_raid_seen:
		abydos_raid_clear_t += 1.0
		if abydos_raid_clear_t >= 8.0:
			ally_abydos("You drove Apophis's raiders from Abydos.")

## The Tau'ri took a world from the Goa'uld: its slaves are freed (they join as militia), and on a
## Jaffa world the Jaffa may now rally to a Rebel Jaffa Camp.
func liberate(z: PlanetZone) -> void:
	if GameState.flags.has("freed_" + z.id):
		return
	GameState.flags["freed_" + z.id] = true
	var freed: int = 0
	for u: Unit in z.units.duplicate():
		if u.alive and u.faction == "goauld" and u.type_id == "slave":
			var m: Unit = convert_unit(u, "militia", "tauri")
			m.tier_name = "Freed slave"
			freed += 1
	var pname: String = str(DataDB.planets[z.id]["name"])
	var msg: String = "%s is liberated!" % pname
	if freed > 0:
		msg += " %d slaves are freed and take up arms with you." % freed
	if bool(DataDB.planets[z.id].get("jaffa_world", false)):
		GameState.flags["jaffa_freed"] = true
		msg += " Its Jaffa may now join you: build a Rebel Jaffa Camp here (Engineers, J)."
	EventBus.alert.emit(msg, "discovery", z.id, z.gate_pos)
	Audio.play_ui("discovery")

## Swap a unit for another type / faction in place (defection, freed slaves). Keeps its health ratio.
func convert_unit(u: Unit, type: String, faction: String) -> Unit:
	var z: PlanetZone = u.zone
	var p: Vector3 = u.position
	var ratio: float = clampf(u.hp / maxf(1.0, u.max_hp), 0.2, 1.0)
	u.alive = false
	u.set_selected(false)
	z.units.erase(u)
	u.queue_free()
	var n: Unit = spawn_unit(type, faction, z, Vector3(p.x, 0, p.z))
	n.hp = n.max_hp * ratio
	recompute_pop("tauri")
	recompute_pop("goauld")
	return n

## Free Jaffa (and the First Prime) talk badly wounded enemy Jaffa into joining: lore's "the gods are false".
func _persuade() -> void:
	for z: PlanetZone in zone_list:
		var talkers: Array = []
		for u: Unit in z.units:
			if u.alive and u.faction == "tauri" and (u.type_id == "jaffa" or u.type_id == "free_jaffa"):
				talkers.append(u)
		if talkers.is_empty():
			continue
		for e: Unit in z.units.duplicate():
			if not e.alive or e.faction != "goauld" or e.type_id != "jaffa" or e.hp > e.max_hp * PERSUADE_HP:
				continue
			for t: Unit in talkers:
				if t.flat_dist(e.position) <= PERSUADE_RANGE:
					if randf() < PERSUADE_CHANCE:
						var n: Unit = convert_unit(e, "free_jaffa", "tauri")
						n.order_stop()
						GameState.factions["tauri"]["stats"]["recruited"] = int(GameState.factions["tauri"]["stats"].get("recruited", 0)) + 1
						if not GameState.flags.has("first_persuaded"):
							GameState.flags["first_persuaded"] = true
							EventBus.alert.emit("A wounded Jaffa lowers his staff: \"Apophis did not save me.\" He joins the Free Jaffa.", "discovery", z.id, n.position)
					break

func ally_abydos(why: String) -> void:
	if GameState.flags.has("abydos_allied"):
		return
	GameState.flags["abydos_allied"] = true
	var ab: PlanetZone = zones["abydos"]
	var np: Vector3 = ab.poi["nagada"] + Vector3(-34, 0, -8)
	var b: Building = place_near("nagada_gate", "neutral", ab, np, true)
	if b != null:
		b.dropoff_allied = true
		b.seen = true
		b.visible = true
	for i: int in 6:
		var u: Unit = spawn_unit("militia", "tauri", ab, np + Vector3(float(i % 3) * 2.5 - 2.5, 0, -4.0 - float(i / 3) * 2.5))
		u.stance = Unit.STANCE_DEFENSIVE
	update_ownership(ab)
	EventBus.alert.emit("%s The Abydonians of Nagada join you: naquadah tribute, militia, and Nagada accepts deliveries." % why, "discovery", "abydos", np)
	Audio.play_ui("discovery")

func gift_abydos() -> String:
	if GameState.flags.has("abydos_allied"):
		return "Abydos is already allied"
	if not (zones["abydos"] as PlanetZone).has_command("tauri"):
		return "Build a Forward Operating Base on Abydos first"
	# supplies are no object for Earth; what Nagada needs is someone who can speak with them
	if not GameState.flags.has("research_translate_cartouche") and not GameState.flags.has("research_alien_languages"):
		return "Nobody can speak with the Abydonians yet: translate the cartouche or research Alien Languages"
	ally_abydos("Medicine, food and tools arrive through the gate, and this time someone can explain why.")
	return ""

# ------------------------------------------------------------------ gate network

func can_dial(from: String, to: String, faction: String) -> String:
	if from == to:
		return "That is this gate's own address."
	if not zones.has(to):
		return "Chevron seven will not lock."
	if faction == "tauri" and GameState.stage(to) < GameState.STAGE_KNOWN:
		return "Chevron seven will not lock."
	return ""

## Start (or queue) a wormhole. Returns "" on success, "busy" if queued, or an error message.
func dial(from: String, to: String, faction: String) -> String:
	var err: String = can_dial(from, to, faction)
	if err != "":
		return err
	var g1: Stargate = zones[from].gate
	var g2: Stargate = zones[to].gate
	if g1.is_busy() or g2.is_busy():
		for q: Array in dial_queue:
			if str(q[0]) == from and str(q[1]) == to and str(q[2]) == faction:
				return "busy"
		dial_queue.append([from, to, faction])
		return "busy"
	g1.begin_dial(to, faction)
	g2.begin_incoming(from, faction)
	if faction == "goauld":
		var z2: PlanetZone = zones[to]
		var presence: bool = to == "earth"
		if not presence:
			for u: Unit in z2.units:
				if u.faction == "tauri":
					presence = true
					break
			if not presence:
				for b: Building in z2.buildings:
					if b.faction == "tauri":
						presence = true
						break
		if presence:
			GameState.discover(from, GameState.STAGE_KNOWN, "We traced the dialing address!")
			if to != "earth":
				EventBus.alert.emit("Incoming wormhole on %s!" % str(DataDB.planets[to]["name"]), "danger", to, z2.gate_pos)
	elif faction == "tauri" and not headless:
		if active_zone.id == from and Settings.cinematic and not GameState.flags.has("cinematic_done") and active_zone.combat_timer <= 0.0:
			GameState.flags["cinematic_done"] = true
			cam.start_cinematic(active_zone.gate_pos)
	return ""

func close_wormhole(from: String) -> void:
	var g: Stargate = zones[from].gate
	var other: String = g.dest_id if g.dest_id != "" else g.src_id
	g.begin_close()
	if other != "" and zones.has(other):
		(zones[other].gate as Stargate).begin_close()

func on_gate_idle(_zone_id: String) -> void:
	var i: int = 0
	while i < dial_queue.size():
		var q: Array = dial_queue[i]
		var g1: Stargate = zones[str(q[0])].gate
		var g2: Stargate = zones[str(q[1])].gate
		if not g1.is_busy() and not g2.is_busy():
			dial_queue.remove_at(i)
			dial(str(q[0]), str(q[1]), str(q[2]))
			return
		i += 1

func send_malp(from: String, to: String) -> String:
	var err: String = can_dial(from, to, "tauri")
	if err != "":
		return err
	if not GameState.spend("tauri", {"materials": 50}):
		return "Not enough Materials (50)"
	var z: PlanetZone = zones[from]
	var u: Unit = spawn_unit("malp", "tauri", z, z.gate_pos + z.gate_dir * 12.0)
	u.order_gate(to)
	return ""

func on_unit_left(_u: Unit, _z: PlanetZone) -> void:
	pass

func on_unit_arrived(u: Unit, z: PlanetZone, _src: String) -> void:
	if u.faction == "tauri":
		if u.probe:
			if GameState.discover(z.id, GameState.STAGE_SCOUTED):
				EventBus.alert.emit("MALP telemetry from %s: %s" % [str(DataDB.planets[z.id]["name"]), threat_text(z)], "info", z.id, z.gate_pos)
			z.add_temp_reveal(z.gate_pos, 30.0, 60.0)
		else:
			GameState.discover(z.id, GameState.STAGE_EXPLORED)
			_first_contact(z)

## First Tau'ri boots on the new worlds: each one points to the next.
func _first_contact(z: PlanetZone) -> void:
	if GameState.flags.has("visited_" + z.id):
		return
	GameState.flags["visited_" + z.id] = true
	match z.id:
		"cimmeria":
			EventBus.alert.emit("Cimmeria: the villagers call the stone arch Thor's Hammer. No Goa'uld soldier can stand near this gate. They fear Heru'ur, whose world they name.", "discovery", z.id, z.poi["hammer"])
			GameState.discover("heruur", GameState.STAGE_KNOWN, "The Cimmerians gave us Heru'ur's address.")
		"nox":
			EventBus.alert.emit("The Nox world: weapons do nothing here and our wounded heal. The Nox tell us where the Tollan made their new home.", "discovery", z.id, z.poi["grove"])
			GameState.discover("tollana", GameState.STAGE_KNOWN, "The Nox shared an address.")
		"tollana":
			GameState.flags["tollan_contact"] = true
			EventBus.alert.emit("The Tollan Curia receives us. They will share no weapons, but their scientists will help ours: research 20% faster.", "discovery", z.id, z.poi["city"])
	Audio.play_ui("discovery")

## Thor's Hammer on Cimmeria and the Nox's healing.
func _world_powers() -> void:
	if zones.has("cimmeria"):
		var cz: PlanetZone = zones["cimmeria"]
		var hp: Vector3 = cz.poi["hammer"]
		for u: Unit in cz.units.duplicate():
			if u.alive and u.faction == "goauld" and not u.flying and u.flat_dist(hp) <= HAMMER_RANGE:
				FX.spark(cz, u.position + Vector3(0, 1.2, 0), Color(0.6, 0.85, 1.0), 2.4)
				u.die(null)
				if not GameState.flags.has("hammer_seen"):
					GameState.flags["hammer_seen"] = true
					EventBus.alert.emit("Thor's Hammer! A beam of light takes the Goa'uld soldiers away.", "discovery", "cimmeria", hp)
	for id: String in zones:
		if GameState.is_pacifist(id):
			for u2: Unit in (zones[id] as PlanetZone).units:
				if u2.alive and u2.faction == "tauri" and u2.hp < u2.max_hp:
					u2.hp = minf(u2.max_hp, u2.hp + NOX_HEAL)

func threat_text(z: PlanetZone) -> String:
	var mil: int = z.count_units("goauld", true)
	var cmd: bool = z.has_command("goauld")
	if mil == 0 and not cmd:
		return "no hostiles detected."
	if mil < 8:
		return "light Goa'uld presence."
	if mil < 20:
		return "garrisoned by Jaffa."
	return "heavily defended!"

func on_iris_kill(u: Unit) -> void:
	u.alive = false
	GameState.factions[u.faction]["pop"] = int(GameState.factions[u.faction]["pop"]) - u.pop
	GameState.stat_add(u.faction, "lost")
	GameState.stat_add("tauri", "kills")
	if ai != null:
		ai.on_unit_lost(u)
	if GameState.time - _iris_alert_t > 5.0:
		_iris_alert_t = GameState.time
		EventBus.alert.emit("Impacts on the iris. Hostile travellers destroyed.", "info", "earth", zones["earth"].gate_pos)
	u.queue_free()

# ------------------------------------------------------------------ bookkeeping

func recompute_pop(faction: String) -> void:
	var cap: int = 0
	for z: PlanetZone in zone_list:
		for b: Building in z.buildings:
			if b.alive and b.built and b.faction == faction:
				cap += int(b.def.get("pop", 0))
	GameState.factions[faction]["pop_cap"] = mini(cap, GameState.POP_MAX)
	EventBus.resources_changed.emit(faction)

func on_unit_died(u: Unit, attacker: Entity) -> void:
	if u.carrying != null and is_instance_valid(u.carrying):
		u.carrying.drop(u.position)
	_salvage_drop(u, attacker)
	if GameState.factions.has(u.faction):
		GameState.factions[u.faction]["pop"] = int(GameState.factions[u.faction]["pop"]) - u.pop
		GameState.stat_add(u.faction, "lost")
	if attacker != null and is_instance_valid(attacker):
		GameState.stat_add(attacker.faction, "kills")
	if ai != null:
		ai.on_unit_lost(u)
	EventBus.resources_changed.emit(u.faction)

func on_building_changed(b: Building, initial: bool) -> void:
	if b.faction != "neutral":
		recompute_pop(b.faction)
	if not initial:
		update_ownership(b.zone)
		_check_victory(b)

func update_ownership(z: PlanetZone, silent: bool = false) -> void:
	var t: bool = z.has_command("tauri")
	var g: bool = z.has_command("goauld")
	var o: String = "none"
	if t and g:
		o = "contested"
	elif t:
		o = "allied" if (z.id == "abydos" and GameState.flags.has("abydos_allied")) else "tauri"
	elif g:
		o = "goauld"
	elif z.id == "abydos":
		o = "neutral"
	if o == "goauld" or o == "contested":
		GameState.flags["held_" + z.id] = true   # remembered so retaking it later counts as a liberation
	var old: String = GameState.owner_of(z.id)
	if old == o:
		return
	GameState.set_planet_owner(z.id, o)
	if (o == "tauri" or o == "allied") and GameState.flags.has("held_" + z.id) and not silent:
		liberate(z)
	if silent or z.id == "earth":
		return
	var pname: String = str(DataDB.planets[z.id]["name"])
	if o == "tauri" or o == "allied":
		EventBus.alert.emit("%s secured. Pentagon funding increased." % pname, "discovery", z.id, z.gate_pos)
	elif o == "goauld" and (old == "tauri" or old == "allied" or old == "contested"):
		EventBus.alert.emit("%s has fallen to Apophis!" % pname, "danger", z.id, z.gate_pos)
	elif o == "goauld" and GameState.stage(z.id) >= GameState.STAGE_SCOUTED:
		EventBus.alert.emit("Apophis has claimed %s." % pname, "danger", z.id, z.gate_pos)

func _check_victory(b: Building) -> void:
	if b.alive:
		return
	if b.type_id == "sgc_command":
		GameState.end_game(false, "Stargate Command has been destroyed.")
		return
	if b.faction == "goauld" and b.def.get("command", false):
		for z: PlanetZone in zone_list:
			# Heru'ur is a rival System Lord: taking his domain is optional
			if z.command_building("goauld") != null and not bool(z.def.get("rival", false)):
				return
		GameState.end_game(true, "The Palace of Apophis lies in ruins and his garrisons are broken.")

func apply_upgrade(faction: String, id: String) -> void:
	GameState.factions[faction]["upgrades"][id] = true
	var d: Dictionary = DataDB.upgrades[id]
	for z: PlanetZone in zone_list:
		for u: Unit in z.units:
			if u.faction == faction and u.alive and GameState.upgrade_applies(d, u.type_id):
				u.recompute_stats()
	if faction == "tauri":
		EventBus.alert.emit("Upgrade complete: %s" % str(DataDB.upgrades[id]["name"]), "info", "", Vector3.ZERO)
		Audio.play_ui("complete")

func notify_attacked(e: Entity) -> void:
	var zid: String = e.zone.id
	var last: float = float(_attack_alert_t.get(zid, -100.0))
	if GameState.time - last < 25.0:
		return
	if not headless and active_zone == e.zone and cam.is_on_screen(e.position):
		return
	_attack_alert_t[zid] = GameState.time
	var what: String = "%s under attack!" % str(DataDB.planets[zid]["name"])
	if e.is_building and e.def.get("command", false):
		what = "%s: our command post is under attack!" % str(DataDB.planets[zid]["name"])
	EventBus.alert.emit(what, "danger", zid, e.position)
	EventBus.ping.emit(zid, e.position, Color(1, 0.2, 0.1))

func _on_alert(_text: String, kind: String, zone_id: String, pos: Vector3) -> void:
	if zone_id != "":
		last_alert_zone = zone_id
		last_alert_pos = pos
	if kind == "danger":
		Audio.play_ui("alert", 0.7)

func jump_to(zone_id: String, pos: Vector3) -> void:
	if zone_id == "" or not zones.has(zone_id):
		return
	if zone_id == "area51" and not area51_open():
		EventBus.alert.emit("Area 51 joins the program in Age III.", "error", "", Vector3.ZERO)
		return
	if zone_id != "earth" and GameState.stage(zone_id) < GameState.STAGE_SCOUTED and (zones[zone_id] as PlanetZone).count_units("tauri") == 0:
		EventBus.alert.emit("No eyes on %s yet. Send a MALP or a team." % str(DataDB.planets[zone_id]["name"]), "error", "", Vector3.ZERO)
		return
	set_active_zone(zone_id)
	if pos != Vector3.ZERO:
		cam.focus_on(pos)

# ------------------------------------------------------------------ Area 51 transport

func area51_open() -> bool:
	return GameState.age("tauri") >= 3

## Where transported units step out: the Area 51 pad, or the SGC level by the command centre.
func transport_point(dest: String) -> Vector3:
	var z: PlanetZone = zones[dest]
	return z.poi["pad"] if dest == "area51" else z.poi["command"] + Vector3(-6, 0, 12)

## Send units between the SGC and Area 51 (30 s, no gate). Aircraft never go down into the mountain.
func transport(us: Array, dest: String) -> String:
	if not area51_open():
		return "Area 51 joins the program in Age III"
	var n: int = 0
	for u: Unit in us:
		if not is_instance_valid(u) or not u.alive or u.in_transit or u.zone.id == dest:
			continue
		if not (u.zone.id in ["earth", "area51"]) or not (dest in ["earth", "area51"]):
			continue
		if u.flying and dest == "earth":
			continue
		u.in_transit = true
		u.set_selected(false)
		u.zone.units.erase(u)
		u.visible = false
		u.path = PackedVector3Array()
		transits.append([u, dest, TRANSPORT_TIME])
		n += 1
	if n == 0:
		return "Nothing here can make that trip"
	if us.size() > 0 and (us[0] as Unit).faction == "tauri":
		EventBus.alert.emit("%d unit%s on the way to %s (%d s)." % [n, "" if n == 1 else "s", str(DataDB.planets[dest]["name"]), int(TRANSPORT_TIME)], "info", "", Vector3.ZERO)
		Audio.play_ui("click")
	return ""

func _tick_transits(dt: float) -> void:
	if transits.is_empty():
		return
	for t: Array in transits.duplicate():
		t[2] = float(t[2]) - dt
		if float(t[2]) <= 0.0:
			transits.erase(t)
			var u: Unit = t[0]
			if is_instance_valid(u) and u.alive:
				var z: PlanetZone = zones[str(t[1])]
				if t.size() > 3:
					_hyper_arrive(u, z)
					continue
				var p: Vector3 = transport_point(z.id)
				relocate(u, z, p + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)))
				u.arrived(z, p + Vector3(randf_range(-7, 7), 0, randf_range(6, 12)))

## Al'kesh hyperdrive: slow jump to another planet (90 s), no gate needed.
func hyper_unit(u: Unit, dest: String) -> String:
	if not u.def.has("hyperdrive"):
		return "No hyperdrive"
	if not zones.has(dest) or dest == u.zone.id:
		return "Bad destination"
	u.in_transit = true
	u.set_selected(false)
	u.zone.units.erase(u)
	u.visible = false
	u.path = PackedVector3Array()
	transits.append([u, Orbital.orbit_zone_id_static(dest), float(u.def["hyperdrive"]), "hyper"])
	return ""

func _hyper_arrive(u: Unit, z: PlanetZone) -> void:
	var p: Vector3 = Vector3(randf_range(-0.5, 0.5) * z.half, 0, -z.half * 0.75)
	relocate(u, z, p)
	u.arrived(z, p + Vector3(0, 0, 20))
	if u.faction == "goauld" and (z.count_units("tauri") > 0 or z.buildings.any(func(b: Building) -> bool: return b.alive and b.faction == "tauri")):
		EventBus.alert.emit("%s drops out of hyperspace over %s!" % [str(u.def["name"]), str(z.def["name"])], "danger", z.id, u.position)

## Seconds left for the soonest transport to each destination, and how many units: {dest: [n, t]}.
func transit_summary(faction: String) -> Dictionary:
	var out: Dictionary = {}
	for t: Array in transits:
		var u: Unit = t[0]
		if not is_instance_valid(u) or u.faction != faction:
			continue
		var d: String = str(t[1])
		if not out.has(d):
			out[d] = [0, 1e9]
		out[d][0] = int(out[d][0]) + 1
		out[d][1] = minf(float(out[d][1]), float(t[2]))
	return out

## Move a unit to another zone at once (transport, hyperspace, rings).
func relocate(u: Unit, z: PlanetZone, p: Vector3) -> void:
	var old_parent: Node = u.get_parent()
	if old_parent != z.ent_root:
		if old_parent != null:
			old_parent.remove_child(u)
		z.ent_root.add_child(u)
	if u.zone != null and u.zone != z:
		u.zone.units.erase(u)
	u.zone = z
	var q: Vector3 = z.clamp_pos(p, 4.0)
	if not u.flying:
		q = z.nearest_free_pos(q)
	u.position = z.snap(q) + Vector3(0, u.alt, 0)
	if not z.units.has(u):
		z.units.append(u)
	u.in_transit = false
	u.visible = u.faction == "tauri" or z.is_visible_at(u.position)

## Buildings of a type (finished or under construction) across every planet.
func count_buildings(faction: String, type: String, built_only: bool = false) -> int:
	var n: int = 0
	for z: PlanetZone in zone_list:
		for b: Building in z.buildings:
			if b.alive and b.faction == faction and b.type_id == type and (b.built or not built_only):
				n += 1
	return n

## Extra production multiplier for Earth buildings (Naquadah Generator Room).
## Logistics bonus from Earth's Requisitions Office ("train") or Fabrication Shop ("build"):
## the best building's level rate, +15% of it per Engineer on staff, +25% with a Naquadah Generator Room.
func logistics(faction: String, kind: String) -> float:
	var best: float = 0.0
	var z: PlanetZone = zones["earth"]
	for b: Building in z.buildings:
		if b.alive and b.built and b.faction == faction and b.def.has("logistics") and str(b.def["logistics"]["kind"]) == kind:
			var rates: Array = b.def["logistics"]["rates"]
			var r: float = float(rates[clampi(b.level - 1, 0, rates.size() - 1)]) * (1.0 + Building.STAFF_BONUS * float(b.staff_working()))
			best = maxf(best, r)
	return best * (1.0 + earth_boost(faction))

func earth_boost(faction: String) -> float:
	var z: PlanetZone = zones["earth"]
	for b: Building in z.buildings:
		if b.alive and b.built and b.faction == faction and b.def.has("boost"):
			return float(b.def["boost"])
	return 0.0

func _on_age_changed(faction: String, n: int) -> void:
	for z: PlanetZone in zone_list:
		for b: Building in z.buildings:
			if b.faction == faction and b.alive:
				b.refresh_age_look()
	var ad: Dictionary = GameState.age_def(faction, n)
	if faction == "tauri":
		EventBus.alert.emit("Age %s: %s. Unlocked: %s" % [GameState.AGE_ROMAN[n], str(ad["name"]), str(ad.get("unlocks", ""))], "discovery", "earth", Vector3.ZERO)
		Audio.play_ui("fanfare", 0.9)
		if cam != null and active_zone != null and active_zone.id == "earth":
			cam.shake(1.0, 1.6)
	else:
		EventBus.alert.emit("The Goa'uld have entered Age %s: %s." % [GameState.AGE_ROMAN[n], str(ad["name"])], "danger", "", Vector3.ZERO)
		Audio.play_ui("alert", 0.7)

## Effects of finished tech research (address research just reveals planets).
func apply_research(id: String) -> void:
	var rd: Dictionary = DataDB.research[id]
	EventBus.alert.emit("Research complete: %s" % str(rd["name"]), "discovery", "earth", Vector3.ZERO)
	Audio.play_ui("complete", 0.8)
	match id:
		"field_medicine":
			for u: Unit in all_units("tauri"):
				u.recompute_stats()

# ------------------------------------------------------------------ artifacts

func spawn_artifact(t: String, z: PlanetZone, p: Vector3, site: Dictionary = {}, wreck: bool = false) -> Artifact:
	var a: Artifact = Artifact.new()
	a.setup(z, t, p, site, wreck)
	artifacts.append(a)
	return a

func _spawn_artifact_sites(decor_only: bool = false) -> void:
	for site: Dictionary in DataDB.artifacts["sites"]:
		var z: PlanetZone = zones[str(site["planet"])]
		var off: Array = site["off"]
		var p: Vector3 = z.nearest_free_pos(z.poi[str(site["poi"])] + Vector3(float(off[0]), 0, float(off[2])))
		Decor.artifact_site(z, p, str(site["kind"]))
		if decor_only:
			continue
		spawn_artifact(str(site["artifact"]), z, p, site)
		var guards: Array = site["guard"]
		for i: int in guards.size():
			var a: float = TAU * float(i) / float(maxi(1, guards.size())) + 0.4
			var g: Unit = spawn_unit(str(guards[i]), "goauld", z, z.nearest_free_pos(p + Vector3(cos(a) * 4.5, 0, sin(a) * 4.5)))
			g.is_guard = true
			g.guard_pos = p
			# site guards are scenery for the economy: they take no population
			GameState.factions["goauld"]["pop"] = int(GameState.factions["goauld"]["pop"]) - g.pop
			g.pop = 0
			g.stance = Unit.STANCE_DEFENSIVE
			g.anchor = g.position
			g.heading = a + PI * 0.5

func find_delivery_building(_from: Vector3, zone_id: String = "earth") -> Building:
	var z: PlanetZone = zones[zone_id]
	var best: Building = null
	var bd: float = 1e9
	for b: Building in z.buildings:
		if b.alive and b.built and b.faction == "tauri" and (b.def.get("research", false) or b.def.get("delivery", false)):
			var d: float = b.position.distance_to(_from)
			if d < bd:
				bd = d
				best = b
	return best

## The carrier reached the Research Lab: record the artifact, unlock what it unlocks.
func deliver_artifact(u: Unit) -> void:
	var a: Artifact = u.carrying
	if a == null:
		return
	var t: String = a.type
	var first: bool = not GameState.artifact_known(t)
	GameState.artifacts[t] = int(GameState.artifacts.get(t, 0)) + 1
	var nm: String = str(a.def["name"])
	if first:
		GameState.flags["artifact_" + t] = true
		EventBus.alert.emit("Artifact secured! %s. %s" % [nm, str(a.def["effect"])], "discovery", "earth", u.position)
		Audio.play_ui("discovery")
		EventBus.artifact_delivered.emit(t, true)
	else:
		var dup: Dictionary = a.def.get("dup", {})
		for k: String in dup:
			GameState.add_res("tauri", k, float(dup[k]), false)
		EventBus.alert.emit("Another %s. The science team breaks it down: +%s" % [nm, DataDB.cost_text(dup)], "info", "earth", u.position)
		Audio.play_ui("complete", 0.6)
		EventBus.artifact_delivered.emit(t, false)
	GameState.stat_add("tauri", "artifacts")
	a.remove()

func _salvage_drop(u: Unit, attacker: Entity) -> void:
	if u.faction != "goauld" or u.zone == null:
		return
	if u.type_id == "glider" and attacker != null and is_instance_valid(attacker) and attacker.faction == "tauri":
		spawn_artifact("glider_wreckage", u.zone, u.zone.nearest_free_pos(u.position), {}, true)
		EventBus.alert.emit("Death Glider down! Send Engineers to salvage the wreck before it burns out (3 min).", "info", u.zone.id, u.position)
		return
	if u.type_id == "alkesh" and attacker != null and is_instance_valid(attacker) and attacker.faction == "tauri":
		spawn_artifact("hyperdrive_core", u.zone, u.zone.nearest_free_pos(u.position), {}, true)
		EventBus.alert.emit("Al'kesh down! Its hyperdrive core may be salvageable. Send Engineers.", "info", u.zone.id, u.position)
		return
	if attacker == null or not is_instance_valid(attacker) or attacker.faction != "tauri":
		return
	for t: String in DataDB.artifacts["types"]:
		var sv: Dictionary = DataDB.artifacts["types"][t].get("salvage", {})
		if sv.has(u.type_id) and randf() < float(sv[u.type_id]):
			# one loose salvage of a type at a time
			for a: Artifact in artifacts:
				if a.type == t and a.site.is_empty() and a.carrier == null and a.alive:
					return
			spawn_artifact(t, u.zone, u.position)
			EventBus.alert.emit("%s dropped on %s! Pick it up." % [str(DataDB.artifacts["types"][t]["name"]), str(u.zone.def["name"])], "discovery", u.zone.id, u.position)
			return

## Goa'uld react to artifacts: chase carriers near a site, bring dropped site artifacts home.
func _artifact_ai() -> void:
	for a: Artifact in artifacts:
		if not a.alive or a.wreck:
			continue
		var z: PlanetZone = a.zone
		if a.carrier != null and is_instance_valid(a.carrier) and a.carrier.faction == "tauri" and not a.carrier.in_transit:
			# carriers are a priority: nearby Goa'uld soldiers break off and go for them
			for g: Unit in z.units_near(a.carrier.position, 45.0):
				if g.faction == "goauld" and g.alive and g.dmg > 0.0 and not g.worker and g.carrying == null and g.state != Unit.S.GATE:
					if g.target != a.carrier and (g.state == Unit.S.IDLE or g.is_guard or (g.state == Unit.S.ATTACK and not g.forced_target)):
						g.order_attack(a.carrier)
		elif a.on_ground() and not a.site.is_empty() and not a.at_home():
			var best: Unit = null
			var bd: float = 30.0
			for g2: Unit in z.units_near(a.position, 30.0):
				if g2.faction == "goauld" and g2.can_carry() and g2.carrying == null and (g2.state == Unit.S.IDLE or g2.is_guard) and g2.squad == null:
					var d: float = g2.flat_dist(a.position)
					if d < bd:
						bd = d
						best = g2
			if best != null and best.art_target != a:
				best.order_pickup(a)

func all_units(faction: String) -> Array:
	var out: Array = []
	for z: PlanetZone in zone_list:
		for u: Unit in z.units:
			if u.faction == faction and u.alive:
				out.append(u)
	return out
