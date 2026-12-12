class_name Tutorial
extends RefCounted
## "Episode 1 - Point of Origin": a guided first mission that follows the arc of the show's pilot in original words.
## The gate room is attacked, the program is reactivated, the team goes to Abydos, learns the raiders' address,
## raids Chulak, frees the captives (the First Prime of Apophis turns on his guards), and escapes home under fire.
## Each step has an objective line, an on-enter action and a completion test; World.sim_tick drives it.
## The Goa'uld AI is off: every enemy move is scripted here.

const STEPS: Array = ["camera", "incoming", "reinforce", "malp", "abydos", "nagada", "fob", "raid", "chulak", "rescue", "gliders", "escape", "iris", "done"]

var w: World
var step: int = 0
var t_step: float = 0.0
var _t: float = 0.0
var spawned: Array = []        # enemies of the current step
var guards: Array = []
var captives: Array = []
var hero: Unit = null
var prime: Unit = null         # the First Prime while still in Apophis's service
var pen_pos: Vector3 = Vector3.ZERO
var cam0: Vector3 = Vector3.ZERO
var dist0: float = 0.0
var _iris_saved: bool = true
var _gate_close: Dictionary = {}  # zone id -> seconds until a scripted incoming wormhole shuts

func _init(world: World) -> void:
	w = world

func id() -> String:
	return STEPS[step]

# ------------------------------------------------------------------ setup

## Replaces World._spawn_start: a small SGC, an empty Abydos and a thinly held Chulak with a holding pen.
func spawn_start() -> void:
	_iris_saved = Settings.iris_auto
	Settings.iris_auto = false
	var earth: PlanetZone = w.zones["earth"]
	w.place_near("sgc_command", "tauri", earth, earth.poi["command"], true)
	w.place_near("barracks", "tauri", earth, earth.poi["command"] + Vector3(16, 0, 10), true)
	w.place_near("quarters", "tauri", earth, earth.poi["command"] + Vector3(-16, 0, 10), true)
	w.place_near("quarters", "tauri", earth, earth.poi["command"] + Vector3(-16, 0, 18), true)
	for i: int in 3:
		w.spawn_unit("engineer", "tauri", earth, Vector3(-9.0 + float(i) * 2.2, 0, 9.0))
	for i: int in 4:
		w.spawn_unit("rifleman", "tauri", earth, Vector3(-4.0 + float(i) * 2.2, 0, 13.0))
	w.spawn_unit("malp", "tauri", earth, Vector3(6.0, 0, 11.0))
	var ch: PlanetZone = w.zones["chulak"]
	w.place_near("palace", "goauld", ch, ch.poi["palace"], true)
	w.place_near("training_grounds", "goauld", ch, ch.poi["base1"], true)
	w.place_near("slave_quarters", "goauld", ch, ch.poi["base2"], true)
	for i: int in 3:
		w.spawn_unit("slave", "goauld", ch, ch.poi["palace"] + Vector3(-4.0 + float(i) * 3.0, 0, 22.0))
	# the holding pen, between the gate and the palace
	pen_pos = ch.snap(ch.gate_pos.lerp(ch.poi["palace"], 0.45) + Vector3(14, 0, 0))
	pen_pos = ch.nearest_free_pos(pen_pos)
	_build_pen(ch, pen_pos)
	for i: int in 4:
		var g: Unit = w.spawn_unit("jaffa", "goauld", ch, pen_pos + Vector3(-5.0 + float(i) * 3.3, 0, 6.0))
		g.stance = Unit.STANCE_DEFENSIVE
		guards.append(g)
	prime = w.spawn_unit("jaffa", "goauld", ch, pen_pos + Vector3(0, 0, 8.5))
	prime.stance = Unit.STANCE_HOLD_FIRE
	prime.tier_name = "First Prime of Apophis"
	GameState.flags["tutorial"] = true

func _build_pen(z: PlanetZone, p: Vector3) -> void:
	var n: Node3D = Node3D.new()
	n.position = p
	z.decor.add_child(n)
	var bars: Material = BuildingVisuals._gold()
	for i: int in 16:
		var a: float = TAU * float(i) / 16.0
		Kit.cyl(n, 0.07, 2.6, Vector3(cos(a) * 3.2, 1.3, sin(a) * 3.2), bars, 6)
	Kit.torus(n, 3.1, 3.3, Vector3(0, 2.6, 0), bars, Vector3.ZERO, 32)
	Kit.cyl(n, 3.4, 0.2, Vector3(0, 0.1, 0), BuildingVisuals._gstone(), 16)
	# the captives inside (shown as figures until freed)
	for i: int in 5:
		var a2: float = TAU * float(i) / 5.0
		var fig: UnitVisual = UnitVisual.new()
		n.add_child(fig)
		fig.build("militia", "neutral")
		fig.position = Vector3(cos(a2) * 1.4, 0, sin(a2) * 1.4)
		fig.rotation.y = -a2 - PI * 0.5
		fig.name = "captive%d" % i

# ------------------------------------------------------------------ objectives text

func lines() -> Array:
	match id():
		"camera": return ["Stargate Command, Level 28. Look around: move the camera (WASD, arrow keys or the screen edge) and zoom with the mouse wheel."]
		"incoming": return ["Unscheduled off-world activation! Drag a box around your soldiers, then right-click the intruders to attack."]
		"reinforce": return ["The Stargate program is reactivated. Select the Barracks and train soldiers until you have 8 (%d/8)." % _military("tauri", "earth", true)]
		"malp": return ["Never step through blind: select the MALP, then press V at the Stargate and dial Abydos."]
		"abydos": return ["Abydos is safe. Select at least 4 soldiers, press G and send them through the Stargate to Abydos (%d/4)." % _count_on("abydos")]
		"nagada": return ["Find the Abydonians: lead your team to the city of Nagada (marked on the minimap)."]
		"fob": return ["Secure the gate: bring Engineers to Abydos and build a Forward Operating Base near the Stargate (Engineers, B)."]
		"raid": return ["Jaffa are coming through the Abydos gate! Defend the FOB and the Abydonians (%d left)." % _alive(spawned)]
		"chulak": return ["Your sentry memorised the symbols the raiders dialed: Chulak. Gather 6 soldiers and go through (%d/6)." % _count_on("chulak")]
		"rescue": return ["Free the captives held near the palace: defeat the guards around the holding pen (%d left)." % _alive(guards)]
		"gliders": return ["Death gliders! Missile troopers shoot down aircraft: select them and right-click the gliders (%d left)." % _alive(spawned)]
		"escape": return ["Apophis sends his guard. The freed captives run for the gate: cover them, and bring the First Prime home through the Stargate to Earth (%d still on Chulak)." % _left_on_chulak()]
		"iris": return ["Close the iris before Apophis follows: select the Stargate on Earth and press I (Iris: Auto)."]
	return ["Episode complete."]

# ------------------------------------------------------------------ flow

func tick(dt: float) -> void:
	if GameState.over:
		return
	t_step += dt
	_t += dt
	if _t < 0.25:
		return
	for zid: String in _gate_close.keys():
		_gate_close[zid] = float(_gate_close[zid]) - 0.25
		if float(_gate_close[zid]) <= 0.0:
			_gate_close.erase(zid)
			var g: Stargate = w.zones[zid].gate
			if g.state == Stargate.ST_OPEN_IN or g.state == Stargate.ST_KAWOOSH:
				g.begin_close()
			else:
				_gate_close[zid] = 1.0
	_t = 0.0
	if id() == "escape" and t_step > 2.0:
		# the freed captives are civilians: they run for the gate on their own
		for c: Variant in captives:
			if is_instance_valid(c) and (c as Unit).alive and (c as Unit).zone.id == "chulak":
				var cu: Unit = c
				cu.stance = Unit.STANCE_HOLD_FIRE
				if cu.state != Unit.S.GATE:
					cu.order_gate("earth")
	if hero != null and (not is_instance_valid(hero) or not hero.alive):
		GameState.end_game(false, "The First Prime fell before reaching Earth. Without him the Jaffa will never trust the Tau'ri.")
		return
	if _done():
		_advance()

func _advance() -> void:
	step += 1
	t_step = 0.0
	spawned = []
	_enter()

func _enter() -> void:
	match id():
		"incoming":
			var e: PlanetZone = w.zones["earth"]
			e.gate.begin_incoming("chulak", "goauld")
			_gate_close["earth"] = 12.0
			_story("The gate is turning on its own. Nobody here dialed out.")
		"reinforce":
			_story("The intruders are dead, but they came from somewhere. The Stargate program is back in business.")
		"malp":
			_story("Archived notes say a first team reached a desert world called Abydos. Send a probe before anyone else.")
		"abydos":
			_story("Telemetry from Abydos: breathable air, no hostiles at the gate.")
		"nagada":
			_story("Tracks in the sand lead away from the gate pyramid towards a walled city.")
		"fob":
			_story("The Abydonians remember the team that freed them. They will help, but the gate needs guarding.")
		"raid":
			var ab: PlanetZone = w.zones["abydos"]
			ab.gate.begin_incoming("chulak", "goauld")
			_gate_close["abydos"] = 10.0
			for i: int in 6:
				var u: Unit = w.spawn_unit("jaffa", "goauld", ab, ab.gate_pos + ab.gate_dir * 5.0 + Vector3(float(i) * 1.6 - 4.0, 0, 0))
				u.order_move(ab.snap(ab.poi["nagada"]), false, true)
				spawned.append(u)
			_story("The gate is opening on Abydos. Hold your positions!")
		"chulak":
			GameState.discover("chulak", GameState.STAGE_KNOWN, "Your sentry wrote down the symbols the raiders dialed.")
			_story("The address leads to Chulak, a world of Apophis. Captives from Abydos may be held there.")
		"rescue":
			_story("A holding pen by the palace. The tall Jaffa with the gold emblem watches your team and does not raise his staff.")
		"gliders":
			var ch: PlanetZone = w.zones["chulak"]
			for i: int in 2:
				var g: Unit = w.spawn_unit("glider", "goauld", ch, ch.poi["palace"] + Vector3(float(i) * 8.0 - 4.0, 0, 10.0))
				g.order_move(pen_pos, false, true)
				spawned.append(g)
			# a second team comes through with launchers
			for i2: int in 2:
				var m: Unit = w.spawn_unit("missile", "tauri", ch, ch.gate_pos + ch.gate_dir * 6.0 + Vector3(float(i2) * 2.0 - 1.0, 0, 0))
				m.order_move(pen_pos + Vector3(0, 0, 10), false, true)
			_story("A second team arrives with launchers, just as two death gliders rise from the palace.")
		"escape":
			_story("Horns from the palace: Apophis's guard is marching on the gate. Dial home and run!")
		"iris":
			_story("Everyone is through. Something may follow them.")
		"done":
			Settings.iris_auto = _iris_saved or Settings.iris_auto
			_story("The iris holds. The First Prime of Apophis now stands with the Tau'ri.")
			GameState.end_game(true, "Episode 1 complete. You reactivated the Stargate program, found Abydos and Chulak, freed the captives and won your first Jaffa ally. The full campaign awaits.")

func _done() -> bool:
	match id():
		"camera":
			if w.cam == null or not w.with_ui:
				return t_step > 2.0
			if dist0 == 0.0:
				cam0 = w.cam.focus
				dist0 = w.cam.dist
				return false
			return w.cam.focus.distance_to(cam0) > 6.0 or absf(w.cam.dist - dist0) > 6.0 or t_step > 40.0
		"incoming":
			var e: PlanetZone = w.zones["earth"]
			if spawned.is_empty() and t_step > 4.0:
				for i: int in 3:
					var u: Unit = w.spawn_unit("jaffa", "goauld", e, e.gate_pos + e.gate_dir * 4.0 + Vector3(float(i) * 1.6 - 1.6, 0, 0))
					u.stance = Unit.STANCE_AGGRESSIVE
					spawned.append(u)
				e.gate.splash_at(e.gate_pos + e.gate_dir * 3.0)
				return false
			return not spawned.is_empty() and _alive(spawned) == 0
		"reinforce":
			return _military("tauri", "earth", true) >= 8
		"malp":
			return GameState.stage("abydos") >= GameState.STAGE_SCOUTED
		"abydos":
			return _count_on("abydos") >= 4
		"nagada":
			var ab: PlanetZone = w.zones["abydos"]
			for u: Unit in ab.units_near(ab.snap(ab.poi["nagada"]), 40.0):
				if u.faction == "tauri" and not u.probe:
					return true
			return false
		"fob":
			return w.zones["abydos"].has_command("tauri")
		"raid":
			return t_step > 3.0 and _alive(spawned) == 0
		"chulak":
			return _count_on("chulak") >= 6
		"rescue":
			if prime != null and is_instance_valid(prime) and prime.alive:
				var ch: PlanetZone = w.zones["chulak"]
				for u: Unit in ch.units_near(pen_pos, 26.0):
					if u.faction == "tauri" and not u.probe:
						_defect()
						break
			return _alive(guards) == 0
		"gliders":
			if t_step > 1.0 and captives.is_empty():
				_free_captives()
			return t_step > 3.0 and (_alive(spawned) == 0 or t_step > 75.0)
		"escape":
			if spawned.is_empty() and t_step > 8.0:
				var ch2: PlanetZone = w.zones["chulak"]
				for i3: int in 8:
					var j: Unit = w.spawn_unit("jaffa", "goauld", ch2, ch2.poi["palace"] + Vector3(float(i3 % 4) * 2.0 - 3.0, 0, 14.0 + float(i3 / 4) * 2.0))
					j.order_move(ch2.gate_pos + ch2.gate_dir * 16.0 + Vector3(float(i3 % 4) * 2.5 - 4.0, 0, 0), false, true)
					spawned.append(j)
			return t_step > 3.0 and _left_on_chulak() == 0 and hero != null and hero.zone.id == "earth"
		"iris":
			return Settings.iris_auto or t_step > 60.0
	return false

## The First Prime turns his staff on the guards.
func _defect() -> void:
	var ch: PlanetZone = w.zones["chulak"]
	var p: Vector3 = prime.position
	prime.alive = false
	ch.units.erase(prime)
	prime.queue_free()
	prime = null
	hero = w.spawn_unit("jaffa", "tauri", ch, p)
	hero.tier_name = "First Prime (defected)"
	hero.max_hp *= 4.0
	hero.hp = hero.max_hp
	hero.dmg *= 1.6
	w.recompute_pop("goauld")
	EventBus.alert.emit("The First Prime of Apophis turns his staff weapon on the guards! He fights with you now.", "discovery", "chulak", p)
	Audio.play_ui("discovery")

func _free_captives() -> void:
	var ch: PlanetZone = w.zones["chulak"]
	for c: Node in ch.decor.get_children():
		if c is Node3D and (c as Node3D).position == pen_pos:
			for f: Node in c.get_children():
				if f.name.begins_with("captive"):
					(f as Node3D).visible = false
	for i: int in 5:
		var u: Unit = w.spawn_unit("militia", "tauri", ch, pen_pos + Vector3(float(i) * 1.4 - 2.8, 0, 4.5))
		u.tier_name = "Freed captive"
		u.stance = Unit.STANCE_DEFENSIVE
		captives.append(u)
	EventBus.alert.emit("The captives are free! Five of them pick up fallen weapons and follow you.", "discovery", "chulak", pen_pos)

# ------------------------------------------------------------------ helpers

func _story(text: String) -> void:
	EventBus.subtitle.emit(text, 8.0)

func _alive(list: Array) -> int:
	var n: int = 0
	for u: Variant in list:
		if is_instance_valid(u) and (u as Unit).alive:
			n += 1
	return n

func _count_on(zone_id: String) -> int:
	var n: int = 0
	for u: Unit in w.zones[zone_id].units:
		if u.alive and u.faction == "tauri" and not u.probe and not u.worker:
			n += 1
	return n

func _military(faction: String, zone_id: String, include_queue: bool) -> int:
	var n: int = 0
	for u: Unit in w.zones[zone_id].units:
		if u.alive and u.faction == faction and u.is_military() and not u.probe:
			n += 1
	if include_queue:
		pass
	return n

func _left_on_chulak() -> int:
	var n: int = 0
	for u: Variant in captives + [hero]:
		if is_instance_valid(u) and (u as Unit).alive and (u as Unit).zone.id == "chulak":
			n += 1
	return n
