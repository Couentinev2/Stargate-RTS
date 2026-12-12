class_name GalaxyCampaign
extends RefCounted
## Campaign victory shared by the simulation, save state and objectives panel.

const Frontier := preload("res://scripts/campaign/frontier.gd")
const FLAG: String = "galaxy_campaign"
const HOLD_FLAG: String = "galaxy_hold_seconds"
const REQUIRED_WORLDS: int = 3
const HOLD_TIME: int = 90
const PROLOGUE: String = "galaxy_prologue"
const RESISTANCE: String = "galaxy_resistance"
const Visitor := preload("res://scripts/campaign/incursion.gd")
const SIGNAL := "sekhem_signal"
const ESCORT := "sekhem_escort"

static func enabled() -> bool:
	return GameState.flags.has(FLAG)

static func prologue_stage() -> String:
	return str(GameState.flags.get(PROLOGUE, "watch"))

## Ordinary saves reset open gates, while this story scene must resume in place.
## Recreate its local animation only, without dialling or spawning a second wave.
static func restore_prologue(world: World) -> void:
	var stage := prologue_stage()
	if stage not in ["opening", "defend", "escape"]: return
	var gate: Stargate = world.zones.earth.gate
	var t := maxf(0.0, GameState.time - float(GameState.flags.get(SIGNAL, 2.0)))
	gate.dial_faction = "goauld"
	gate.chevrons_lit = clampi(int(t / Stargate.CHEVRON_STEP), 0, 7)
	if stage == "opening" and t < Stargate.DIAL_TIME:
		gate.state = Stargate.ST_INCOMING
		gate.t = t
	elif stage == "opening" and t < Stargate.DIAL_TIME + Stargate.KAWOOSH_TIME:
		gate.state = Stargate.ST_KAWOOSH
		gate.t = t - Stargate.DIAL_TIME
		gate._kawoosh_done = gate.t >= 0.12
	else:
		gate.state = Stargate.ST_OPEN_IN
		gate.open_t = maxf(0.0, t - Stargate.DIAL_TIME - Stargate.KAWOOSH_TIME)
		if stage != "opening":
			if not GameState.flags.has(Visitor.ARRIVAL):
				GameState.flags[Visitor.ARRIVAL] = GameState.time - 2.5
			Visitor.new().setup(gate)

static func _tick_prologue(world: World) -> void:
	var stage: String = prologue_stage()
	if stage == "done":
		return
	var earth: PlanetZone = world.zones["earth"]
	var gate: Stargate = earth.gate
	match stage:
		"watch":
			if GameState.time >= 2.0 and not gate.is_busy():
				gate.begin_incoming("", "goauld")
				# The old security interlock is offline at the start of the story.
				gate.iris_closed = false
				GameState.flags[SIGNAL] = GameState.time
				GameState.flags[PROLOGUE] = "opening"
				EventBus.subtitle.emit("Salle d’embarquement. La Porte reçoit un signal de l’extérieur.", 5.0)
		"opening":
			if gate.state == Stargate.ST_OPEN_IN and gate.src_id.is_empty():
				var right: Vector3 = Vector3(gate.zone.gate_dir.z, 0, -gate.zone.gate_dir.x)
				var escort: Array = []
				for i: int in 3:
					var lane: float = float(i - 1) * 2.1
					# The front guard clears the centre of the ramp before Sékhem
					# reaches it. All three remain visible and directly clickable.
					var entry := earth.gate_pos + earth.gate_dir * (3.2 if i == 1 else 1.6) + right * lane
					var line := earth.gate_pos + earth.gate_dir * (9.5 if i == 1 else 6.7) + right * lane
					var raider: Unit = world.spawn_unit("jaffa", "goauld", earth, entry)
					escort.append(raider.uid)
					raider.order_move(earth.snap(line))
					raider.order_move(earth.snap(line + earth.gate_dir * 7.0), true, true)
				GameState.flags[ESCORT] = escort
				GameState.flags[Visitor.ARRIVAL] = GameState.time
				Visitor.new().setup(gate)
				gate.splash_at(earth.gate_pos + Vector3.UP * 3.6)
				Audio.play("splash", earth.id, earth.gate_pos, 1.0)
				GameState.flags[PROLOGUE] = "defend"
				EventBus.subtitle.emit("Le bouclier de Sékhem résiste ! Concentrez-vous sur les trois Jaffas.", 6.0)
		"defend":
			var escort: Array = GameState.flags.get(ESCORT, [])
			for u: Unit in earth.units:
				if u.alive and u.faction == "goauld" and (escort.is_empty() or u.uid in escort): return
			GameState.flags[Visitor.ESCAPE] = GameState.time
			GameState.flags[PROLOGUE] = "escape"
			EventBus.subtitle.emit("Sékhem retourne à la Porte !", 1.8)
		"escape":
			if GameState.time - float(GameState.flags[Visitor.ESCAPE]) < Visitor.RUN_TIME: return
			if gate.visitor:
				gate.visitor.queue_free()
				gate.visitor = null
			if gate.state == Stargate.ST_OPEN_IN and gate.src_id.is_empty():
				gate.begin_close()
			for key: String in [SIGNAL, ESCORT, Visitor.ARRIVAL, Visitor.ESCAPE]:
				GameState.flags.erase(key)
			GameState.flags[PROLOGUE] = "done"

## Optional local leads. Discovery and surveys can happen in any order.
static func world_lead(world: World, id: String) -> Dictionary:
	if enabled() and id in Frontier.WORLDS:
		return Frontier.lead(world.zones[id])
	if not enabled() or GameState.stage(id) < GameState.STAGE_EXPLORED:
		return {}
	var z: PlanetZone = world.zones[id]
	match id:
		"abydos":
			if not GameState.flags.has("cartouche"):
				return {"title": "Le cartouche d’Abydos", "text": "Suivez les balises de l’ouest jusqu’aux ruines. Rapportez le relevé des symboles au laboratoire sur Terre pour ouvrir la voie à l’âge II.", "target": z.poi["cartouche"]}
		"chulak":
			if not GameState.flags.has(RESISTANCE):
				return {"title": "Des voix dans la forêt", "text": "Le palais tient l’avenue au nord. Depuis le sas, suivez le sentier vers l’ouest pour rencontrer les Jaffas au village.", "target": z.poi["village"]}
			return {"title": "La résistance de Chulak", "text": "Les éclaireurs vous ont rejoints. Libérez un monde jaffa pour pouvoir y établir un camp rebelle."}
		"heliopolis":
			if not GameState.flags.has("ruins"):
				return {"title": "Le rendez-vous des Quatre", "text": "Menez une équipe jusqu’au hall des ruines. Les inscriptions pourraient conduire à un nouveau monde.", "target": z.poi["ruins"]}
	return {}

static func suggested_base(world: World, id: String) -> Dictionary:
	if not enabled() or (id!="abydos" and id not in Frontier.WORLDS) or GameState.stage(id) < GameState.STAGE_SCOUTED:
		return {}
	var z: PlanetZone = world.zones[id]
	if z.has_command("tauri"):
		return {}
	return {"title": "Plateau de la première base", "target": z.poi["fob"]}

static func _tick_resistance(world: World) -> void:
	if GameState.flags.has(RESISTANCE) or GameState.stage("chulak") < GameState.STAGE_EXPLORED:
		return
	var z: PlanetZone = world.zones["chulak"]
	var rendezvous: Vector3 = z.snap(z.poi["village"])
	for u: Unit in z.units_near(rendezvous, 24.0):
		if u.faction != "tauri" or u.probe or u.flying or u.in_transit:
			continue
		GameState.flags[RESISTANCE] = true
		for offset: float in [-2.4, 2.4]:
			var guide: Unit = world.spawn_unit("free_jaffa", "tauri", z, rendezvous + Vector3(offset, 0, 4.0))
			guide.tier_name = "Éclaireur de la résistance"
			guide.stance = Unit.STANCE_DEFENSIVE
		EventBus.alert.emit("La résistance de Chulak · Deux éclaireurs jaffas rejoignent votre équipe.", "discovery", z.id, rendezvous)
		EventBus.subtitle.emit("Nous avons abandonné Apophis. Si vous tenez la Porte, d’autres vous suivront.", 6.0)
		return

static func secure_worlds(world: World) -> Array[String]:
	var total: Array[String] = []
	for id: String in DataDB.planet_order:
		if id == "earth" or GameState.is_sanctuary(id):
			continue
		if GameState.owner_of(id) in ["tauri", "allied"] and world.zones[id].has_command("tauri") and world.orbit_control(id) != "goauld":
			total.append(id)
	return total

static func has_liberated_world(secure: Array[String]) -> bool:
	for id: String in secure:
		if GameState.is_liberated(id):
			return true
	return false

static func has_partner() -> bool:
	for id: String in DataDB.planet_order:
		if GameState.accord_active(id):
			return true
	return false

static func held_seconds() -> int:
	return int(GameState.flags.get(HOLD_FLAG, 0))

static func continue_after_victory(world: World) -> void:
	if not world.living() or not GameState.over or not GameState.victory:
		return
	GameState.flags["network_secured"] = true
	GameState.over = false
	GameState.victory = false
	GameState.over_reason = ""
	world.paused = false
	world.user_paused = false
	EventBus.subtitle.emit("Réseau sécurisé. Le programme continue à votre rythme.",6.)

static func tick(world: World) -> void:
	if GameState.over:
		return
	_tick_prologue(world)
	_tick_resistance(world)
	Frontier.tick(world)
	if GameState.flags.has("network_secured"):
		return
	var secure: Array[String] = secure_worlds(world)
	var ready: bool = secure.size() >= REQUIRED_WORLDS and has_liberated_world(secure) and has_partner()
	var held: int = held_seconds() + 1 if ready else 0
	if held > 0 or GameState.flags.has(HOLD_FLAG):
		GameState.flags[HOLD_FLAG] = held
	if held >= HOLD_TIME:
		GameState.end_game(true, "Le réseau est sécurisé. Trois bases hors-monde, un peuple libéré et un accord actif ont tenu la ligne.")
