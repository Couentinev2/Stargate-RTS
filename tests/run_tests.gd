extends Node
## Headless automated tests. Run:  godot --headless --path . res://tests/run_tests.tscn [-- --only=name] [-- --quick]
## Exit code 0 = all passed.

var world: World = null
var fails: int = 0
var passes: int = 0
var only: String = ""
var quick: bool = false
var log_lines: Array = []

func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
		if a == "--quick":
			quick = true
	GameState.headless = true
	_run_all.call_deferred()

func out(s: String) -> void:
	print(s)
	log_lines.append(s)

func check(cond: bool, what: String) -> void:
	if cond:
		passes += 1
		out("  ok    " + what)
	else:
		fails += 1
		out("  FAIL  " + what)

func fresh(ai: bool, diff: int = 1, galaxy: bool = false) -> World:
	if world != null:
		remove_child(world)
		world.free()
	GameState.reset(diff)
	if galaxy:
		GameState.flags[GalaxyCampaign.FLAG] = true
	Settings.iris_auto = true
	world = World.new()
	world.enable_ai = ai
	world.with_ui = false
	world.paused = true
	add_child(world)
	return world

func run(seconds: float, dt: float = 0.1) -> void:
	var n: int = int(seconds / dt)
	for i: int in n:
		if GameState.over:
			return
		world.sim_tick(dt)

func run_until(cond: Callable, max_s: float, dt: float = 0.1) -> bool:
	var n: int = int(max_s / dt)
	for i: int in n:
		if cond.call():
			return true
		if GameState.over:
			return bool(cond.call())
		world.sim_tick(dt)
	return bool(cond.call())

func z(id: String) -> PlanetZone:
	return world.zones[id]

func spawn(type: String, faction: String, zone_id: String, p: Vector3) -> Unit:
	return world.spawn_unit(type, faction, z(zone_id), p)

func count(zone_id: String, faction: String, type: String = "") -> int:
	var n: int = 0
	for u: Unit in z(zone_id).units:
		if u.alive and u.faction == faction and (type == "" or u.type_id == type) and not u.is_guard:
			n += 1
	return n

func _run_all() -> void:
	var tests: Array = [
		["gather", t_gather], ["mines", t_mines], ["build", t_build], ["train", t_train], ["combat", t_combat],
		["gate", t_gate], ["iris", t_iris], ["kawoosh", t_kawoosh], ["discovery", t_discovery],
		["control", t_control], ["winloss", t_winloss], ["ai_progress", t_ai_progress],
		["ai_retreat", t_ai_retreat], ["ai_recall", t_ai_recall], ["ai_counter", t_ai_counter],
		["ai_focus", t_ai_focus], ["movement", t_movement], ["earth_economy", t_earth_economy], ["planet_bonus", t_planet_bonus], ["artifacts", t_artifacts], ["ages", t_ages], ["lines", t_lines], ["maps", t_maps], ["area51", t_area51], ["ships", t_ships], ["ai_fleet", t_ai_fleet], ["save", t_save], ["ux", t_ux], ["worlds", t_worlds], ["jaffa", t_jaffa], ["teams", t_teams], ["digs", t_digs], ["tutorial", t_tutorial], ["ai_wins", t_ai_wins],
		["accords", t_accords], ["galaxy_campaign", t_galaxy_campaign],
	]
	var t0: int = Time.get_ticks_msec()
	for t: Array in tests:
		if only != "" and str(t[0]) != only:
			continue
		if quick and str(t[0]) == "ai_wins":
			continue
		var t1: int = Time.get_ticks_msec()
		out("[%s]" % str(t[0]))
		(t[1] as Callable).call()
		out("  (%.1f s)" % (float(Time.get_ticks_msec() - t1) / 1000.0))
	out("")
	out("RESULT: %d passed, %d failed  (%.1f s)" % [passes, fails, float(Time.get_ticks_msec() - t0) / 1000.0])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://qa/logs"))
	var f: FileAccess = FileAccess.open("res://qa/logs/tests.txt", FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(PackedStringArray(log_lines)))
		f.close()
	get_tree().quit(1 if fails > 0 else 0)

# ------------------------------------------------------------------ movement

## Cluttered course: 48 mixed units cross a field of buildings in formation.
func t_earth_economy() -> void:
	fresh(false)
	var e: PlanetZone = z("earth")
	GameState.factions["tauri"]["res"] = {"supplies": 5000.0, "materials": 5000.0, "naquadah": 5000.0}
	# locks
	check(GameState.building_locked("tauri", "requisitions") == "", "Requisitions Office available in Age I")
	check(GameState.building_locked("tauri", "infirmary").begins_with("Requires Age II"), "Infirmary needs Age II")
	check(GameState.building_locked("tauri", "naq_generator") != "", "Generator Room locked in Age I")
	# logistics: the Requisitions Office speeds up training (supplies are unlimited now)
	var t0: float = GameState.train_mult("tauri", "rifleman")
	var req: Building = world.place_near("requisitions", "tauri", e, Vector3(-14, 0, 14), true)
	check(req != null, "Requisitions Office placed in the gate-room sector")
	check(absf(world.logistics("tauri", "train") - 0.15) < 0.001, "Lv1 Requisitions: training +15%% (%.2f)" % world.logistics("tauri", "train"))
	check(absf(GameState.train_mult("tauri", "rifleman") - t0 / 1.15) < 0.001, "train time divided by 1.15")
	check(not req.def.has("production"), "the office no longer produces Supplies")
	# staffing: three Engineers, the fourth is turned away
	var engs: Array = []
	for i: int in 4:
		engs.append(spawn("engineer", "tauri", "earth", req.position + Vector3(-6.0 + float(i) * 1.5, 0, 6.0)))
	for i: int in 4:
		(engs[i] as Unit).order_staff(req)
	run_until(func() -> bool: return req.staff_working() >= 3, 30.0)
	check(req.staff_working() == 3, "3 Engineers staff the office (%d)" % req.staff_working())
	check((engs[3] as Unit).staff_at == null, "a 4th Engineer is turned away")
	check(absf(world.logistics("tauri", "train") - 0.15 * 1.45) < 0.001, "staff bonus +15%% each (%.3f)" % world.logistics("tauri", "train"))
	(engs[0] as Unit).order_move(req.position + Vector3(0, 0, 14))
	run(0.2)
	check(req.staff_working() == 2, "a new order takes an Engineer off staff")
	# levels
	check(req.queue_level().begins_with("Requires Age II"), "Level 2 needs Age II")
	GameState.factions["tauri"]["age"] = 2
	check(req.queue_level() == "", "Level 2 queued in Age II")
	run(41.0)
	check(req.level == 2, "office reaches level 2")
	check(absf(world.logistics("tauri", "train") - 0.30 * 1.30) < 0.001, "Lv2 +30%% with 2 staff (%.3f)" % world.logistics("tauri", "train"))
	check(req.queue_level().begins_with("Requires Age III"), "Level 3 needs Age III")
	# limit of two
	world.place_near("requisitions", "tauri", e, Vector3(14, 0, 14), true)
	check(GameState.building_locked("tauri", "requisitions").begins_with("Limit"), "at most 2 Requisitions Offices")
	# fabrication shop makes materials, generator boosts everything on Earth
	var fab: Building = world.place_near("fabrication", "tauri", e, Vector3(-14, 0, 4), true)
	check(fab != null and absf(world.logistics("tauri", "build") - 0.15) < 0.001, "Fabrication Shop: construction +15%")
	var gen: Building = world.place_near("naq_generator", "tauri", e, Vector3(14, 0, 4), true)
	check(gen != null and absf(world.logistics("tauri", "build") - 0.1875) < 0.001, "Naquadah Generator Room: logistics +25%% (%.4f)" % world.logistics("tauri", "build"))
	# infirmary heals nearby units
	var inf: Building = world.place_near("infirmary", "tauri", e, Vector3(-8, 0, -6), true)
	var hurt: Unit = spawn("rifleman", "tauri", "earth", inf.position + Vector3(0, 0, inf.radius + 3.0))
	hurt.hp = hurt.max_hp * 0.4
	var hp0: float = hurt.hp
	run(5.0)
	check(hurt.hp - hp0 > 10.0, "Infirmary heals ~2.6 HP/s nearby (+%.1f in 5 s)" % (hurt.hp - hp0))
	# sectors
	var bfloor: Vector3 = Vector3(76, 0, 0)
	var cells0: int = EarthSectors.buildable_cells(e)
	check(e.can_place(DataDB.buildings["quarters"], e.cell_of(bfloor), "tauri") == "Sector sealed", "can't build in sealed Sector B")
	check(e.find_path(Vector3(0, 0, 10), bfloor).size() == 0 or e.find_path(Vector3(0, 0, 10), bfloor)[-1].distance_to(bfloor) > 6.0, "Sector B unreachable while sealed")
	GameState.factions["tauri"]["age"] = 1
	check(EarthSectors.locked_reason("C").begins_with("Requires Age II"), "Sector C needs Age II")
	var naq0: float = GameState.res("tauri", "naquadah")
	check(EarthSectors.open_sector(world, "B") == "", "Sector B opens")
	check(is_equal_approx(GameState.res("tauri", "naquadah"), naq0), "Sector B costs no naquadah (materials are unlimited)")
	var cells1: int = EarthSectors.buildable_cells(e)
	check(cells1 > cells0 + 200, "opening Sector B adds floor (%d -> %d cells)" % [cells0, cells1])
	check(e.can_place(DataDB.buildings["quarters"], e.cell_of(bfloor), "tauri") == "", "can build in Sector B once open")
	var path: PackedVector3Array = e.find_path(Vector3(0, 0, 10), bfloor)
	check(path.size() > 0 and path[-1].distance_to(bfloor) < 3.0, "path from the gate room into Sector B")
	var walls_b: int = 0
	for r: ResourceNode in e.resources:
		if r.alive and r.variant == "wall" and EarthSectors.sector_at(r.position.x, r.position.z) == "B":
			walls_b += 1
	check(walls_b > 100, "Sector B has its own rock walls (%d)" % walls_b)

func t_planet_bonus() -> void:
	fresh(false)
	GameState.set_planet_owner("tollan", "none")
	var m0: float = GameState.res("tauri", "naquadah")
	run(60.0)
	var base: float = GameState.res("tauri", "naquadah") - m0
	GameState.set_planet_owner("tollan", "tauri")
	m0 = GameState.res("tauri", "naquadah")
	run(60.0)
	var held: float = GameState.res("tauri", "naquadah") - m0
	check(absf(held - base - 30.0) < 1.0, "P3R-636 held: +30 Naquadah/min (%.1f)" % (held - base))
	GameState.set_planet_owner("tollan", "goauld")
	var g0: float = GameState.res("goauld", "naquadah")
	m0 = GameState.res("tauri", "naquadah")
	run(60.0)
	check(absf(GameState.res("tauri", "naquadah") - m0 - base) < 1.0, "bonus removed when the planet is lost")
	check(GameState.res("goauld", "naquadah") - g0 >= 29.0, "the Goa'uld collect it instead")
	GameState.set_planet_owner("abydos", "allied")
	var n0: float = GameState.res("tauri", "naquadah")
	run(60.0)
	check(absf(GameState.res("tauri", "naquadah") - n0 - 40.0) < 1.0, "Abydos allied: +40 Naquadah/min")
	check(is_equal_approx(GameState.research_speed("tauri"), 1.0), "no research bonus without Heliopolis")
	GameState.set_planet_owner("heliopolis", "tauri")
	check(is_equal_approx(GameState.research_speed("tauri"), 1.25), "Heliopolis: research 25% faster")
	check(GameState.bonus_lines("tauri").size() >= 2, "bonuses listed for the tooltip")

func _art(t: String, planet: String = "") -> Artifact:
	for a: Artifact in world.artifacts:
		if a.alive and a.type == t and (planet == "" or a.zone.id == planet):
			return a
	return null

func t_artifacts() -> void:
	fresh(false)
	GameState.factions["tauri"]["res"] = {"supplies": 5000.0, "materials": 5000.0, "naquadah": 5000.0}
	# every artifact an age needs has a fixed, guaranteed source
	var fixed: Dictionary = {}
	for site: Dictionary in DataDB.artifacts["sites"]:
		fixed[str(site["artifact"])] = true
	for t: String in ["staff_weapon", "zat", "glider_wreckage", "hyperdrive_core", "cartouche_rubbing", "naq_sample", "healing_device", "repository_tablet"]:
		check(fixed.has(t) and _art(t) != null, "guaranteed source for %s" % t)
	var guarded: int = 0
	for u: Unit in world.all_units("goauld"):
		if u.is_guard:
			guarded += 1
	check(guarded >= 15, "artifact sites are guarded (%d guards)" % guarded)
	# pickup and slowdown
	var ab: PlanetZone = z("abydos")
	var rub: Artifact = _art("cartouche_rubbing")
	var r: Unit = spawn("rifleman", "tauri", "abydos", rub.position + Vector3(6, 0, 0))
	r.order_pickup(rub)
	run_until(func() -> bool: return rub.carrier == r, 10.0)
	check(rub.carrier == r and r.carrying == rub, "infantry picks up an artifact")
	check(is_equal_approx(r.speed_mult, 0.7), "carrier is 30% slower")
	r.order_stop()
	# can't attack while carrying
	var j: Unit = spawn("jaffa", "goauld", "abydos", r.position + Vector3(8, 0, 0))
	j.stance = Unit.STANCE_HOLD_FIRE
	var jhp: float = j.hp
	r.order_attack(j)
	run(3.0)
	check(j.hp >= jhp - 0.01 and r.state != Unit.S.ATTACK, "carrier cannot attack")
	j.die(null)
	# drop on death
	var dpos: Vector3 = r.position
	r.take_damage(9999.0, null)
	run(0.2)
	check(rub.carrier == null and rub.on_ground() and rub.position.distance_to(dpos) < 1.0, "carrier killed: artifact dropped on the spot")
	# delivery: through the gate to Earth, to the Research Lab
	var lab: Building = world.place_near("research_lab", "tauri", z("earth"), Vector3(12, 0, 12), true)
	var r2: Unit = spawn("rifleman", "tauri", "abydos", rub.position + Vector3(3, 0, 2))
	r2.order_pickup(rub)
	var ok: bool = run_until(func() -> bool: return GameState.artifact_known("cartouche_rubbing"), 240.0)
	check(ok, "artifact carried through the gate and delivered to the Research Lab")
	check(r2.zone.id == "earth" and r2.carrying == null and r2.speed_mult == 1.0, "carrier on Earth, empty-handed, full speed again")
	check(not is_instance_valid(rub) or not rub.alive, "delivered artifact removed from the world")
	# duplicate converts to resources
	var n0: float = GameState.res("tauri", "naquadah")
	var dup: Artifact = world.spawn_artifact("cartouche_rubbing", z("earth"), lab.position + Vector3(0, 0, lab.radius + 3.0))
	var r3: Unit = spawn("rifleman", "tauri", "earth", dup.position + Vector3(1, 0, 0))
	r3.order_pickup(dup)
	run_until(func() -> bool: return int(GameState.artifacts.get("cartouche_rubbing", 0)) >= 2, 30.0)
	check(int(GameState.artifacts.get("cartouche_rubbing", 0)) == 2 and GameState.res("tauri", "naquadah") - n0 >= 39.0, "duplicate converted (+%d Naquadah)" % int(GameState.res("tauri", "naquadah") - n0))
	# research unlocked by an artifact
	var sw: Artifact = _art("staff_weapon")
	var r4: Unit = spawn("rifleman", "tauri", "earth", lab.position + Vector3(0, 0, lab.radius + 3.0))
	sw.get_parent().remove_child(sw)
	z("earth").ent_root.add_child(sw)
	sw._enter(z("earth"))
	sw.position = r4.position + Vector3(1, 0, 0)
	check(lab.queue_tech("research", "plasma_analysis") != "", "Plasma Weapon Analysis locked without the staff weapon")
	r4.order_pickup(sw)
	run_until(func() -> bool: return GameState.flags.has("artifact_staff_weapon"), 30.0)
	check(lab.queue_tech("research", "plasma_analysis").begins_with("Requires Age III"), "staff weapon delivered: research needs Age III")
	GameState.factions["tauri"]["age"] = 3
	check(lab.queue_tech("research", "plasma_analysis") == "", "Plasma Weapon Analysis queued")
	run(95.0)
	check(GameState.building_locked("tauri", "plasma_turret") == "", "Plasma Turret unlocked")
	# AI: guards go for a carrier, and bring a dropped site artifact home
	var tl: PlanetZone = z("tollan")
	var zat: Artifact = _art("zat", "tollan")
	var home: Vector3 = zat.home_pos
	var thief: Unit = spawn("rifleman", "tauri", "tollan", home + Vector3(2, 0, 0))
	thief.stance = Unit.STANCE_HOLD_FIRE
	zat.attach(thief)
	thief.max_hp = 99999.0
	thief.hp = 99999.0
	run(1.5)
	var hunting: int = 0
	for g: Unit in tl.units_near(home, 30.0):
		if g.faction == "goauld" and g.target == thief:
			hunting += 1
	check(hunting >= 2, "Goa'uld guards go after the carrier (%d)" % hunting)
	zat.drop(home + Vector3(14, 0, 6))
	thief.die(null)
	var back: bool = run_until(func() -> bool: return zat.at_home() and zat.carrier == null, 60.0)
	check(back, "Goa'uld return a dropped artifact to its site")
	# glider wreck salvage
	var gl: Unit = spawn("glider", "goauld", "abydos", ab.gate_pos + ab.gate_dir * 40.0)
	var shooter: Unit = spawn("missile", "tauri", "abydos", ab.gate_pos + ab.gate_dir * 30.0)
	gl.take_damage(9999.0, shooter)
	run(0.2)
	var wr: Artifact = null
	for a: Artifact in world.artifacts:
		if a.alive and a.wreck:
			wr = a
	check(wr != null, "a downed Death Glider leaves a wreck")
	if wr != null:
		# any foot soldier salvages, not only engineers (only engineers build)
		var eng: Unit = spawn("rifleman", "tauri", "abydos", wr.position + Vector3(4, 0, 0))
		eng.stance = Unit.STANCE_HOLD_FIRE
		eng.order_salvage(wr)
		run(26.0)
		check(not wr.wreck and wr.carrier == eng, "a rifleman salvages the wreck (20 s) and picks up the Wreckage")
	# zat stun
	GameState.flags["research_zat_sidearms"] = true
	var sr: Unit = spawn("rifleman", "tauri", "heliopolis", z("heliopolis").gate_pos + Vector3(30, 0, 30))
	var tgt: Unit = spawn("jaffa", "goauld", "heliopolis", sr.position + Vector3(10, 0, 0))
	tgt.stance = Unit.STANCE_HOLD_FIRE
	tgt.max_hp = 9999.0
	tgt.hp = 9999.0
	sr.order_attack(tgt)
	var stunned: bool = run_until(func() -> bool: return tgt.stun_t > 0.0, 6.0, 0.05)
	check(stunned, "Zat Sidearms: rifle hits stun")

func _bld(type: String, faction: String = "tauri") -> Building:
	for zz: PlanetZone in world.zone_list:
		for b: Building in zz.buildings:
			if b.alive and b.type_id == type and b.faction == faction:
				return b
	return null

func t_ages() -> void:
	fresh(false)
	var f: Dictionary = GameState.factions["tauri"]
	check(GameState.age("tauri") == 1 and GameState.age("goauld") == 1, "both factions start in Age I")
	var sgc: Building = _bld("sgc_command")
	var arm: Building = world.place_near("armory", "tauri", z("earth"), sgc.position + Vector3(18, 0, 0), true)
	f["res"] = {"supplies": 9000.0, "materials": 9000.0, "naquadah": 9000.0}
	check(arm.queue_unit("missile").begins_with("Requires Age II"), "Missile Team locked in Age I")
	var pad: Building = world.place_near("glider_pad", "goauld", z("chulak"), z("chulak").gate_pos + z("chulak").gate_dir * 30.0, true)
	check(pad.queue_unit("glider").begins_with("Requires Age II"), "Death Glider locked in Goa'uld Age I")
	check(GameState.building_locked("tauri", "infirmary") != "", "Infirmary locked in Age I")
	# requirements
	check(sgc.queue_age() == "Deliver 1 artifact to the Research Lab", "age-up blocked without an artifact")
	GameState.artifacts["naq_sample"] = 1
	check(sgc.queue_age() == "Build a FOB on an offworld planet", "age-up blocked without an offworld FOB")
	var ab: PlanetZone = z("abydos")
	world.place_near("fob", "tauri", ab, ab.gate_pos + ab.gate_dir * 24.0, true)
	f["res"] = {"supplies": GameState.INF_AMOUNT, "materials": GameState.INF_AMOUNT, "naquadah": 50.0}
	check(sgc.queue_age() == "Not enough resources", "age-up blocked without naquadah")
	f["res"] = {"supplies": 9000.0, "materials": 9000.0, "naquadah": 9000.0}
	check(arm.queue_age() != "", "ages advance only at SGC Command")
	check(sgc.queue_age() == "", "age-up started at SGC Command")
	check(sgc.queue_age() == "Already advancing", "only one age-up at a time")
	check(is_equal_approx(GameState.res("tauri", "naquadah"), 9000.0 - 135.0), "age-up cost paid (135 Naquadah)")
	check(is_equal_approx(GameState.res("tauri", "supplies"), 9000.0), "Supplies are not spent")
	run(30.0)
	check(GameState.age("tauri") == 1, "still Age I halfway through")
	run(32.0)
	check(GameState.age("tauri") == 2, "Age II: Offworld Operations reached after 60 s")
	check(GameState.age_name("tauri") == "Offworld Operations", "age named")
	check(arm.queue_unit("missile") == "", "Missile Team unlocked in Age II")
	check(GameState.building_locked("tauri", "infirmary") == "", "Infirmary unlocked in Age II")
	check(EarthSectors.locked_reason("C").find("Age") < 0, "Sector C no longer age-locked")
	check(sgc.age_look == 2 and arm.age_look == 2, "buildings switched to the Age II look")
	var vis: Node3D = BuildingVisuals.build("barracks", "tauri", Vector2i(5, 4))
	BuildingVisuals.set_age(vis, "barracks", "tauri", Vector2i(5, 4), 4.0, 3)
	var dress: Node = vis.get_node_or_null("AgeDress")
	var n3: int = dress.get_child_count() if dress != null else 0
	BuildingVisuals.set_age(vis, "barracks", "tauri", Vector2i(5, 4), 4.0, 4)
	var n4: int = 0
	for c: Node in vis.get_children():
		if c.name == "AgeDress" and not c.is_queued_for_deletion():
			n4 = c.get_child_count()
	check(n3 > 4 and n4 > n3, "age tiers add dressing (%d -> %d parts)" % [n3, n4])
	vis.free()
	# Age III: staff + zat + one more, two offworld planets
	check(sgc.queue_age() == "Deliver a Staff Weapon", "Age III needs a Staff Weapon")
	GameState.artifacts["staff_weapon"] = 1
	GameState.artifacts["zat"] = 1
	var reqs: Array = GameState.next_age_reqs("tauri")
	check(reqs.size() == 4 and bool(reqs[2]["done"]) and not bool(reqs[3]["done"]), "3 artifact types done, planets missing (%s)" % str(reqs[3]["progress"]))
	world.place_near("fob", "tauri", z("heliopolis"), z("heliopolis").gate_pos + z("heliopolis").gate_dir * 24.0, true)
	world.update_ownership(z("heliopolis"), true)
	world.update_ownership(ab, true)
	check(sgc.queue_age() == "", "Age III started with 2 offworld planets (%d)" % GameState.offworld_planets("tauri"))
	run(95.0)
	check(GameState.age("tauri") == 3 and GameState.building_locked("tauri", "naq_generator") != "Requires Age III", "Age III reached")
	GameState.artifacts["glider_wreckage"] = 1
	GameState.artifacts["hyperdrive_core"] = 1
	check(sgc.queue_age() == "Build the Area 51 Research Complex", "Age IV waits for the Area 51 Research Complex")
	# Goa'uld: control 3 planets OR 15 min in Age II
	GameState.set_age("goauld", 2)
	var lock: String = GameState.age_locked("goauld", false)
	check(lock != "" or GameState.planets_owned("goauld") >= 3, "Goa'uld Age III locked early (%s)" % lock)
	GameState.time += 901.0
	check(GameState.age_locked("goauld", false) == "", "Goa'uld Age III open after 15 min in Age II")
	# AI ages on schedule (Normal: Age II around 10-12 min)
	fresh(true)
	run(780.0)
	check(GameState.age("goauld") >= 2, "AI reached Age II by 13 min (age %d)" % GameState.age("goauld"))
	var st: Dictionary = GameState.factions["goauld"]
	out("  AI age %d at %d s, age_t %d, lock: %s, planets %d" % [GameState.age("goauld"), int(GameState.time), int(float(st["age_t"])), GameState.age_locked("goauld"), GameState.planets_owned("goauld")])
	check(float(st["age_t"]) >= 540.0, "AI did not age before 9 min (%d s)" % int(float(st["age_t"])))

## M6: bigger planets, chunked terrain, edge backdrop, long paths.
func t_maps() -> void:
	fresh(false)
	var want: Dictionary = {"abydos": 500.0, "chulak": 500.0, "tollan": 400.0, "heliopolis": 400.0}
	for id: String in want:
		var z: PlanetZone = world.zones[id]
		check(is_equal_approx(z.size, want[id]), "%s is %d m" % [id, int(want[id])])
		var terr: Node = z.get_node_or_null("Terrain")
		check(terr != null and terr.get_child_count() >= 36, "%s terrain is chunked (%d chunks)" % [id, terr.get_child_count() if terr else 0])
		check(z.get_node_or_null("Backdrop") != null, "%s has an edge backdrop" % id)
		check(z.gate_pos.length() > 40.0, "%s gate spread out with the map" % id)
		var ft: Vector3 = Vector3(-z.half * 0.8, 0, z.half * 0.8)
		var cell: Vector2i = z.cell_of(ft)
		if z.solid[cell.y * z.n + cell.x] == 0:
			var t0: int = Time.get_ticks_usec()
			var p: PackedVector3Array = z.find_path(z.gate_pos + z.gate_dir * 12.0, ft)
			var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
			check(p.size() >= 1 and p[p.size() - 1].distance_to(ft) < 6.0, "%s long path across the map (%d points, %.1f ms)" % [id, p.size(), ms])
			check(ms < 60.0, "%s long path is fast enough (%.1f ms)" % [id, ms])
	var ear: PlanetZone = world.zones["earth"]
	check(is_equal_approx(ear.size, 200.0), "Earth SGC stays 200 m")

## M7: Area 51 zone, transport, buildings, Research Complex.
func t_area51() -> void:
	fresh(false)
	var f: Dictionary = GameState.factions["tauri"]
	f["res"] = {"supplies": 20000.0, "materials": 20000.0, "naquadah": 20000.0}
	var a: PlanetZone = z("area51")
	check(a != null and is_equal_approx(a.size, 350.0), "Area 51 zone exists (350 m)")
	check(a.gate == null and not DataDB.planet_order.has("area51"), "Area 51 has no Stargate and is not dialable")
	var owned0: int = GameState.planets_owned("tauri")
	var e: PlanetZone = z("earth")
	var sgc: Building = _bld("sgc_command")
	var eng: Array = []
	for i: int in 3:
		eng.append(spawn("engineer", "tauri", "earth", sgc.position + Vector3(float(i) * 2.0 - 2.0, 0, 14)))
	check(world.transport(eng, "area51") != "", "transport refused before Age III")
	GameState.set_age("tauri", 3)
	check(world.transport(eng, "area51") == "", "transport to Area 51 starts in Age III")
	check((eng[0] as Unit).in_transit and not e.units.has(eng[0]), "units leave the SGC")
	run(15.0)
	check((eng[0] as Unit).in_transit, "still in transit at 15 s")
	run(16.0)
	check((eng[0] as Unit).zone == a and not (eng[0] as Unit).in_transit and a.units.has(eng[0]), "units land at Area 51 after 30 s")
	check(GameState.planets_owned("tauri") == owned0 and GameState.offworld_planets("tauri") == 0, "Area 51 never counts as a planet")
	var rc_def: Dictionary = DataDB.buildings["research_complex"]
	check(e.can_place(rc_def, e.cell_of(sgc.position + Vector3(0, 0, 20)), "tauri") == "Can only be built at Area 51", "Research Complex refused at the SGC")
	var c: Vector2i = world.find_site("research_complex", "tauri", a, a.poi["complex"], true)
	check(c.x >= 0, "Research Complex fits at Area 51")
	var spd0: float = GameState.research_speed("tauri")
	var rc: Building = world.place_building("research_complex", "tauri", a, c, true)
	check(is_equal_approx(GameState.research_speed("tauri"), spd0 + 0.2), "Research Complex speeds research by 20%")
	var rc_ok: bool = false
	for r: Dictionary in GameState.next_age_reqs("tauri"):
		if str(r["text"]).contains("Research Complex"):
			rc_ok = bool(r["done"])
	check(rc_ok, "Age IV checklist sees the Research Complex")
	GameState.set_age("tauri", 4)
	check(GameState.building_locked("tauri", "shipyard").begins_with("Construisez une salle du générateur"), "Shipyard needs the Generator Room")
	world.place_near("naq_generator", "tauri", e, sgc.position + Vector3(-20, 0, 10), true)
	check(GameState.building_locked("tauri", "shipyard") == "", "Shipyard unlocked with the Generator Room")
	check(e.can_place(DataDB.buildings["odb"], e.cell_of(sgc.position + Vector3(0, 0, 20)), "tauri") != "", "no Orbital Defense Battery inside the mountain")
	# artifact delivered at the Research Complex
	var art: Artifact = world.spawn_artifact("naq_sample", a, rc.position + Vector3(10, 0, 12))
	var car: Unit = spawn("rifleman", "tauri", "area51", rc.position + Vector3(6, 0, 14))
	car.order_pickup(art)
	run_until(func() -> bool: return car.carrying != null, 30.0)
	car.order_deliver()
	var got: bool = run_until(func() -> bool: return GameState.artifacts.has("naq_sample"), 60.0)
	check(got, "artifact delivered at the Area 51 Research Complex")
	# back to the SGC
	check(world.transport([eng[2]], "earth") == "", "transport back to the SGC")
	run(31.0)
	check((eng[2] as Unit).zone == e, "unit back at the SGC")

func t_ships() -> void:
	fresh(false)
	var f: Dictionary = GameState.factions["tauri"]
	f["res"] = {"supplies": 30000.0, "materials": 30000.0, "naquadah": 30000.0}
	f["pop_cap"] = 200
	var g: Dictionary = GameState.factions["goauld"]
	g["res"] = {"supplies": 30000.0, "materials": 30000.0, "naquadah": 30000.0}
	g["pop_cap"] = 200
	var orb: Orbital = world.orbital
	var a: PlanetZone = z("area51")
	var e: PlanetZone = z("earth")
	var ab: PlanetZone = z("abydos")
	GameState.set_age("tauri", 4)
	GameState.set_age("goauld", 4)
	# X-302: built at a Hangar at Area 51, flies, cannot use the gate
	var hc: Vector2i = world.find_site("hangar", "tauri", a, a.poi["hangars"], true)
	var hangar: Building = world.place_building("hangar", "tauri", a, hc, true)
	f["pop_cap"] = 200
	check(hangar.queue_unit("x302") == "", "X-302 queued at the Hangar")
	run(float(DataDB.units["x302"]["train_time"]) + 2.0)
	var xs: Array = a.units.filter(func(u: Unit) -> bool: return u.type_id == "x302")
	check(xs.size() == 1 and (xs[0] as Unit).flying, "X-302 built and flying")
	var x: Unit = xs[0]
	x.order_gate("abydos")
	check(x.orders.is_empty() and x.zone == a, "X-302 cannot take the Stargate")
	# Prometheus: shipyard at the SGC, spawns in Earth orbit (over Area 51), not as a ground unit
	var sgc: Building = _bld("sgc_command")
	world.place_near("naq_generator", "tauri", e, sgc.position + Vector3(-20, 0, 10), true)
	var yard: Building = world.place_near("shipyard", "tauri", e, sgc.position + Vector3(24, 0, 6), true)
	check(yard != null, "Shipyard placed")
	f["pop_cap"] = 200
	var pop0: int = int(f["pop"])
	check(yard.queue_unit("prometheus") == "", "Prometheus queued")
	check(yard.queue_unit("prometheus").begins_with("Limit"), "only one Prometheus")
	run(float(DataDB.units["prometheus"]["train_time"]) + 2.0)
	var ps: Array = orb.ships_of("tauri")
	check(ps.size() == 1 and str(ps[0]["loc"]) == "earth" and str(ps[0]["state"]) == "orbit", "Prometheus in Earth orbit")
	check(not e.units.any(func(u: Unit) -> bool: return u.type_id == "prometheus"), "no ground Prometheus unit")
	check(int(f["pop"]) == pop0 + 20, "Prometheus takes 20 pop")
	var p: Dictionary = ps[0]
	# docking and launching X-302s
	check(orb.dock(p, [x]) == "" and (p["docked"] as Array).size() == 1 and not a.units.has(x), "X-302 docks in the Prometheus")
	# rings up infantry at Area 51 (20 pop max)
	var troops: Array = []
	for i: int in 12:
		troops.append(spawn("rifleman", "tauri", "area51", a.poi["yard"] + Vector3(float(i % 4) * 1.5, 0, float(i / 4) * 1.5)))
	run(0.5)
	check(orb.ring_up(p, troops[5].position) == "", "rings up")
	check(orb.troop_pop(p) <= Orbital.RING_POP and orb.troop_pop(p) >= 10, "troops aboard within 20 pop (%d)" % orb.troop_pop(p))
	# hyperspace only to known worlds; takes 30-60 s
	check(orb.hyperspace(p, "tollan") != "", "no hyperspace to an unknown world")
	check(orb.hyperspace(p, "abydos") == "", "hyperspace to Abydos")
	var t0: float = float(p["eta"])
	check(t0 >= Orbital.HYPER_MIN and t0 <= Orbital.HYPER_MAX, "hyperspace time %d s in 30-60" % int(t0))
	run(t0 + 1.0)
	check(str(p["loc"]) == "abydos" and str(p["state"]) == "orbit", "Prometheus over Abydos")
	var down: Vector3 = ab.gate_pos + Vector3(0, 0, 40)
	check(orb.ring_down(p, down) == "", "rings troops down")
	check(GameState.stage(ab.id) == GameState.STAGE_EXPLORED, "a ring landing counts as visiting the planet")
	var landed: int = 0
	for u: Unit in troops:
		if u.alive and u.zone == ab and not u.in_transit:
			landed += 1
	check(landed >= 10, "troops landed on Abydos (%d)" % landed)
	check(orb.launch_fighters(p) == "" and x.zone == ab and not x.in_transit, "X-302 launched over Abydos")
	# bombardment: 3 s warning, 12 m circle, then cooldown
	var dummy: Building = world.place_near("barracks", "goauld", ab, down + Vector3(30, 0, 0), true)
	var far: Building = world.place_near("barracks", "goauld", ab, down + Vector3(30, 0, 40), true)
	g["pop_cap"] = 200
	var hp0: float = dummy.hp
	check(orb.bombard(p, dummy.position) == "", "bombard ordered")
	run(1.5)
	check(is_equal_approx(dummy.hp, hp0), "nothing hits before the 3 s warning")
	run(2.0)
	check(dummy.hp < hp0 - 150.0 and is_equal_approx(far.hp, far.max_hp), "bombard hits inside 12 m only (%d)" % int(hp0 - dummy.hp))
	check(orb.bombard(p, dummy.position).begins_with("Weapons recharging"), "bombard cooldown")
	# Ha'tak: limit, free gliders, ship battle, anti-orbit cannon
	var hk: Dictionary = orb.spawn_ship("hatak", "goauld", "abydos")
	check(int(hk["fighters"]) == 4, "Ha'tak carries 4 gliders")
	var gp: int = int(g["pop"])
	check(orb.launch_fighters(hk) == "" and int(g["pop"]) == gp, "free gliders cost no pop")
	check(orb.incoming_dps(p) > 0.0 and orb.incoming_dps(hk) > 0.0, "ships in the same orbit fight")
	var php: float = float(p["hp"])
	run(5.0)
	check(float(p["hp"]) < php, "Prometheus takes damage from the Ha'tak")
	# Planetary defences: an ODB at Area 51 hits Goa'uld ships in Earth orbit
	var oc: Vector2i = world.find_site("odb", "tauri", a, a.poi["tower"], true)
	world.place_building("odb", "tauri", a, oc, true)
	var hk2: Dictionary = orb.spawn_ship("hatak", "goauld", "earth")
	check(orb.incoming_dps(hk2) >= 30.0, "ODB fires on a Ha'tak in Earth orbit")
	check(orb.view_zone("earth") == a, "Earth orbit looks down on Area 51, never the SGC")
	# destroy a ship: pop is returned
	var gp2: int = int(g["pop"])
	hk2["hp"] = 1.0
	run(1.0)
	check(not orb.ships.has(hk2) and int(g["pop"]) == gp2 - int(DataDB.units["hatak"]["pop"]), "Ha'tak destroyed, pop freed")
	# repair over owned worlds
	p["hp"] = 1000.0
	orb.ships.erase(hk)
	orb.hyperspace(p, "earth")
	run(float(p["eta"]) + 1.0)
	var h1: float = float(p["hp"])
	run(10.0)
	check(float(p["hp"]) > h1, "Prometheus repairs in Earth orbit")
	# Al'kesh: hyperdrive and wreck
	var ak: Unit = spawn("alkesh", "goauld", "chulak", z("chulak").gate_pos + Vector3(0, 0, 30))
	check(world.hyper_unit(ak, "abydos") == "" and ak.in_transit, "Al'kesh jumps to hyperspace")
	run(float(DataDB.units["alkesh"]["hyperdrive"]) + 1.0)
	check(ak.zone == ab and not ak.in_transit and ab.units.has(ak), "Al'kesh arrives over Abydos after 90 s")
	ak.take_damage(99999.0, x)
	run(0.5)
	check(world.artifacts.any(func(ar: Artifact) -> bool: return is_instance_valid(ar) and ar.type == "hyperdrive_core" and ar.zone == ab), "downed Al'kesh leaves a hyperdrive core")

func t_ai_fleet() -> void:
	fresh(true, 2)
	var g: Dictionary = GameState.factions["goauld"]
	GameState.set_age("goauld", 4)
	GameState.set_age("tauri", 3)
	g["res"] = {"supplies": 40000.0, "materials": 40000.0, "naquadah": 40000.0}
	var fl: AIFleet = world.ai.fleet
	fl.next_alkesh_t = 0.0
	fl.next_hatak_t = 300.0
	# this test is about the raids, not the build order: start with a pad and room to house the bombers
	var chz: PlanetZone = z("chulak")
	world.place_near("glider_pad", "goauld", chz, chz.poi["base1"] + Vector3(20, 0, 16), true)
	for k3: int in 2:
		world.place_near("slave_quarters", "goauld", chz, chz.poi["base2"] + Vector3(-14.0 - float(k3) * 10.0, 0, 8), true)
	# a Tau'ri outpost on Abydos to hit
	var ab: PlanetZone = z("abydos")
	world.place_near("fob", "tauri", ab, ab.gate_pos + Vector3(30, 0, 30), true)
	world.place_near("barracks", "tauri", ab, ab.gate_pos + Vector3(44, 0, 30), true)
	var a51: PlanetZone = z("area51")
	world.place_building("research_complex", "tauri", a51, world.find_site("research_complex", "tauri", a51, a51.poi["complex"], true), true)
	var sgc_hp: Array = []
	for b: Building in z("earth").buildings:
		sgc_hp.append([b, b.hp])
	var saw_ship: bool = false
	var saw_alk: bool = false
	var placed2: bool = false
	for i: int in 26:
		if saw_ship and not placed2:
			placed2 = true
			# a fresh Tau'ri outpost for the Ha'tak (the raids above may have razed the first one)
			for k2: int in 3:
				world.place_near("barracks", "tauri", ab, ab.gate_pos + Vector3(-40.0 + float(k2) * 14.0, 0, -36), true)
		run(30.0)
		if not world.orbital.ships_of("goauld").is_empty():
			saw_ship = true
		if not fl.alkesh_units().is_empty():
			saw_alk = true
		if GameState.over:
			break
	out("  fleet: raids %d, strikes %d, ships %d, alkesh %d, t %.0f, over %s, alkesh zones %s" % [fl.raids, fl.strikes, world.orbital.ships.size(), fl.alkesh_units().size(), GameState.time, str(GameState.over), str(fl.alkesh_units().map(func(u: Unit) -> String: return u.zone.id + ("/T" if u.in_transit else "") + "/%d" % int(u.hp)))])
	check(saw_alk, "AI builds Al'kesh in Age III+")
	check(fl.raids >= 1, "AI sends an Al'kesh raid by hyperdrive")
	check(saw_ship, "AI builds a Ha'tak in Age IV")
	check(fl.strikes >= 1, "Ha'tak strikes a Tau'ri world")
	check(world.ai._count(world.ai.home(), "sky_cannon") >= 1, "AI builds a Planetary Cannon")
	var sgc_ok: bool = true
	for pr: Array in sgc_hp:
		var b2: Building = pr[0]
		if is_instance_valid(b2) and b2.alive and b2.hp < float(pr[1]) - 0.1 and b2.zone.id == "earth":
			sgc_ok = false
	check(sgc_ok, "the SGC itself is never hit from orbit")

func t_lines() -> void:
	fresh(false)
	var f: Dictionary = GameState.factions["tauri"]
	f["res"] = {"supplies": 20000.0, "materials": 20000.0, "naquadah": 20000.0}
	var e: PlanetZone = z("earth")
	var sgc: Building = _bld("sgc_command")
	var bar: Building = world.place_near("barracks", "tauri", e, sgc.position + Vector3(-18, 0, 0), true)
	var arm: Building = world.place_near("armory", "tauri", e, sgc.position + Vector3(18, 0, 0), true)
	var r: Unit = spawn("rifleman", "tauri", "earth", sgc.position + Vector3(0, 0, 14))
	check(r.display_name() == "Fusilier SG" and is_equal_approx(r.max_hp, 100.0), "base Rifleman")
	check(bar.queue_tech("upgrade", "rifle_2") == "Requires Age II", "Tier II needs Age II")
	check(bar.queue_tech("upgrade", "rifle_3").begins_with("Requires Age III"), "Tier III needs Age III")
	GameState.factions["tauri"]["age"] = 2
	check(bar.queue_tech("upgrade", "rifle_2") == "", "Veteran Rifleman upgrade started")
	run(46.0)
	check(r.display_name() == "Fusilier vétéran" and is_equal_approx(r.max_hp, 120.0) and is_equal_approx(r.dmg, 8.0 * 1.15), "existing Rifleman upgraded (HP %d, dmg %.1f)" % [int(r.max_hp), r.dmg])
	var r2: Unit = spawn("rifleman", "tauri", "earth", sgc.position + Vector3(2, 0, 14))
	check(r2.display_name() == "Fusilier vétéran" and is_equal_approx(r2.max_hp, 120.0), "new Riflemen arrive upgraded")
	check(bar.queue_tech("upgrade", "rifle_3").begins_with("Requires Age III"), "Special Forces still needs Age III")
	GameState.factions["tauri"]["age"] = 3
	check(bar.queue_tech("upgrade", "rifle_3") == "", "Special Forces started")
	check(bar.queue_tech("upgrade", "heavy_3") == "Requires Assaut lourd", "tier III needs tier II first")
	run(76.0)
	check(r.display_name() == "Forces spéciales" and is_equal_approx(r.atk_range, 20.0) and r.tier == 3, "Special Forces: +2 range, tier 3")
	var h: Unit = spawn("heavy", "tauri", "earth", sgc.position + Vector3(4, 0, 14))
	bar.queue_tech("upgrade", "heavy_2")
	run(46.0)
	bar.queue_tech("upgrade", "heavy_3")
	run(76.0)
	check(is_equal_approx(h.splash, 2.5 * 1.25) and is_equal_approx(float(h.mods["building"]), 2.6), "Heavy line: splash %.2f, vs buildings %.2f" % [h.splash, float(h.mods["building"])])
	check(is_equal_approx(float(DataDB.units["heavy"]["mods"]["building"]), 2.0), "unit data not mutated by upgrades")
	var en: Unit = spawn("engineer", "tauri", "earth", sgc.position + Vector3(6, 0, 14))
	sgc.queue_tech("upgrade", "eng_2")
	run(46.0)
	check(en.display_name() == "Ingénieur de terrain" and is_equal_approx(en.gather_mult, 1.2) and is_equal_approx(en.build_mult, 1.2), "Field Engineer: +20% gather and build")
	# general techs chain by level
	check(arm.queue_tech("upgrade", "armor_2") == "Requires Protection I", "Body Armor II needs I")
	var hp0: float = r.max_hp
	arm.queue_tech("upgrade", "armor_1")
	run(46.0)
	check(is_equal_approx(r.max_hp, hp0 * 1.1), "Body Armor I: +10% HP")
	arm.queue_tech("upgrade", "doctrine")
	run(61.0)
	bar.queue_unit("rifleman")
	check(is_equal_approx(float(bar.queue[bar.queue.size() - 1]["time"]), 15.0 * 0.8), "Training Doctrine: training 20% faster")
	bar.cancel_last()
	# veterancy
	var v: Unit = spawn("rifleman", "goauld", "earth", sgc.position + Vector3(30, 0, 30))
	v.faction = "tauri"
	v.recompute_stats()
	var base_hp: float = v.max_hp
	var base_dmg: float = v.dmg
	var base_cd: float = v.cooldown
	v.gain_xp(199.0)
	check(v.rank == 0, "no rank below 200 XP")
	v.gain_xp(2.0)
	check(v.rank == 1 and is_equal_approx(v.max_hp, base_hp * 1.1) and is_equal_approx(v.dmg, base_dmg * 1.1), "rank 1: +10% HP and damage")
	v.gain_xp(2000.0)
	check(v.rank == 2, "one rank per gain")
	v.gain_xp(2000.0)
	check(v.rank == 3 and is_equal_approx(v.max_hp, base_hp * 1.3) and is_equal_approx(v.cooldown, base_cd / 1.1), "rank 3: +30% HP/damage, faster attacks")
	# XP from real combat, scaled by pop cost
	var ab: PlanetZone = z("abydos")
	ab.reveal_all = true
	var c: Vector3 = ab.gate_pos + ab.gate_dir * 40.0
	var shooter: Unit = spawn("rifleman", "tauri", "abydos", c)
	shooter.max_hp = 9999.0
	shooter.hp = 9999.0
	for i: int in 3:
		var j: Unit = spawn("jaffa", "goauld", "abydos", c + Vector3(float(i) * 2.0, 0, 12.0))
		j.stance = Unit.STANCE_HOLD_FIRE
	run_until(func() -> bool: return count("abydos", "goauld") == 0, 90.0)
	check(shooter.rank >= 1, "killing Jaffa promotes a Rifleman (XP %d, rank %d)" % [int(shooter.xp), shooter.rank])
	var hv: Unit = spawn("heavy", "tauri", "abydos", c + Vector3(6, 0, 0))
	hv.gain_xp(300.0)
	check(hv.rank == 0, "2-pop units need twice the XP")
	# AI researches lines and techs
	fresh(true)
	GameState.factions["goauld"]["age"] = 3
	GameState.factions["goauld"]["res"] = {"supplies": 8000.0, "materials": 8000.0, "naquadah": 3000.0}
	world.ai.next_raid_t = 1e9
	run(600.0)
	var ups: Array = GameState.factions["goauld"]["upgrades"].keys()
	check(ups.size() >= 3, "AI develops upgrades (%s)" % str(ups))
	var lined: bool = false
	for u: Unit in world.all_units("goauld"):
		if u.tier >= 2:
			lined = true
	check(lined, "AI fields upgraded unit lines")

func t_movement() -> void:
	fresh(false)
	var ab: PlanetZone = z("abydos")
	var start: Vector3 = ab.gate_pos + ab.gate_dir * 30.0
	var right: Vector3 = Vector3(ab.gate_dir.z, 0, -ab.gate_dir.x)
	var goal: Vector3 = ab.clamp_pos(start + ab.gate_dir * 70.0, 20.0)
	# clutter: a staggered field of buildings between start and goal
	var placed: int = 0
	for i: int in 9:
		var p: Vector3 = start.lerp(goal, 0.3 + 0.2 * float(i / 3)) + right * (float(i % 3) - 1.0) * 14.0 + right * float((i / 3) % 2) * 6.0
		var cell: Vector2i = ab.cell_of(p)
		if ab.can_place(DataDB.buildings["quarters"], cell, "tauri") == "":
			world.place_building("quarters", "tauri", ab, cell, true)
			placed += 1
	var types: Array = ["rifleman", "rifleman", "heavy", "missile", "engineer", "rifleman"]
	var us: Array = []
	for i: int in 48:
		us.append(spawn(types[i % types.size()], "tauri", "abydos", start + right * (float(i % 8) - 3.5) * 2.0 - ab.gate_dir * float(i / 8) * 2.0))
	Unit.stuck_events = 0
	var plan: Dictionary = Formation.plan(us, goal)
	for i: int in us.size():
		var u: Unit = us[i]
		u.give({"type": "move", "pos": ab.clamp_pos(plan["dests"][i], 3.0), "face": plan["face"], "gspd": plan["speed"], "gpos": goal})
	run(30.0, 0.05)
	var stuck: int = 0
	var spread: float = 0.0
	for i: int in us.size():
		var u: Unit = us[i]
		var d: float = u.flat_dist(ab.clamp_pos(plan["dests"][i], 3.0))
		spread += d
		if d > 6.0:
			stuck += 1
	spread /= float(us.size())
	var overlaps: int = 0
	for i: int in us.size():
		for j: int in range(i + 1, us.size()):
			var a: Unit = us[i]
			var b: Unit = us[j]
			if a.flat_dist(b.position) < (a.radius + b.radius) * 0.6:
				overlaps += 1
	var facing_ok: int = 0
	for u: Unit in us:
		if absf(angle_difference(u.heading, float(plan["face"]))) < 0.35:
			facing_ok += 1
	out("  course: %d buildings, stuck %d, nudges %d, mean slot error %.2f m, overlapping pairs %d, facing %d/48" % [placed, stuck, Unit.stuck_events, spread, overlaps, facing_ok])
	check(placed >= 6, "obstacle course built (%d buildings)" % placed)
	check(stuck == 0, "no unit stuck after 30 s on a cluttered course (%d)" % stuck)
	check(overlaps <= 2, "units do not overlap on arrival (%d pairs)" % overlaps)
	check(spread < 1.5, "formation arrival spread within 1.5 m of the slots (%.2f m)" % spread)
	check(facing_ok >= 40, "units face the travel direction on arrival (%d/48)" % facing_ok)
	# steering: speed ramps up instead of jumping, and a lone unit brakes into its target
	var u1: Unit = spawn("rifleman", "tauri", "abydos", start + right * 40.0)
	u1.order_move(u1.position + ab.gate_dir * 20.0)
	world.sim_tick(0.05)
	check(u1._spd > 0.0 and u1._spd < u1.speed * 0.5, "units accelerate smoothly (%.2f m/s after 0.05 s)" % u1._spd)
	run(8.0, 0.05)
	check(u1.state == Unit.S.IDLE and u1._spd == 0.0, "unit stops cleanly at its destination")

# ------------------------------------------------------------------ economy

func t_gather() -> void:
	fresh(false)
	var e: PlanetZone = z("earth")
	var m0: float = GameState.res("tauri", "materials")
	var s0: float = GameState.res("tauri", "supplies")
	var workers: Array = []
	for u: Unit in e.units:
		if u.worker:
			workers.append(u)
	check(workers.size() == 5, "five starting Engineers")
	var mat: ResourceNode = null
	var sup: ResourceNode = null
	var bd: float = 1e9
	var bs: float = 1e9
	for r: ResourceNode in e.resources:
		var d: float = (workers[0] as Unit).flat_dist(r.position)
		if r.kind == "materials" and d < bd:
			bd = d
			mat = r
		if r.kind == "supplies" and d < bs:
			bs = d
			sup = r
	check(mat != null, "Earth has rock walls to mine")
	if mat != null:
		for i: int in 3:
			(workers[i] as Unit).order_gather(mat)
	if sup != null:
		(workers[3] as Unit).order_gather(sup)
	var wall0: float = mat.amount if mat != null else 0.0
	run(90.0)
	check(mat == null or not is_instance_valid(mat) or mat.amount < wall0 - 20.0, "Engineers dig out the rock wall (excavation)")
	check(GameState.res("tauri", "materials") >= GameState.INF_AMOUNT and GameState.res("tauri", "supplies") >= GameState.INF_AMOUNT, "Supplies and Materials stay unlimited")
	# naquadah on Abydos with a drop-off, carried by hand
	var abz: PlanetZone = z("abydos")
	world.place_near("fob", "tauri", abz, abz.gate_pos + abz.gate_dir * 24.0, true)
	var naq: ResourceNode = null
	for r: ResourceNode in abz.resources:
		if r.kind == "naquadah" and (naq == null or r.position.distance_to(abz.gate_pos) < naq.position.distance_to(abz.gate_pos)):
			naq = r
	check(naq != null, "Abydos has naquadah")
	if naq != null:
		var n0: float = GameState.res("tauri", "naquadah")
		var w: Unit = spawn("engineer", "tauri", "abydos", naq.position + Vector3(4, 0, 4))
		w.order_gather(naq)
		run_until(func() -> bool: return GameState.res("tauri", "naquadah") >= n0 + 10.0, 240.0)
		check(GameState.res("tauri", "naquadah") >= n0 + 10.0, "Naquadah gathered and delivered")
		var grove: ResourceNode = null
		for r3: ResourceNode in abz.resources:
			if r3.alive and GameState.is_infinite(r3.kind):
				grove = r3
				break
		if grove != null:
			w.order_gather(grove)
			check(w.gather_node != grove, "no point gathering unlimited Supplies off-world")

func t_build() -> void:
	fresh(false)
	var e: PlanetZone = z("earth")
	var qd: Dictionary = DataDB.buildings["quarters"]
	var cmd: Building = e.command_building("tauri")
	check(e.can_place(qd, cmd.cell, "tauri") != "", "cannot build on top of another building")
	check(e.can_place(qd, Vector2i(0, 0), "tauri") != "", "cannot build out of bounds / in rock")
	check(z("abydos").can_place(DataDB.buildings["research_lab"], z("abydos").cell_of(Vector3(0, 0, -40)), "tauri") != "", "Research Lab is Earth only")
	check(e.can_place(DataDB.buildings["fob"], e.cell_of(Vector3(0, 0, 8)), "tauri") != "", "FOB is offworld only")
	var c: Vector2i = world.find_site("quarters", "tauri", e, Vector3(-8, 0, 14), true)
	check(c.x >= 0 and e.can_place(qd, c, "tauri") == "", "valid site found on the base floor")
	var cap0: int = int(GameState.factions["tauri"]["pop_cap"])
	var b: Building = world.place_building("quarters", "tauri", e, c, false)
	check(not b.built, "new building starts as a construction site")
	var n: int = 0
	for u: Unit in e.units:
		if u.worker and n < 2:
			u.order_build(b)
			n += 1
	run_until(func() -> bool: return b.built, 90.0)
	check(b.built, "Engineers finish construction")
	check(int(GameState.factions["tauri"]["pop_cap"]) == cap0 + 10, "Crew Quarters add +10 population cap")

## Naquadah mines: placement next to crystals, output, draining the deposit, running dry; the AI keeps its own.
func t_mines() -> void:
	fresh(false)
	var ab: PlanetZone = z("abydos")
	var far: Vector3 = ab.gate_pos + ab.gate_dir * 20.0
	var why_far: String = ab.can_place(DataDB.buildings["naq_mine"], world.find_site("quarters", "tauri", ab, far, true), "tauri")
	check(why_far.begins_with("Must be built next to"), "a mine needs naquadah crystals nearby (%s)" % why_far)
	check(z("earth").can_place(DataDB.buildings["naq_mine"], z("earth").cell_of(Vector3(0, 0, 10)), "tauri") != "", "no mine on Earth")
	var mine: Building = world.place_near("naq_mine", "tauri", ab, ab.poi["naq1"], true)
	check(mine != null, "mine placed by the Abydos crystals")
	var left0: float = ab.res_amount_near(mine.position, "naquadah", 14.0 + mine.radius)
	var n0: float = GameState.res("tauri", "naquadah")
	run(60.0)
	var got: float = GameState.res("tauri", "naquadah") - n0
	check(absf(got - 24.0) < 1.5, "Lv1 mine: 24 Naquadah a minute (%.1f)" % got)
	var left1: float = ab.res_amount_near(mine.position, "naquadah", 14.0 + mine.radius)
	check(absf((left0 - left1) - got) < 1.5, "the deposit shrinks by what the mine extracts (%.1f)" % (left0 - left1))
	for rn: ResourceNode in ab.resources.duplicate():
		if rn.alive and rn.kind == "naquadah" and mine.flat_dist(rn.position) <= 14.0 + mine.radius:
			rn.amount = 0.05
	run(10.0)
	check(mine.exhausted, "the mine runs dry with its deposit")
	n0 = GameState.res("tauri", "naquadah")
	run(30.0)
	check(GameState.res("tauri", "naquadah") - n0 < 0.5, "a dry mine makes nothing")
	check(world.count_buildings("goauld", "goauld_mine") >= 2, "the Goa'uld start with mines on Chulak and P3R-636 (%d)" % world.count_buildings("goauld", "goauld_mine"))

func t_train() -> void:
	fresh(false)
	var e: PlanetZone = z("earth")
	var cmd: Building = e.command_building("tauri")
	var f: Dictionary = GameState.factions["tauri"]
	check(int(f["pop"]) == 9 and int(f["pop_cap"]) == 10, "start at 9/10 population")
	var s0: float = GameState.res("tauri", "supplies")
	check(cmd.queue_unit("engineer") == "", "queue an Engineer")
	check(cmd.queue_unit("engineer") == "", "queue a second Engineer")
	check(is_equal_approx(GameState.res("tauri", "supplies"), s0), "basic units cost no scarce resource")
	run(40.0)
	check(int(f["pop"]) == 10, "first Engineer trained (pop 10/10)")
	check(cmd.blocked_pop and cmd.queue_len() == 1, "second is held at the population cap")
	cmd.cancel_last()
	check(cmd.queue_len() == 0, "cancel refunds and clears the queue")
	GameState.factions["tauri"]["res"]["supplies"] = 0.0
	check(cmd.queue_unit("engineer") != "", "cannot queue without resources")
	check(GameState.POP_MAX == 200, "population limit is 200")

# ------------------------------------------------------------------ combat

func t_combat() -> void:
	fresh(false)
	var ab: PlanetZone = z("abydos")
	ab.reveal_all = true
	var c: Vector3 = Vector3(40, 0, 40)
	var rs: Array = []
	for i: int in 6:
		rs.append(spawn("rifleman", "tauri", "abydos", c + Vector3(float(i) * 2.0, 0, 0)))
	var js: Array = []
	for i: int in 3:
		js.append(spawn("jaffa", "goauld", "abydos", c + Vector3(float(i) * 2.0, 0, 16.0)))
	run_until(func() -> bool: return count("abydos", "goauld") == 0 or count("abydos", "tauri") == 0, 120.0)
	check(count("abydos", "goauld") == 0 or count("abydos", "tauri") == 0, "a firefight ends with one side dead")
	check(int(GameState.factions["tauri"]["stats"]["kills"]) + int(GameState.factions["goauld"]["stats"]["kills"]) > 0, "kills are recorded")
	# armor modifiers
	var rifle: Unit = spawn("rifleman", "tauri", "abydos", Vector3(-60, 0, 40))
	var heavy: Unit = spawn("heavy", "tauri", "abydos", Vector3(-62, 0, 40))
	var missile: Unit = spawn("missile", "tauri", "abydos", Vector3(-64, 0, 40))
	var serp: Unit = spawn("serpent", "goauld", "abydos", Vector3(-60, 0, 90))
	var jaf: Unit = spawn("jaffa", "goauld", "abydos", Vector3(-64, 0, 90))
	var gl: Unit = spawn("glider", "goauld", "abydos", Vector3(-68, 0, 90))
	check(is_equal_approx(Entity.damage_against(10.0, rifle.mods, serp), 6.0), "small arms x0.6 against heavy armor")
	check(is_equal_approx(Entity.damage_against(10.0, heavy.mods, serp), 15.0), "Heavy Weapons x1.5 against heavy armor")
	check(is_equal_approx(Entity.damage_against(10.0, rifle.mods, gl), 5.0), "Riflemen x0.5 against aircraft")
	check(Entity.damage_against(missile.dmg, missile.mods, gl) >= 44.0, "Missile Team does full damage to aircraft")
	check(not Entity.can_hurt(jaf.mods, gl) or jaf.faction == gl.faction, "staff weapons cannot target aircraft")
	var eng: Unit = spawn("engineer", "tauri", "abydos", Vector3(-70, 0, 40))
	check(not Entity.can_hurt(eng.mods, gl), "Engineers cannot hit aircraft")
	var nest: Building = world.place_near("mg_nest", "tauri", ab, Vector3(-60, 0, 30), true)
	check(Entity.damage_against(10.0, jaf.mods, nest) >= 14.9, "staff weapons x1.5 against buildings")
	# air unit actually dies to missiles
	for u: Unit in [rifle, heavy, serp, jaf, eng]:
		u.take_damage(99999.0, null)
	var m2: Unit = spawn("missile", "tauri", "abydos", Vector3(-66, 0, 40))
	gl.order_move(Vector3(-64, 0, 46), false, true)
	run_until(func() -> bool: return not is_instance_valid(gl) or not gl.alive, 90.0)
	check(not is_instance_valid(gl) or not gl.alive, "Missile Teams shoot down a Death Glider")
	check(is_instance_valid(m2), "test units remain valid")

# ------------------------------------------------------------------ gate

func t_gate() -> void:
	fresh(false)
	var e: PlanetZone = z("earth")
	check(world.dial("earth", "chulak", "tauri") != "", "an undiscovered address cannot be dialed")
	check(world.can_dial("earth", "earth", "tauri") != "", "a gate cannot dial itself")
	var team: Array = []
	for u: Unit in e.units:
		if not u.worker:
			team.append(u)
	for u: Unit in team:
		u.order_gate("abydos")      # one-step mode: walk up, dial, wait clear, go through
	var eg: Stargate = e.gate
	run_until(func() -> bool: return eg.state == Stargate.ST_DIAL, 30.0)
	check(eg.state == Stargate.ST_DIAL, "units reaching the gate start the dialing sequence")
	var safe: bool = true
	for u: Unit in team:
		if e.in_kawoosh_zone(u.position):
			safe = false
	check(safe, "waiting units stand outside the vortex zone")
	check(world.dial("earth", "abydos", "tauri") == "busy" or eg.is_busy(), "a busy gate queues further requests")
	world.dial_queue.clear()
	run_until(func() -> bool: return count("abydos", "tauri") == team.size(), 60.0)
	check(count("abydos", "tauri") == team.size(), "the whole team arrives on Abydos (%d/%d)" % [count("abydos", "tauri"), team.size()])
	var alive: int = 0
	for u: Unit in team:
		if is_instance_valid(u) and u.alive:
			alive += 1
	check(alive == team.size(), "nobody died to the vortex")
	check(GameState.stage("abydos") == GameState.STAGE_EXPLORED, "Abydos becomes Explored")
	check((z("abydos").gate as Stargate).state == Stargate.ST_OPEN_IN or (z("abydos").gate as Stargate).state == Stargate.ST_CLOSING or (z("abydos").gate as Stargate).state == Stargate.ST_IDLE, "far gate shows an incoming wormhole")
	run_until(func() -> bool: return not eg.is_busy(), 80.0)
	check(not eg.is_busy(), "wormhole closes on its own")
	# two-step mode + MALP
	check(world.dial("earth", "abydos", "tauri") == "", "manual dial from the gate works")
	run_until(func() -> bool: return eg.state == Stargate.ST_OPEN_OUT, 20.0)
	check(eg.state == Stargate.ST_OPEN_OUT, "wormhole opens after the chevron sequence")
	world.close_wormhole("earth")
	run_until(func() -> bool: return not eg.is_busy(), 10.0)
	check(not eg.is_busy(), "Close Gate shuts the wormhole")
	GameState.planets["tollan"]["stage"] = GameState.STAGE_KNOWN
	check(world.send_malp("earth", "tollan") == "", "MALP launched (50 Materials)")
	run_until(func() -> bool: return GameState.stage("tollan") >= GameState.STAGE_SCOUTED, 60.0)
	check(GameState.stage("tollan") == GameState.STAGE_SCOUTED, "MALP arrival marks the planet Scouted")

func t_iris() -> void:
	fresh(false)
	var ch: PlanetZone = z("chulak")
	var raiders: Array = []
	for u: Unit in ch.units:
		if u.type_id == "jaffa" and raiders.size() < 3:
			raiders.append(u)
	var lost0: int = int(GameState.factions["goauld"]["stats"]["lost"])
	for u: Unit in raiders:
		u.order_gate("earth")
	var eg: Stargate = z("earth").gate
	run_until(func() -> bool: return eg.state == Stargate.ST_INCOMING or eg.state == Stargate.ST_OPEN_IN, 40.0)
	check(eg.state == Stargate.ST_INCOMING or eg.state == Stargate.ST_OPEN_IN, "Earth sees an unscheduled incoming wormhole")
	check(GameState.stage("chulak") == GameState.STAGE_KNOWN, "the incoming wormhole is traced: Chulak discovered")
	run_until(func() -> bool: return int(GameState.factions["goauld"]["stats"]["lost"]) >= lost0 + 3, 60.0)
	check(eg.iris_closed or int(GameState.factions["goauld"]["stats"]["lost"]) >= lost0 + 3, "iris closes automatically")
	check(int(GameState.factions["goauld"]["stats"]["lost"]) == lost0 + 3 and count("earth", "goauld") == 0, "raiders die on the closed iris")
	run_until(func() -> bool: return not eg.is_busy(), 90.0)
	# iris held open
	Settings.iris_auto = false
	var more: Array = []
	for u: Unit in ch.units:
		if u.type_id == "jaffa" and more.size() < 2 and u.alive:
			more.append(u)
	for u: Unit in more:
		u.order_gate("earth")
	run_until(func() -> bool: return count("earth", "goauld") >= 2, 80.0)
	check(count("earth", "goauld") >= 2, "with the iris held open, raiders step through onto Earth")
	Settings.iris_auto = true
	# player's own teams are never stopped by the iris
	fresh(false)
	GameState.planets["chulak"]["stage"] = GameState.STAGE_KNOWN
	var sg: Unit = spawn("rifleman", "tauri", "abydos", z("abydos").gate_pos + z("abydos").gate_dir * 14.0)
	var jf: Unit = null
	for u: Unit in z("chulak").units:
		if u.type_id == "jaffa":
			jf = u
			break
	jf.order_gate("earth")
	run_until(func() -> bool: return (z("earth").gate as Stargate).state == Stargate.ST_OPEN_IN, 60.0)
	run_until(func() -> bool: return not (z("earth").gate as Stargate).is_busy(), 90.0)
	sg.order_gate("earth")
	run_until(func() -> bool: return is_instance_valid(sg) and sg.zone.id == "earth" and not sg.in_transit, 80.0)
	check(is_instance_valid(sg) and sg.alive and sg.zone.id == "earth", "returning SG units pass the iris (IDC)")

func t_kawoosh() -> void:
	fresh(false)
	var ab: PlanetZone = z("abydos")
	var victim: Unit = spawn("rifleman", "tauri", "abydos", ab.gate_pos + ab.gate_dir * 3.5)
	var bystander: Unit = spawn("rifleman", "tauri", "abydos", ab.gate_pos + ab.gate_dir * 14.0)
	victim.order_hold()
	bystander.order_hold()
	check(ab.in_kawoosh_zone(victim.position), "test unit stands inside the vortex zone")
	check(world.dial("abydos", "earth", "tauri") == "", "dial out from Abydos")
	run_until(func() -> bool: return (ab.gate as Stargate).state == Stargate.ST_OPEN_OUT, 20.0)
	check(not is_instance_valid(victim) or not victim.alive, "the unstable vortex kills anything in front of the gate")
	check(is_instance_valid(bystander) and bystander.alive, "units outside the zone are unharmed")

# ------------------------------------------------------------------ discovery / control / win-loss

func t_discovery() -> void:
	fresh(false)
	check(GameState.stage("earth") == 3 and GameState.stage("abydos") == GameState.STAGE_KNOWN, "start: Earth and Abydos known")
	check(GameState.stage("chulak") == 0 and GameState.stage("tollan") == 0 and GameState.stage("heliopolis") == 0, "start: Chulak, Tollan, Heliopolis unknown")
	for id: String in ["chulak", "tollan", "heliopolis"]:
		check(world.dial("earth", id, "tauri") != "", "cannot dial undiscovered %s" % id)
	var e: PlanetZone = z("earth")
	var lab: Building = world.place_near("research_lab", "tauri", e, Vector3(-10, 0, 14), true)
	check(lab != null, "Research Lab placed on Earth")
	check(lab.queue_tech("research", "translate_cartouche") != "", "cartouche research locked until the cartouche is visited")
	var ab: PlanetZone = z("abydos")
	var explorer: Unit = spawn("rifleman", "tauri", "abydos", ab.poi["cartouche"] + Vector3(3, 0, 3))
	run(2.0)
	check(GameState.flags.has("cartouche") and GameState.stage("tollan") == GameState.STAGE_KNOWN, "reaching the cartouche reveals Tollan")
	GameState.factions["tauri"]["res"] = {"supplies": 2000.0, "materials": 2000.0, "naquadah": 500.0}
	check(lab.queue_tech("research", "translate_cartouche") == "", "Translate the Cartouche can now be researched")
	check(lab.queue_tech("research", "dialing_logs") != "", "one research project at a time")
	run(95.0)
	check(GameState.stage("heliopolis") == GameState.STAGE_KNOWN, "research reveals Heliopolis")
	check(lab.queue_tech("research", "dialing_logs") == "", "Analyze Goa'uld Dialing Logs queued")
	run(125.0)
	check(GameState.stage("chulak") == GameState.STAGE_KNOWN, "research reveals Chulak")
	check(world.can_dial("earth", "chulak", "tauri") == "", "Chulak can now be dialed")
	var he: PlanetZone = z("heliopolis")
	var n0r: float = GameState.res("tauri", "naquadah")
	spawn("rifleman", "tauri", "heliopolis", he.poi["ruins"] + Vector3(2, 0, 2))
	run(2.0)
	check(GameState.res("tauri", "naquadah") >= n0r + 200.0 and GameState.flags.has("ruins"), "Heliopolis ruins grant 200 naquadah once")
	check(is_instance_valid(explorer), "explorer still valid")

func t_control() -> void:
	fresh(false)
	var ab: PlanetZone = z("abydos")
	check(GameState.owner_of("abydos") == "neutral", "Abydos starts neutral")
	check(GameState.owner_of("chulak") == "goauld" and GameState.owner_of("tollan") == "goauld", "Chulak and Tollan start Goa'uld")
	var fob: Building = world.place_near("fob", "tauri", ab, ab.gate_pos + ab.gate_dir * 24.0, true)
	world.on_building_changed(fob, false)
	check(GameState.owner_of("abydos") == "tauri", "a FOB claims the planet")
	check(ab.can_place(DataDB.buildings["fob"], world.find_site("quarters", "tauri", ab, ab.gate_pos + ab.gate_dir * 34.0, true), "tauri") != "", "only one FOB per planet")
	check(world.gift_abydos().begins_with("Nobody can speak"), "aid needs someone who can talk to Nagada")
	GameState.flags["research_translate_cartouche"] = true
	check(world.gift_abydos() == "", "aid accepted once the cartouche is translated")
	check(GameState.owner_of("abydos") == "allied" and count("abydos", "tauri", "militia") > 0, "Abydos allied: militia join")
	var n0: float = GameState.res("tauri", "naquadah")
	run(60.0)
	check(absf(GameState.res("tauri", "naquadah") - n0 - 40.0 - World.ABYDOS_TRADE) < 1.5, "allied Abydos: +40 control bonus and +%d trade per minute (%.1f)" % [int(World.ABYDOS_TRADE), GameState.res("tauri", "naquadah") - n0])
	var gar: Building = world.place_near("garrison", "goauld", ab, ab.gate_pos + ab.gate_dir * 44.0 + Vector3(20, 0, 0), true)
	world.on_building_changed(gar, false)
	check(GameState.owner_of("abydos") == "contested", "two command posts: contested")
	fob.take_damage(999999.0, null)
	check(GameState.owner_of("abydos") == "goauld", "FOB destroyed: Abydos falls to the Goa'uld")
	gar.take_damage(999999.0, null)
	check(GameState.owner_of("abydos") == "neutral", "garrison destroyed: back to neutral")

func t_winloss() -> void:
	fresh(false)
	(z("earth").command_building("tauri") as Building).take_damage(9999999.0, null)
	check(GameState.over and not GameState.victory, "losing Stargate Command is defeat")
	fresh(false)
	(z("tollan").command_building("goauld") as Building).take_damage(9999999.0, null)
	check(not GameState.over, "destroying an outpost alone is not victory")
	(z("chulak").command_building("goauld") as Building).take_damage(9999999.0, null)
	check(GameState.over and GameState.victory, "destroying the Palace and every garrison is victory")
	fresh(false)
	for id: String in ["abydos", "heliopolis"]:
		var zz: PlanetZone = z(id)
		var g: Building = world.place_near("garrison", "goauld", zz, zz.gate_pos + zz.gate_dir * 30.0, true)
		world.on_building_changed(g, false)
	run(World.KINSEY_TIME - 10.0)
	check(not GameState.over, "Kinsey countdown has not expired 10 s early")
	run(15.0)
	check(GameState.over and not GameState.victory, "Goa'uld holding every contested world for 5 minutes is defeat")

# ------------------------------------------------------------------ AI

func _mil(faction: String) -> int:
	var n: int = 0
	for u: Unit in world.all_units(faction):
		if not u.worker and not u.is_guard:
			n += 1
	return n

func t_ai_progress() -> void:
	fresh(true)
	var mil0: int = _mil("goauld")
	var ab: PlanetZone = z("abydos")
	# give the AI something to find: a small player outpost on Abydos
	world.place_near("fob", "tauri", ab, ab.gate_pos + ab.gate_dir * 24.0, true)
	for i: int in 3:
		spawn("engineer", "tauri", "abydos", ab.gate_pos + ab.gate_dir * 30.0 + Vector3(float(i) * 2.0, 0, 0))
	run(300.0)
	var st: Dictionary = GameState.factions["goauld"]["stats"]
	check(float(st["gathered"]) > 300.0, "AI economy gathers resources in 5 min (%d)" % int(float(st["gathered"])))
	check(int(st["trained"]) >= 4 and _mil("goauld") > mil0, "AI trains an army (%d trained, %d military)" % [int(st["trained"]), _mil("goauld")])
	var sites: int = 0
	for b: Building in z("chulak").buildings:
		if b.faction == "goauld":
			sites += 1
	check(sites >= 8, "AI base intact / growing (%d buildings)" % sites)
	var scouted: bool = run_until(func() -> bool: return float(world.ai.known["abydos"]["t"]) > 0.0, 200.0)
	check(scouted, "AI scouts Abydos through the gate")
	var raided: bool = run_until(func() -> bool: return count("abydos", "goauld") >= 3, 420.0)
	check(raided, "AI sends a raid through the gate to Abydos (t=%d s)" % int(GameState.time))
	check(GameState.stage("chulak") >= GameState.STAGE_KNOWN, "the raid's wormhole is traced back to Chulak")
	check(world.ai.max_idle <= 60.0, "AI never idle > 60 s with resources (max %.0f s)" % world.ai.max_idle)
	out("  " + world.ai.debug_text().replace("\n", "\n  "))

func t_ai_retreat() -> void:
	fresh(true)
	world.ai.next_raid_t = 1e9
	world.ai.next_scout_t = 1e9
	var ab: PlanetZone = z("abydos")
	var c: Vector3 = ab.gate_pos + ab.gate_dir * 40.0
	var party: Array = []
	for i: int in 4:
		party.append(spawn("jaffa", "goauld", "abydos", ab.gate_pos + ab.gate_dir * 16.0 + Vector3(float(i) * 2.0 - 3.0, 0, 0)))
	var sq: AISquad = world.ai._make_squad("raid", "abydos", party)
	sq.set_state("attack")
	for i: int in 14:
		spawn("rifleman", "tauri", "abydos", c + Vector3(float(i % 7) * 2.0 - 6.0, 0, float(i / 7) * 2.0))
	var retreated: bool = run_until(func() -> bool: return sq.state == "retreat" or sq.state == "done", 40.0)
	check(retreated and sq.failed, "a squad outnumbered more than 2:1 retreats")
	var got_home: bool = run_until(func() -> bool:
		for u: Unit in party:
			if is_instance_valid(u) and u.alive and u.zone.id == "chulak":
				return true
		return sq.alive_units().is_empty(), 120.0)
	check(got_home, "survivors fall back through the gate (or die trying)")
	run(2.0)  # let the AI close the squad (that is when a failed raid raises fail_mult)
	check(float(world.ai.fail_mult["abydos"]) > 1.0 or sq.alive_units().size() > 0, "AI adapts: target marked as tougher after a failed raid")

func t_ai_recall() -> void:
	fresh(true)
	world.ai.next_raid_t = 1e9
	world.ai.next_scout_t = 1e9
	var ab: PlanetZone = z("abydos")
	var party: Array = []
	for i: int in 4:
		party.append(spawn("jaffa", "goauld", "abydos", ab.gate_pos + ab.gate_dir * 20.0 + Vector3(float(i) * 2.0 - 3.0, 0, 0)))
	var sq: AISquad = world.ai._make_squad("assault", "abydos", party)
	sq.set_state("attack")
	run(5.0)
	var ch: PlanetZone = z("chulak")
	var pal: Building = ch.command_building("goauld")
	for i: int in 30:
		spawn("heavy", "tauri", "chulak", pal.position + Vector3(float(i % 10) * 2.0 - 9.0, 0, 26.0 + float(i / 10) * 2.0))
	var recalled: bool = run_until(func() -> bool: return world.ai.recalling, 30.0)
	check(recalled, "AI raises the recall when Chulak is attacked in force")
	check(sq.state == "retreat" or sq.state == "done", "expeditionary squad ordered home")
	var back: bool = run_until(func() -> bool:
		for u: Unit in party:
			if is_instance_valid(u) and u.alive and u.zone.id == "chulak":
				return true
		return false, 150.0)
	check(back, "recalled Jaffa come back through the gate")

func t_ai_counter() -> void:
	fresh(true)
	world.ai.next_raid_t = 1e9
	world.ai.next_scout_t = 1e9
	GameState.factions["goauld"]["age"] = 2   # Phase 2: Death Gliders need Goa'uld Age II
	var ch: PlanetZone = z("chulak")
	world.place_near("glider_pad", "goauld", ch, ch.poi["base3"] if ch.poi.has("base3") else ch.poi["base1"], true)
	run(15.0)
	var g0: float = float(world.ai.weights["glider"])
	check(g0 > 0.1, "baseline: gliders are part of the mix (%.2f)" % g0)
	var tl: PlanetZone = z("tollan")
	var post: Building = tl.command_building("goauld")
	for i: int in 8:
		var m: Unit = spawn("missile", "tauri", "tollan", post.position + Vector3(float(i) * 2.0 - 8.0, 0, 30.0))
		m.stance = Unit.STANCE_HOLD_FIRE
	run(15.0)
	var g1: float = float(world.ai.weights["glider"])
	check(g1 < g0 * 0.5, "after seeing many Missile Teams the AI builds far fewer gliders (%.2f -> %.2f)" % [g0, g1])
	check(int(world.ai.seen_comp()["missile"]) >= 4, "AI remembers the composition it saw")

func t_ai_focus() -> void:
	fresh(false, 1)
	var ab: PlanetZone = z("abydos")
	var j: Unit = spawn("jaffa", "goauld", "abydos", Vector3(40, 0, 40))
	var a: Unit = spawn("rifleman", "tauri", "abydos", Vector3(40, 0, 48))
	var b: Unit = spawn("rifleman", "tauri", "abydos", Vector3(43, 0, 49.5))
	b.hp = b.max_hp * 0.25
	ab.rebuild_hash()
	check(j.pick_target(20.0) == b, "Normal: Jaffa focus the wounded target over the nearest")
	var h: Unit = spawn("heavy", "tauri", "abydos", Vector3(37, 0, 50))
	ab.rebuild_hash()
	b.hp = b.max_hp
	check(j.pick_target(20.0) == h, "Normal: Jaffa prioritise Heavy Weapons")
	GameState.difficulty = 0
	check(j.pick_target(20.0) == a, "Easy: no focus fire, nearest target")
	GameState.difficulty = 1
	check(is_instance_valid(a), "units valid")

func t_ai_wins() -> void:
	fresh(true, 1)
	var t1: int = Time.get_ticks_msec()
	var mem0: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var marks: Array = []
	var ages: Dictionary = {}
	var hatak_seen: bool = false
	var alkesh_max: int = 0
	var lost_at: float = -1.0
	var lost_why: String = ""
	for minute: int in 62:
		for half: int in 2:
			run(30.0)
			for n: int in range(2, 5):
				if GameState.age("goauld") >= n and not ages.has(n):
					ages[n] = GameState.time / 60.0
			for s: Dictionary in world.orbital.ships:
				if str(s["faction"]) == "goauld" and str(s["type"]) == "hatak":
					hatak_seen = true
			var ak: int = 0
			for zz: PlanetZone in world.zone_list:
				for c: Node in zz.ent_root.get_children():
					if c is Unit and (c as Unit).alive and (c as Unit).type_id == "alkesh":
						ak += 1
			alkesh_max = maxi(alkesh_max, ak)
		if minute % 5 == 4:
			marks.append("t=%d min  goauld mil %d  owned %d  age %d  res %d/%d/%d  goal: %s" % [minute + 1, _mil("goauld"), GameState.planets_owned("goauld"), GameState.age("goauld"), roundi(GameState.res("goauld", "supplies")), roundi(GameState.res("goauld", "materials")), roundi(GameState.res("goauld", "naquadah")), world.ai.goal])
		if GameState.over and lost_at < 0.0:
			# note when the passive player loses, then let the AI play on to check its late game
			lost_at = GameState.time / 60.0
			lost_why = GameState.over_reason
			GameState.over = false
		if lost_at >= 0.0:
			world.loss_timer = -1e9
			if world.zones["earth"].command_building("tauri") == null or minute >= 61 or (ages.has(4) and hatak_seen and alkesh_max > 0):
				break
	for m: String in marks:
		out("  " + m)
	var pads: Array = []
	for b: Building in world.ai.home().buildings:
		if b.alive and b.faction == "goauld" and (b.type_id == "glider_pad" or b.type_id == "palace"):
			pads.append("%s built=%s q=%s pop_block=%s" % [b.type_id, str(b.built), str(b.queue.map(func(q: Dictionary) -> String: return str(q["id"]))), str(b.blocked_pop)])
	var gb: Dictionary = {}
	for zz2: PlanetZone in world.zone_list:
		for b2: Building in zz2.buildings:
			if b2.alive and b2.faction == "goauld":
				var k3: String = zz2.id + ":" + b2.type_id + ("" if b2.built else "(site)")
				gb[k3] = int(gb.get(k3, 0)) + 1
	out("  AI buildings: %s  stats %s" % [str(gb), str(GameState.factions["goauld"]["stats"])])
	out("  AI home: %s  pop %d/%d  idle_reason: %s" % [str(pads), int(GameState.factions["goauld"]["pop"]), int(GameState.factions["goauld"]["pop_cap"]), world.ai.goal])
	out("  AI ages: %s   Al'kesh max %d, Ha'tak seen %s, fleet raids %d, strikes %d" % [str(ages), alkesh_max, str(hatak_seen), world.ai.fleet.raids, world.ai.fleet.strikes])
	var mem1: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	out("  soak: %.0f game min in %.1f s real, memory %.0f -> %.0f MB" % [GameState.time / 60.0, float(Time.get_ticks_msec() - t1) / 1000.0, mem0, mem1])
	check(lost_at >= 30.0 and lost_at <= 46.0, "AI defeats a passive player in about 35-45 game minutes (lost at %.1f min: %s)" % [lost_at, lost_why])
	check(ages.has(2) and float(ages[2]) <= 13.5, "AI reaches Age II by 13.5 min (%.1f)" % float(ages.get(2, -1.0)))
	check(ages.has(3) and float(ages[3]) <= 30.0, "AI reaches Age III by 30 min (%.1f)" % float(ages.get(3, -1.0)))
	check(ages.has(4) and float(ages[4]) <= 50.0, "AI reaches Age IV by 50 min (%.1f)" % float(ages.get(4, -1.0)))
	check(alkesh_max > 0 and hatak_seen, "AI fields Al'kesh (max %d) and a Ha'tak (%s)" % [alkesh_max, str(hatak_seen)])
	check(world.ai.max_idle <= 60.0, "AI never idle > 60 s with resources over the whole game (max %.0f s)" % world.ai.max_idle)
	check(mem1 < mem0 + 400.0, "memory stable")

## Fingerprint of everything a save must keep, rounded so float noise does not matter.
func _fingerprint() -> Dictionary:
	var fp: Dictionary = {}
	fp["time"] = snappedf(GameState.time, 0.01)
	for f: String in ["tauri", "goauld"]:
		var fd: Dictionary = GameState.factions[f]
		fp[f + "_res"] = [roundi(GameState.res(f, "supplies")), roundi(GameState.res(f, "materials")), roundi(GameState.res(f, "naquadah"))]
		fp[f + "_pop"] = [int(fd["pop"]), int(fd["pop_cap"])]
		fp[f + "_age"] = GameState.age(f)
	fp["flags"] = GameState.flags.keys().size()
	fp["artifacts_delivered"] = GameState.artifacts.duplicate()
	for zz: PlanetZone in world.zone_list:
		var ut: Dictionary = {}
		var hp: float = 0.0
		var xp: float = 0.0
		var stepping: int = 0   # mid-wormhole units: a loaded game puts them back by their gate
		for c: Node in zz.ent_root.get_children():
			if c is Unit and (c as Unit).alive:
				var u: Unit = c
				if u.in_transit and u.zone == zz and not zz.units.has(u):
					stepping += 1
				var k: String = u.faction + ":" + u.type_id
				ut[k] = int(ut.get(k, 0)) + 1
				hp += u.hp
				xp += u.xp
		var bt: Dictionary = {}
		var bhp: float = 0.0
		var q: int = 0
		for b: Building in zz.buildings:
			if b.alive:
				var k2: String = b.faction + ":" + b.type_id + (":built" if b.built else ":site")
				bt[k2] = int(bt.get(k2, 0)) + 1
				bhp += b.hp
				q += b.queue.size()
		var rs: float = 0.0
		for r: Node3D in zz.resources:
			rs += float(r.get("amount"))
		var arts: int = 0
		for a: Artifact in zz.artifacts:
			if is_instance_valid(a) and a.alive:
				arts += 1
		fp[zz.id] = [ut, roundi(hp), roundi(xp), bt, roundi(bhp), q, roundi(rs), zz.resources.size(), arts, zz.units.size() + stepping]
	fp["ships"] = world.orbital.ships.size()
	fp["transits"] = world.transits.size()
	fp["ai"] = [world.ai.raids_done, world.ai.assaults_done, world.ai.squads.size(), snappedf(world.ai.next_raid_t, 0.1), world.ai.goal]
	return fp

func _save_roundtrip(label: String) -> void:
	var before: Dictionary = _fingerprint()
	check(SaveGame.write(world, _test_slot()), "%s: save written" % label)
	var data: Dictionary = SaveGame.read(_test_slot())
	check(not data.is_empty(), "%s: save read back" % label)
	remove_child(world)
	world.free()
	GameState.reset(1)
	world = World.new()
	world.enable_ai = true
	world.with_ui = false
	world.paused = true
	world.load_data = data
	add_child(world)
	var after: Dictionary = _fingerprint()
	var diffs: Array = []
	for k: String in before:
		if str(before[k]) != str(after.get(k, null)):
			diffs.append("%s: %s -> %s" % [k, str(before[k]), str(after.get(k, null))])
	check(diffs.is_empty(), "%s: state matches after load%s" % [label, "" if diffs.is_empty() else "\n      " + "\n      ".join(PackedStringArray(diffs))])
	# the loaded game keeps running
	run(30.0)
	check(not GameState.over or GameState.victory == false, "%s: loaded game runs on" % label)

func t_save() -> void:
	fresh(true)
	GameState.add_res("tauri", "materials", 2000, false)
	GameState.add_res("tauri", "supplies", 2000, false)
	EarthSectors.open_sector(world, "B", true)
	var ab: PlanetZone = z("abydos")
	GameState.discover("abydos", 2)
	for i: int in 6:
		spawn("rifleman", "tauri", "abydos", ab.gate_pos + Vector3(-6.0 + 2.0 * float(i), 0, 10))
	world.place_near("fob", "tauri", ab, ab.gate_pos + Vector3(14, 0, 14), true)
	var rr: Unit = spawn("engineer", "tauri", "abydos", ab.gate_pos + Vector3(0, 0, 14))
	rr.gain_xp(5000.0)
	world.orbital.spawn_ship("prometheus", "tauri", "abydos")
	run(1200.0, 0.2)
	out("  t=%.0f s, ai goal: %s" % [GameState.time, world.ai.goal])
	_save_roundtrip("min 20")
	run(1500.0, 0.2)
	_save_roundtrip("min 45")
	check(SaveGame.info(_test_slot()).has("time"), "slot info readable")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(_test_slot())))

func t_ux() -> void:
	fresh(false)
	# game speed and pause (World._process path)
	world.paused = false
	var t0: float = GameState.time
	world.speed = 2.0
	world._process(0.05)
	check(absf(GameState.time - t0 - 0.1) < 0.001, "x2 speed doubles the sim step")
	world.speed = 0.5
	t0 = GameState.time
	world._process(0.1)
	check(absf(GameState.time - t0 - 0.05) < 0.001, "x0.5 speed halves it")
	world.user_paused = true
	t0 = GameState.time
	world._process(0.1)
	check(GameState.time == t0, "P pause stops the simulation")
	world.user_paused = false
	world.speed = 2.0
	t0 = GameState.time
	world._process(0.1)
	check(absf(GameState.time - t0 - 0.2) < 0.001, "large x2 step is split into sub-steps but keeps total time")
	world.speed = 1.0
	world.paused = true
	# HUD screens built in memory
	var pc: PlayerController = PlayerController.new()
	world.add_child(pc)
	pc.setup(world)
	var h: Hud = Hud.new()
	world.add_child(h)
	h.setup(world, pc)
	h.change_speed(1)
	check(world.speed == 1.5, "+ raises speed to x1.5")
	h.change_speed(1)
	h.change_speed(1)
	check(world.speed == 2.0, "speed caps at x2")
	for i: int in 5:
		h.change_speed(-1)
	check(world.speed == 0.5, "speed floors at x0.5")
	world.speed = 1.0
	h.toggle_screen("tech")
	check(h.tech.visible and h.tech.body.get_child_count() >= 2, "tech tree opens with content")
	var e1: Array = TechPanel.entries("tauri", 1)
	var e4: Array = TechPanel.entries("tauri", 4)
	check(e1.size() >= 5 and e4.size() >= 3, "tech tree lists Tau'ri entries in Age I (%d) and Age IV (%d)" % [e1.size(), e4.size()])
	var states: Dictionary = {}
	for e: Dictionary in e1 + e4:
		states[str(e["state"])] = true
	check(states.has("ready") and states.has("locked"), "tech tree shows available and locked items")
	h.tech.faction = "goauld"
	h.tech.refresh()
	check(TechPanel.entries("goauld", 1).size() >= 3, "tech tree has a Goa'uld side")
	h.toggle_screen("economy")
	check(h.economy.visible and not h.tech.visible, "economy screen replaces tech tree")
	world.paused = false
	world.fixed_dt = 0.1
	for i: int in 700:
		world.sim_tick(0.1)
	var inc: Dictionary = GameState.income_per_min("tauri")
	check(not inc.has("Pentagon funding"), "no Pentagon funding income any more (supplies are unlimited)")
	GameState.flags["abydos_allied"] = true
	for i2: int in 700:
		world.sim_tick(0.1)
	inc = GameState.income_per_min("tauri")
	check(inc.has("Abydonian trade") and float(inc["Abydonian trade"]["naquadah"]) > 40.0, "income tracks Abydonian trade (%s)" % str(inc.get("Abydonian trade", {})))
	h.economy.refresh()
	check(h.economy.body.get_child_count() >= 8, "economy screen fills in")
	h.toggle_screen("economy")
	check(not h.economy.visible, "F8 again closes it")
	var obj: Array = Objectives.current(world)
	check(obj.size() >= 2 and str(obj).contains("Abydos"), "objectives suggest the next steps: %s" % str(obj))
	h.objectives._refresh()
	check(h.objectives.list.text != "", "objectives box shows text")
	pc.menu = "build"
	h._refresh()
	check(h.command_nav.visible and not h.command_next.disabled, "large build menus show a mouse-accessible next page")
	h.command_next.pressed.emit()
	var back_index: int = h.cmds.find_custom(func(command: Dictionary) -> bool: return str(command["id"]) == "back")
	check(h._command_page == 1 and back_index >= h.cmd_buttons.size(), "advanced construction commands are on the second page")
	h._cmd_pressed(back_index - h.cmd_buttons.size())
	check(pc.menu.is_empty() and not h.command_nav.visible, "returning from the second page resets the command card")
	var abydos: PlanetZone = z("abydos")
	world.place_near("fob", "tauri", abydos, abydos.gate_pos + abydos.gate_dir * 24.0, true, true)
	GameState.artifacts["cartouche_rubbing"] = 1
	h.age_panel._sync()
	var sgc: Building = z("earth").command_building("tauri")
	h.age_panel.advance.pressed.emit()
	check(GameState.flags.has("aging_tauri") and sgc.queue.any(func(item: Dictionary) -> bool: return item["kind"] == "age"), "age panel advances through the normal SGC production queue")
	# save / load menu
	check(GameMenus.slot_text("slot3").contains("Partie 3"), "French slot label")
	var vb: VBoxContainer = VBoxContainer.new()
	h.add_child(vb)
	GameMenus.build_slots(vb, true, world, func() -> void: pass, func(_s: String) -> void: pass)
	check(vb.get_child_count() == 5, "save menu lists 3 slots plus header and back")
	world.paused = true
	h.queue_free()
	pc.queue_free()

func _test_slot() -> String:
	return "test_%d" % OS.get_process_id()


## Episode 1 played start to finish by scripted "player" orders: every step must be completable.
func t_tutorial() -> void:
	if world != null:
		remove_child(world)
		world.free()
	GameState.reset(0)
	GameState.flags["tutorial_mode"] = true
	world = World.new()
	world.with_ui = false
	world.paused = true
	add_child(world)
	var tu: Tutorial = world.tutorial
	check(tu != null and not world.enable_ai, "tutorial mode: scripted mission, Goa'uld AI off")
	var at := func(sid: String, max_s: float) -> bool:
		return run_until(func() -> bool: return tu.id() == sid, max_s)
	check(at.call("incoming", 10.0), "camera step passes")
	check(at.call("reinforce", 90.0), "the gate-room intruders are beaten by the starting soldiers")
	var e: PlanetZone = z("earth")
	var bar: Building = null
	for b: Building in e.buildings:
		if b.type_id == "barracks":
			bar = b
	GameState.add_res("tauri", "naquadah", 500.0, false)
	var trained: bool = run_until(func() -> bool:
		if bar.queue.size() < 2:
			bar.queue_unit("rifleman")
		return tu.id() == "malp", 300.0)
	check(trained, "training soldiers at the Barracks completes the reinforce step (%s, %d soldiers)" % [tu.id(), tu._military("tauri", "earth", false)])
	check(world.send_malp("earth", "abydos") == "", "the MALP can be sent to Abydos")
	check(at.call("abydos", 90.0), "the MALP scouts Abydos")
	var mil: Array = e.units.filter(func(u: Unit) -> bool: return u.alive and u.is_military() and not u.probe)
	for u: Unit in mil:
		u.order_gate("abydos")
	check(at.call("nagada", 120.0), "the team reaches Abydos through the gate")
	var ab: PlanetZone = z("abydos")
	for u2: Unit in ab.units:
		if u2.faction == "tauri" and not u2.probe:
			u2.order_move(ab.snap(ab.poi["nagada"]))
	check(at.call("fob", 180.0), "the team finds Nagada")
	world.place_near("fob", "tauri", ab, ab.gate_pos + ab.gate_dir * 22.0, true)
	for u3: Unit in ab.units:
		if u3.faction == "tauri" and not u3.probe:
			u3.order_move(ab.gate_pos + ab.gate_dir * 14.0)
	check(at.call("raid", 10.0), "building a FOB on Abydos triggers the raid")
	for i2: int in 4:
		spawn("heavy", "tauri", "abydos", ab.gate_pos + ab.gate_dir * 16.0 + Vector3(float(i2) * 2.0, 0, 0))
	check(at.call("chulak", 180.0), "the raid on Abydos is beaten")
	check(GameState.stage("chulak") >= GameState.STAGE_KNOWN, "Chulak's address is learnt from the raiders")
	for u4: Unit in ab.units:
		if u4.faction == "tauri" and not u4.probe and u4.is_military():
			u4.order_gate("chulak")
	check(at.call("rescue", 150.0), "six soldiers reach Chulak")
	var ch: PlanetZone = z("chulak")
	for u5: Unit in ch.units:
		if u5.faction == "tauri" and not u5.probe:
			u5.order_move(tu.pen_pos + Vector3(0, 0, 12), false, true)
	check(at.call("gliders", 180.0), "the pen guards are defeated")
	check(tu.hero != null and tu.hero.alive and tu.hero.faction == "tauri", "the First Prime defects to the Tau'ri")
	check(at.call("escape", 120.0), "the gliders are dealt with")
	check(tu.captives.size() == 5, "five captives are freed")
	for u6: Unit in ch.units.duplicate():
		if u6.faction == "tauri" and not u6.probe:
			u6.order_gate("earth")
	var okx: bool = at.call("iris", 200.0)
	check(okx, "everyone escapes through the gate to Earth (left %d)" % tu._left_on_chulak())
	Settings.iris_auto = true
	run_until(func() -> bool: return GameState.over, 5.0)
	check(GameState.over and GameState.victory, "closing the iris ends the episode with a victory")


## Capturing a Goa'uld world frees its slaves and opens Jaffa recruitment; Free Jaffa talk wounded Jaffa round.
func t_jaffa() -> void:
	fresh(false)
	GameState.set_age("tauri", 2)
	var tl: PlanetZone = z("tollan")
	check(GameState.owner_of("tollan") == "goauld", "Tollan starts as a Goa'uld outpost")
	check(GameState.building_locked("tauri", "jaffa_camp") != "", "Rebel Jaffa Camp locked before any world is liberated")
	var slaves: int = count("tollan", "goauld", "slave")
	# the assault: every Goa'uld soldier and building on Tollan falls
	for u: Unit in tl.units.duplicate():
		if u.faction == "goauld" and u.type_id != "slave":
			u.die(null)
	for b: Building in tl.buildings.duplicate():
		if b.faction == "goauld" and b.alive:
			b.die(null)
	run(1.0)
	check(GameState.owner_of("tollan") != "goauld", "Tollan is no longer Goa'uld once its garrison falls")
	var fob: Building = world.place_near("fob", "tauri", tl, tl.gate_pos + tl.gate_dir * 20.0, true)
	world.update_ownership(tl)  # a finished construction does this; prebuilt placement doesn't
	check(fob != null and GameState.owner_of("tollan") == "tauri", "a FOB claims Tollan")
	check(GameState.is_liberated("tollan") and GameState.flags.has("jaffa_freed"), "Tollan is liberated")
	check(count("tollan", "goauld", "slave") == 0 and count("tollan", "tauri", "militia") >= slaves and slaves > 0, "its %d slaves are freed and join as militia" % slaves)
	check(GameState.building_locked("tauri", "jaffa_camp") == "", "Rebel Jaffa Camp unlocked")
	var cdef: Dictionary = DataDB.buildings["jaffa_camp"]
	check(z("abydos").can_place(cdef, z("abydos").cell_of(z("abydos").gate_pos + Vector3(30, 0, 30)), "tauri").begins_with("Only on a liberated"), "the camp can't go on a world with no Jaffa")
	var camp: Building = world.place_building("jaffa_camp", "tauri", tl, world.find_site("jaffa_camp", "tauri", tl, tl.gate_pos + tl.gate_dir * 34.0, true), true)
	check(camp != null and camp.type_id == "jaffa_camp", "a Rebel Jaffa Camp stands on Tollan")
	var naq0: float = GameState.res("tauri", "naquadah")
	check(camp.queue_unit("free_jaffa") == "", "the camp trains Free Jaffa")
	check(is_equal_approx(naq0 - GameState.res("tauri", "naquadah"), 25.0), "each Free Jaffa costs 25 naquadah (symbiote supply)")
	var got: bool = run_until(func() -> bool: return count("tollan", "tauri", "free_jaffa") >= 1, 40.0)
	check(got, "a Free Jaffa is trained")
	# Isolate persuasion from the freed militia, who otherwise sometimes
	# kill the wounded unit before the first check on the next whole second.
	for ally: Unit in tl.units:
		if ally.faction == "tauri":
			ally.stance = Unit.STANCE_HOLD_FIRE
			ally.order_stop()
	var fj: Unit = null
	for u2: Unit in tl.units:
		if u2.type_id == "free_jaffa":
			fj = u2
	fj.stance = Unit.STANCE_HOLD_FIRE
	# stop it walking to the rally point, or it can wander out of talking range
	fj.order_stop()
	run(0.3)
	var p: Vector3 = tl.nearest_free_pos(fj.position + Vector3(3, 0, 0))
	check(fj.flat_dist(p)<=World.PERSUADE_RANGE,"wounded visitor is in talking range")
	var hurt: Unit = spawn("jaffa", "goauld", "tollan", p)
	hurt.stance = Unit.STANCE_HOLD_FIRE
	hurt.hp = hurt.max_hp * 0.2
	var fit: Unit = spawn("jaffa", "goauld", "tollan", p + Vector3(0, 0, 3))
	fit.stance = Unit.STANCE_HOLD_FIRE
	var won: bool = run_until(func() -> bool: return not hurt.alive, 40.0)
	check(won and count("tollan", "tauri", "free_jaffa") >= 2, "a badly wounded Jaffa next to a Free Jaffa joins the rebellion")
	check(fit.alive and fit.faction == "goauld", "a healthy Jaffa keeps his loyalty")
	check(GameState.flags.has("first_persuaded"), "the first defection is announced")


## Cimmeria (Thor's Hammer), the Nox world (no fighting, healing), Tollana (contact bonus), Heru'ur's domain.
func t_teams() -> void:
	fresh(false)
	var ab: PlanetZone = z("abydos")
	var c: Vector3 = ab.gate_pos + ab.gate_dir * 20.0
	var taken: Dictionary = {}
	for o: Unit in world.all_units("tauri"):
		if o.team > 0:
			taken[o.team] = int(taken.get(o.team, 0)) + 1
	var free_n: int = 1
	while taken.has(free_n):
		free_n += 1
	var us: Array = []
	for i: int in 5:
		us.append(spawn("rifleman" if i < 3 else "heavy", "tauri", "abydos", c + Vector3(float(i) * 2.0, 0, 0)))
	var first: Unit = us[0]
	check(first.team == free_n and first.team_name() == "SG-%d" % free_n, "a new soldier founds the lowest free team (%s)" % first.team_name())
	check((us[1] as Unit).team == first.team and (us[3] as Unit).team == first.team, "the next three soldiers on the planet join that team")
	check((us[4] as Unit).team != first.team and (us[4] as Unit).team > 0, "the fifth soldier starts another team: a team holds four")
	check(world.team_members(first.team).size() == 4, "the team has four members")
	var eng: Unit = spawn("engineer", "tauri", "abydos", c + Vector3(0, 0, 4))
	check(eng.team == 0 and eng.team_name() == "", "engineers are not in a field team")
	(us[1] as Unit).take_damage(9999.0, null)
	run(1.5)
	var repl: Unit = spawn("rifleman", "tauri", "abydos", c + Vector3(0, 0, 6))
	check(repl.team == first.team, "a replacement fills the gap left by a fallen soldier")
	check(SaveGame.UNIT_SKIP.has("_team_tag") and not SaveGame.UNIT_SKIP.has("team"), "the team number is saved with the unit")
	# the player's own mix: soldiers, an engineer and a Free Jaffa in one team
	var fj: Unit = spawn("free_jaffa", "tauri", "abydos", c + Vector3(0, 0, 8))
	var malp: Unit = spawn("malp", "tauri", "abydos", c + Vector3(0, 0, 10))
	var n: int = world.form_team([us[0], us[4], eng, fj, malp])
	check(n > 0 and eng.team == n and fj.team == n and (us[0] as Unit).team == n and (us[4] as Unit).team == n, "Form Team puts soldiers, an engineer and a Free Jaffa in one team (SG-%d)" % n)
	check(malp.team == 0 and world.team_members(n).size() == 4, "a MALP is not a team member")

func t_digs() -> void:
	fresh(false)
	var d: DigSites = world.digs
	check(d.total() >= 8 and d.sites_of(z("earth")).is_empty(), "there are ruins to study on the worlds beyond the gate (%d), none on Earth" % d.total())
	var ab: PlanetZone = z("abydos")
	var sites: Array = d.sites_of(ab)
	check(sites.size() == 2, "Abydos has two dig sites")
	var s: Dictionary = sites[0]
	var res0: float = GameState.res("tauri", "naquadah") + GameState.res("tauri", "materials") + GameState.res("tauri", "supplies")
	var guard: Unit = spawn("rifleman", "tauri", "abydos", s["pos"] + Vector3(2, 0, 2))
	guard.order_stop()
	run(3.0)
	check(float(s["progress"]) == 0.0, "soldiers alone cannot study the ruins")
	var eng: Unit = spawn("engineer", "tauri", "abydos", s["pos"] + Vector3(-2, 0, 1))
	eng.order_stop()
	run(4.0)
	check(float(s["progress"]) > 0.0 and not bool(s["done"]), "an engineer standing at the site studies it (%.0f / %.0f)" % [float(s["progress"]), DigSites.STUDY_TIME])
	check(not world.digs.site_at(ab, s["pos"]).is_empty(), "the site is found under the cursor")
	var done: bool = run_until(func() -> bool: return bool(s["done"]), 60.0)
	var res1: float = GameState.res("tauri", "naquadah") + GameState.res("tauri", "materials") + GameState.res("tauri", "supplies")
	check(done and d.found() == 1, "the study finishes and counts as a discovery")
	check(res1 > res0 or ab.reveal_all or guard.xp > 0.0, "the discovery pays out (resources, a map or experience)")
	var s2: Dictionary = sites[1]
	var j0: int = count("abydos", "goauld", "jaffa")
	var eng2: Unit = spawn("engineer", "tauri", "abydos", s2["pos"] + Vector3(1, 0, 1))
	eng2.order_stop()
	run_until(func() -> bool: return bool(s2["ambushed"]), 40.0)
	check(bool(s2["ambushed"]) and count("abydos", "goauld", "jaffa") == j0 + 3, "the second site draws a Jaffa patrol while the team is busy")
	var saved: Array = d.save()
	check(saved.size() == d.total() and bool(saved[d.sites.find(s)][1]), "dig progress is saved")

func t_worlds() -> void:
	fresh(false)
	for id: String in ["cimmeria", "nox", "tollana", "heruur"]:
		check(world.zones.has(id) and z(id).gate != null, "%s exists with a Stargate" % id)
	check(GameState.owner_of("heruur") == "goauld" and count("heruur", "goauld", "horus_guard") == 8, "Heru'ur holds his domain with 8 Horus Guards")
	# discovery chain: Heliopolis ruins -> Cimmeria -> Heru'ur; dialing logs -> Nox -> Tollana
	var he: PlanetZone = z("heliopolis")
	spawn("rifleman", "tauri", "heliopolis", he.poi["ruins"] + Vector3(4, 0, 4))
	run(1.0)
	check(GameState.stage("cimmeria") >= GameState.STAGE_KNOWN, "the Heliopolis ruins give Cimmeria's address")
	var cz: PlanetZone = z("cimmeria")
	var scout: Unit = spawn("rifleman", "tauri", "cimmeria", cz.gate_pos + cz.gate_dir * 6.0)
	world.on_unit_arrived(scout, cz, "earth")
	check(GameState.stage("heruur") >= GameState.STAGE_KNOWN, "the Cimmerians give Heru'ur's address")
	# Thor's Hammer
	var j: Unit = spawn("jaffa", "goauld", "cimmeria", cz.gate_pos + cz.gate_dir * 10.0)
	run(2.0)
	check(not j.alive, "Thor's Hammer beams a Jaffa away near the Cimmerian gate")
	check(scout.alive, "the hammer spares the Tau'ri")
	check(GameState.building_locked("tauri", "fob") == "" and cz.can_place(DataDB.buildings["fob"], cz.cell_of(cz.poi["fob"]), "tauri") != "Its people will not allow any base here", "the Tau'ri may build on Cimmeria")
	# the Nox
	var nz: PlanetZone = z("nox")
	var r: Unit = spawn("rifleman", "tauri", "nox", nz.gate_pos + nz.gate_dir * 8.0)
	var e: Unit = spawn("jaffa", "goauld", "nox", nz.gate_pos + nz.gate_dir * 12.0)
	r.hp = r.max_hp * 0.4
	world.on_unit_arrived(r, nz, "earth")
	check(GameState.stage("tollana") >= GameState.STAGE_KNOWN, "the Nox give the Tollan's address")
	var e_hp: float = e.hp
	run(10.0)
	check(r.alive and e.alive and is_equal_approx(e.hp, e_hp), "no one is harmed on the Nox world")
	check(r.hp >= r.max_hp - 0.1, "wounded Tau'ri heal on the Nox world")
	check(nz.can_place(DataDB.buildings["fob"], nz.cell_of(nz.poi["fob"]), "tauri") == "Its people will not allow any base here", "the Nox allow no base")
	# Tollana
	var tz: PlanetZone = z("tollana")
	var rs0: float = GameState.research_speed("tauri")
	var v: Unit = spawn("rifleman", "tauri", "tollana", tz.gate_pos + tz.gate_dir * 8.0)
	world.on_unit_arrived(v, tz, "earth")
	check(is_equal_approx(GameState.research_speed("tauri"), rs0 + 0.2), "contact with the Tollan speeds research by 20%")
	check(tz.can_place(DataDB.buildings["fob"], tz.cell_of(tz.poi["fob"]), "tauri") != "", "Tollana allows no foreign base")
	# Heru'ur is optional: Apophis falling is still victory
	(z("tollan").command_building("goauld") as Building).take_damage(9999999.0, null)
	(z("chulak").command_building("goauld") as Building).take_damage(9999999.0, null)
	check(GameState.over and GameState.victory, "victory over Apophis does not need Heru'ur's fortress")

func t_accords() -> void:
	fresh(false)
	var cz: PlanetZone = z("cimmeria")
	GameState.discover(cz.id, GameState.STAGE_KNOWN)
	check(world.accord(cz.id).is_empty(), "accords do not reveal unscouted landmarks")
	var probe: Unit = spawn("malp", "tauri", cz.id, cz.poi["village"])
	world.on_unit_arrived(probe, cz, "earth")
	check(world.accord(cz.id)["status"] == "pending" and world.sign_accord(cz.id) != "", "a MALP scouts the village and cannot negotiate")
	var envoy: Unit = spawn("engineer", "tauri", cz.id, cz.poi["village"])
	world.on_unit_arrived(envoy, cz, "earth")
	check(world.accord(cz.id)["status"] == "available" and world.sign_accord(cz.id) == "", "a ground envoy can sign the Cimmerian accord")
	check(world.sign_accord(cz.id) != "" and GameState.owner_of(cz.id) == "neutral", "a pact is signed once and leaves the world neutral")
	var n0: float = GameState.res("tauri", "naquadah")
	world._second()
	check(is_equal_approx(GameState.res("tauri", "naquadah") - n0, 0.25), "Cimmerian trade pays without a local base")
	var fob: Building = world.place_near("fob", "tauri", cz, cz.poi["fob"], true)
	world.on_building_changed(fob, false)
	n0 = GameState.res("tauri", "naquadah")
	world._second()
	check(is_equal_approx(GameState.res("tauri", "naquadah") - n0, 0.25), "a local base does not double Cimmerian trade")
	var hostile: Dictionary = world.orbital.spawn_ship("hatak", "goauld", cz.id)
	n0 = GameState.res("tauri", "naquadah")
	world._second()
	check(world.orbit_control(cz.id) == "goauld" and world.blockaded_faction(cz.id) == "tauri", "an exclusive hostile orbit blockades a planet's trade")
	check(is_equal_approx(GameState.res("tauri", "naquadah"), n0) and world.accord(cz.id)["status"] == "suspended" and GameState.owner_of(cz.id) == "tauri", "blockade suspends the accord without changing surface ownership")
	var fleet: Dictionary = world.orbital.spawn_ship("prometheus", "tauri", cz.id)
	check(world.orbit_control(cz.id) == "contested" and world.accord(cz.id)["status"] == "active", "an opposing capital ship breaks the blockade")
	check(world.orbital.hyperspace(fleet, "earth") == "" and world.orbit_control(cz.id) == "goauld", "ships in hyperspace no longer contest orbit")
	check(world.orbital.hyperspace(hostile, "chulak") == "" and world.orbit_control(cz.id) == "none", "trade can resume when the blockading ship leaves")
	var garrison: Building = world.place_near("garrison", "goauld", cz, cz.gate_pos + Vector3(-55.0, 0, 60.0), true)
	world.on_building_changed(garrison, false)
	check(GameState.owner_of(cz.id) == "contested" and world.accord(cz.id)["status"] == "suspended", "an enemy surface foothold also disrupts the trade accord")
	garrison.take_damage(999999.0, null)
	check(world.accord(cz.id)["status"] == "active", "removing the enemy command restores the signed accord")
	var g0: float = GameState.res("goauld", "naquadah")
	world.orbital.spawn_ship("prometheus", "tauri", "tollan")
	world._second()
	check(world.blockaded_faction("tollan") == "goauld" and GameState.res("goauld", "naquadah") < g0 + 1.0, "the player's fleet can interdict the Goa'uld bonus")
	var nz: PlanetZone = z("nox")
	var medic: Unit = spawn("rifleman", "tauri", nz.id, nz.poi["grove"])
	world.on_unit_arrived(medic, nz, "earth")
	check(world.sign_accord(nz.id) == "", "the Nox agree to share field medicine with an expedition at their grove")
	var wounded: Unit = spawn("rifleman", "tauri", cz.id, fob.position + Vector3(10, 0, 0))
	wounded.take_damage(25.0, null)
	var hp: float = wounded.hp
	world._second()
	check(is_equal_approx(wounded.hp, hp), "field medicine cannot heal a unit that was just hit")
	GameState.time += World.FIELD_MEDICAL_DELAY
	world._second()
	check(is_equal_approx(wounded.hp, hp + World.FIELD_MEDICAL_HEAL), "field medicine heals out of combat at a completed FOB")
	var tz: PlanetZone = z("tollana")
	var scientist: Unit = spawn("engineer", "tauri", tz.id, tz.poi["city"])
	world.on_unit_arrived(scientist, tz, "earth")
	var old_speed: float = GameState.research_speed("tauri")
	check(world.sign_accord(tz.id) == "" and is_equal_approx(GameState.research_speed("tauri"), old_speed + 0.15), "Tollana's accord builds on its first-contact research bonus")
	_save_roundtrip("signed accords and orbital control")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(_test_slot())))
	check(GameState.has_accord("cimmeria") and GameState.has_accord("nox") and GameState.has_accord("tollana"), "load restores all signed accords")


func t_galaxy_campaign() -> void:
	fresh(false, 1, true)
	check(world.active_zone.id == "earth" and GameState.age("tauri") == 1, "expedition starts on Earth in Age I")
	var abydos: PlanetZone = z("abydos")
	var plateau: Vector3 = abydos.poi["fob"]
	check(abydos.can_place(DataDB.buildings["fob"], abydos.cell_of(plateau), "tauri") == "", "marked Abydos plateau is a legal first FOB site")
	var defense: PlanetZone = z("chulak")
	var forts: Array = defense.buildings.filter(func(b: Building) -> bool: return b.type_id == "staff_cannon" and b.position.distance_to(defense.gate_pos) < 50.0)
	check(forts.size() == 2 and forts.all(func(b: Building) -> bool: return b.position.z < defense.gate_pos.z), "Chulak cannons guard the palace road behind the arrival lane")
	run(3.0)
	check(GalaxyCampaign.prologue_stage() == "opening" and z("earth").gate.state == Stargate.ST_INCOMING, "opening story reactivates the gate during play")
	run(7.0)
	check(GalaxyCampaign.prologue_stage() == "defend" and z("earth").count_units("goauld") == 3, "the patrol steps through the open gate")
	for u: Unit in z("earth").units.duplicate():
		if u.faction == "goauld":
			u.die(null)
	run(1.3)
	check(GalaxyCampaign.prologue_stage() == "escape" and z("earth").gate.is_open(), "the invulnerable lord flees through the open vortex")
	run(2.7)
	check(GalaxyCampaign.prologue_stage() == "done" and not GameState.over and GameState.stage("abydos") >= GameState.STAGE_KNOWN, "prologue ends in the same running expedition")
	check(GalaxyCampaign.world_lead(world, "chulak").is_empty(), "no resistance meeting is known before contact")
	var chulak: PlanetZone = z("chulak")
	var scout: Unit = spawn("rifleman", "tauri", chulak.id, chulak.gate_pos + chulak.gate_dir * 12.0)
	world.on_unit_arrived(scout, chulak, "earth")
	check(GalaxyCampaign.world_lead(world, "chulak").has("target"), "first visit reveals an optional resistance meeting")
	scout.position = chulak.nearest_free_pos(chulak.poi["village"])
	chulak.rebuild_hash()
	GalaxyCampaign.tick(world)
	GalaxyCampaign.tick(world)
	check(GameState.flags.has(GalaxyCampaign.RESISTANCE) and count("chulak", "tauri", "free_jaffa") == 2, "meeting the resistance recruits two guides once")
	for id: String in ["abydos", "heliopolis", "cimmeria"]:
		var site: PlanetZone = z(id)
		world.place_near("fob", "tauri", site, site.gate_pos + site.gate_dir * 22.0, true, true)
		world.update_ownership(site)
	var secure: Array[String] = GalaxyCampaign.secure_worlds(world)
	check(secure.size() == 3 and not GalaxyCampaign.has_liberated_world(secure), "three peaceful bases still need a liberated world")
	GameState.discover("cimmeria", GameState.STAGE_EXPLORED)
	spawn("rifleman", "tauri", "cimmeria", z("cimmeria").poi["village"])
	check(world.sign_accord("cimmeria").is_empty(), "galaxy expedition can establish an accord")
	GalaxyCampaign.tick(world)
	check(GalaxyCampaign.held_seconds() == 0, "an accord alone cannot start the hold timer")
	var p: PlanetZone = z("tollan")
	var garrison: Building = p.command_building("goauld")
	garrison.take_damage(garrison.hp + 100.0, null)
	world.place_near("fob", "tauri", p, p.gate_pos + p.gate_dir * 24.0, true, true)
	world.update_ownership(p)
	check(GalaxyCampaign.has_liberated_world(GalaxyCampaign.secure_worlds(world)), "capturing an enemy world fulfills the liberation goal")
	var hostile: Dictionary = world.orbital.spawn_ship("hatak", "goauld", p.id)
	check(not GalaxyCampaign.has_liberated_world(GalaxyCampaign.secure_worlds(world)), "a hostile fleet denies the liberated world without changing its surface owner")
	world.orbital.hyperspace(hostile, "chulak")
	for seconds: int in 12:
		GalaxyCampaign.tick(world)
	check(GalaxyCampaign.held_seconds() == 12 and not GameState.over, "the victory countdown advances once all conditions hold")
	_save_roundtrip("galactic expedition")
	check(GalaxyCampaign.enabled() and GalaxyCampaign.held_seconds() >= 12, "the expedition objective and timer survive a save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(_test_slot())))
	var new_hostile: Dictionary = world.orbital.spawn_ship("hatak", "goauld", "tollan")
	GalaxyCampaign.tick(world)
	check(GalaxyCampaign.held_seconds() == 0 and not GameState.over, "losing a condition resets the continuous hold")
	world.orbital.hyperspace(new_hostile, "heliopolis")
	for seconds: int in GalaxyCampaign.HOLD_TIME:
		GalaxyCampaign.tick(world)
	check(GameState.over and GameState.victory, "holding the network wins the galactic campaign")
