extends Node
## Factions, resources, population, planet discovery and ownership.

const POP_MAX: int = 200
const RES: Array = ["supplies", "materials", "naquadah"]
## Base resources are unlimited for both sides (Earth's industry, the Goa'uld's slave worlds). Only naquadah is scarce.
## They stay in the resource dictionaries at INF_AMOUNT so every "can I afford it" check passes.
const INFINITE_RES: Array = ["supplies", "materials"]
const INF_AMOUNT: float = 1000000.0
const STAGE_UNKNOWN: int = 0
const STAGE_KNOWN: int = 1
const STAGE_SCOUTED: int = 2
const STAGE_EXPLORED: int = 3

var factions: Dictionary = {}
var planets: Dictionary = {}
var flags: Dictionary = {}
var time: float = 0.0
var difficulty: int = 1
var world: Node = null
var over: bool = false
var victory: bool = false
var over_reason: String = ""
var headless: bool = false
var res_mult: Dictionary = {"tauri": 1.0, "goauld": 1.0}
var artifacts: Dictionary = {}   # artifact type -> times delivered to Earth
var income_hist: Array = []      # last 60 seconds of _inc_now
var _inc_now: Dictionary = {}

func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	reset(1)

func reset(diff: int) -> void:
	difficulty = diff
	time = 0.0
	over = false
	victory = false
	over_reason = ""
	flags = {}
	artifacts = {}
	income_hist = []
	_inc_now = {}
	res_mult = {"tauri": 1.0, "goauld": [0.8, 1.0, 1.3][clampi(diff, 0, 2)]}
	factions = {
		"tauri": _new_faction(300, 300, 150),
		"goauld": _new_faction(400, 400, 250),
		"neutral": _new_faction(0, 0, 0),
	}
	planets = {}
	for id: String in DataDB.planets:
		planets[id] = {"stage": int(DataDB.planets[id].get("start_stage", 0)), "owner": "none", "threat": 0.0}

func _new_faction(s: int, m: int, n: int) -> Dictionary:
	return {
		"res": {"supplies": INF_AMOUNT if s >= 0 else 0.0, "materials": INF_AMOUNT if m >= 0 else 0.0, "naquadah": float(n)},
		"pop": 0, "pop_cap": 0,
		"upgrades": {},
		"age": 1, "age_t": 0.0,
		"stats": {"trained": 0, "lost": 0, "kills": 0, "gathered": 0.0, "buildings_lost": 0, "artifacts": 0},
	}

static func is_infinite(kind: String) -> bool:
	return INFINITE_RES.has(kind)

func res(faction: String, kind: String) -> float:
	return float(factions[faction]["res"][kind])

func can_afford(faction: String, cost: Dictionary) -> bool:
	var r: Dictionary = factions[faction]["res"]
	for k: String in RES:
		if float(cost.get(k, 0)) > float(r[k]) + 0.001:
			return false
	return true

func spend(faction: String, cost: Dictionary) -> bool:
	if not can_afford(faction, cost):
		return false
	var r: Dictionary = factions[faction]["res"]
	for k: String in RES:
		if not INFINITE_RES.has(k):
			r[k] = float(r[k]) - float(cost.get(k, 0))
	EventBus.resources_changed.emit(faction)
	return true

func refund(faction: String, cost: Dictionary, frac: float = 1.0) -> void:
	var r: Dictionary = factions[faction]["res"]
	for k: String in RES:
		if not INFINITE_RES.has(k):
			r[k] = float(r[k]) + float(cost.get(k, 0)) * frac
	EventBus.resources_changed.emit(faction)

func add_res(faction: String, kind: String, amount: float, gathered: bool = true, source: String = "") -> void:
	if INFINITE_RES.has(kind) and factions.has(faction) and faction != "neutral":
		return
	var f: Dictionary = factions[faction]
	if gathered:
		amount *= float(res_mult.get(faction, 1.0))
	f["res"][kind] = float(f["res"][kind]) + amount
	_track_income(faction, source if source != "" else ("Gathered" if gathered else "Other"), kind, amount)
	if gathered:
		f["stats"]["gathered"] = float(f["stats"]["gathered"]) + amount
	EventBus.resources_changed.emit(faction)

## Income of the current second, by faction and source; rolled into income_hist once a second.
func _track_income(faction: String, source: String, kind: String, amount: float) -> void:
	var fd: Dictionary = _inc_now.get(faction, {})
	var sd: Dictionary = fd.get(source, {})
	sd[kind] = float(sd.get(kind, 0.0)) + amount
	fd[source] = sd
	_inc_now[faction] = fd

func roll_income() -> void:
	income_hist.append(_inc_now)
	_inc_now = {}
	while income_hist.size() > 60:
		income_hist.pop_front()

## Income over the last minute (or since the start, if shorter): {source: {kind: amount}}.
func income_per_min(faction: String) -> Dictionary:
	var out: Dictionary = {}
	for sec: Dictionary in income_hist:
		var fd: Dictionary = sec.get(faction, {})
		for src: String in fd:
			var od: Dictionary = out.get(src, {})
			for k: String in fd[src]:
				od[k] = float(od.get(k, 0.0)) + float(fd[src][k])
			out[src] = od
	return out

## Naquadah earned over the last minute, all sources together.
func naq_per_min(faction: String) -> float:
	var t: float = 0.0
	for src: Dictionary in income_per_min(faction).values():
		t += float(src.get("naquadah", 0.0))
	return t

func stat_add(faction: String, key: String, n: int = 1) -> void:
	if factions.has(faction):
		factions[faction]["stats"][key] = int(factions[faction]["stats"][key]) + n

## Which faction gets a planet's control bonus ("" for none).
func bonus_faction(planet: String) -> String:
	if planet == "earth":
		return ""
	var o: String = owner_of(planet)
	if o == "tauri" or o == "allied":
		return "tauri"
	if o == "goauld":
		return "goauld"
	return ""

## Accords are separate from military control and kept in flags for older save compatibility.
func has_accord(planet: String) -> bool:
	return flags.has("abydos_allied" if planet == "abydos" else "accord_" + planet)

func accord_active(planet: String) -> bool:
	if not has_accord(planet):
		return false
	if owner_of(planet) in ["goauld", "contested"]:
		return false
	return world == null or world.blockaded_faction(planet) != "tauri"

func accord_trade(planet: String) -> float:
	return float(DataDB.planets[planet]["accord"].get("trade", 0.0)) if accord_active(planet) else 0.0

## Multiplier on research and age-advance speed from held planets.
## Research and age costs after Alien Languages (20% cheaper).
func research_cost(faction: String, cost: Dictionary) -> Dictionary:
	if faction != "tauri" or not flags.has("research_alien_languages"):
		return cost
	var out: Dictionary = {}
	for k: String in cost:
		out[k] = int(round(float(cost[k]) * 0.8))
	return out

func research_speed(faction: String) -> float:
	var m: float = 1.0
	if faction == "tauri" and flags.has("research_alien_languages"):
		m += 0.2
	if faction == "tauri" and world != null and world.count_buildings("tauri", "research_complex", true) > 0:
		m += 0.2
	if faction == "tauri" and flags.has("tollan_contact"):
		m += 0.2
	for id: String in planets:
		if bonus_faction(id) == faction:
			m += float(DataDB.planets[id].get("bonus", {}).get("research_speed", 0.0))
		if faction == "tauri" and accord_active(id):
			m += float(DataDB.planets[id]["accord"].get("research_speed", 0.0))
	return m

## One line per active planet bonus, for tooltips.
func bonus_lines(faction: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for id: String in planets:
		var pd: Dictionary = DataDB.planets[id]
		var pact: Dictionary = pd.get("accord", {})
		var treaty_trade: bool = faction == "tauri" and accord_trade(id) > 0.0
		if bonus_faction(id) == faction and pd.has("bonus_text") and not (treaty_trade and pact.get("replaces_control_trade", false)):
			var blockaded: bool = world != null and world.blockaded_faction(id) == faction and pd.get("bonus", {}).has("naquadah")
			out.append("%s: %s%s" % [str(pd["name"]), str(pd["bonus_text"]), " (blockaded)" if blockaded else ""])
		if faction == "tauri" and accord_active(id):
			out.append("%s: %s" % [str(pact["name"]), str(pact["benefit"])])
	return out

func artifact_known(t: String) -> bool:
	return int(artifacts.get(t, 0)) > 0

## Distinct artifact types delivered to Earth.
func artifact_types_delivered() -> int:
	var n: int = 0
	for t: String in artifacts:
		if int(artifacts[t]) > 0:
			n += 1
	return n

func age(faction: String) -> int:
	return int(factions[faction].get("age", 1)) if factions.has(faction) else 1

const AGE_ROMAN: Array = ["", "I", "II", "III", "IV", "V", "VI"]
# Older saves and the Goa'uld economy retain their original four ages.
const MAX_AGE: int = 4

func expedition_ages() -> bool:
	return bool(flags.get("living_galaxy_v1",false)) and GalaxyCampaign.enabled()

func max_age(faction: String) -> int:
	return 6 if faction=="tauri" and expedition_ages() else MAX_AGE

func age_def(faction: String, n: int) -> Dictionary:
	var key := "living_"+faction if expedition_ages() else faction
	var arr: Array = DataDB.ages.get(key, [])
	return arr[n - 1] if n >= 1 and n <= arr.size() else {}

func building_age(id: String) -> int:
	if id=="shipyard" and expedition_ages():
		return 3
	return int(DataDB.buildings[id].get("age",1))

func unit_age(id: String) -> int:
	if id=="prometheus" and expedition_ages():
		return 3
	return int(DataDB.units[id].get("age",1))

func age_name(faction: String, n: int = -1) -> String:
	return str(age_def(faction, age(faction) if n < 0 else n).get("name", "Age %d" % n))

## Offworld planets a faction holds (Tau'ri: owned or allied; Earth never counts).
func offworld_planets(faction: String) -> int:
	var n: int = 0
	for id: String in planets:
		if id == "earth" or is_sub(id):
			continue
		var o: String = str(planets[id]["owner"])
		if o == faction or (faction == "tauri" and o == "allied"):
			n += 1
	return n

## Area 51 and other Earth sub-locations: not planets, no gate, never counted for control.
func is_sub(id: String) -> bool:
	return bool(DataDB.planets.get(id, {}).get("sub_location", false))

## Is one requirement of an age met? Returns [done, progress text].
func age_req(faction: String, r: Dictionary) -> Array:
	match str(r["type"]):
		"atlantis_link":
			return [bool(flags.get("atlantis_link",false)),""]
		"cruiser":
			var ready: bool = world!=null and world.orbital!=null and world.orbital.count_type(faction,"prometheus")>0
			return [ready,""]
		"artifacts":
			var have: int = artifact_types_delivered() if faction == "tauri" else 0
			return [have >= int(r["n"]), "%d/%d" % [mini(have, int(r["n"])), int(r["n"])]]
		"artifact":
			return [artifact_known(str(r["id"])), ""]
		"offworld_fob":
			var ok: bool = false
			if world != null:
				for z: PlanetZone in world.zone_list:
					if z.id != "earth":
						for b: Building in z.buildings:
							if b.alive and b.built and b.faction == faction and b.type_id == "fob":
								ok = true
			return [ok, ""]
		"planets":
			var have2: int = offworld_planets(faction) if faction == "tauri" else planets_owned(faction)
			return [have2 >= int(r["n"]), "%d/%d" % [mini(have2, int(r["n"])), int(r["n"])]]
		"building":
			if not DataDB.buildings.has(str(r["id"])):
				return [false, "not yet available"]
			var nb: int = 0
			if world != null:
				for z2: PlanetZone in world.zone_list:
					for b2: Building in z2.buildings:
						if b2.alive and b2.built and b2.faction == faction and b2.type_id == str(r["id"]):
							nb += 1
			return [nb > 0, ""]
		"age_time":
			var held: float = time - float(factions[faction].get("age_t", 0.0))
			return [held >= float(r["t"]), "%d:%02d left" % [int(maxf(0.0, float(r["t"]) - held)) / 60, int(maxf(0.0, float(r["t"]) - held)) % 60]]
		"any":
			for sub: Dictionary in r["of"]:
				if bool(age_req(faction, sub)[0]):
					return [true, ""]
			return [false, ""]
	return [false, ""]

## Requirements for the next age: [{text, done, progress}], plus cost check via can_afford.
func next_age_reqs(faction: String) -> Array:
	var out: Array = []
	var d: Dictionary = age_def(faction, age(faction) + 1)
	for r: Dictionary in d.get("reqs", []):
		var st: Array = age_req(faction, r)
		out.append({"text": str(r.get("text", "")), "done": bool(st[0]), "progress": str(st[1])})
	return out

## Why the faction can't start advancing now ("" if it can). Checks cost when check_cost.
func age_locked(faction: String, check_cost: bool = true) -> String:
	if age(faction) >= max_age(faction):
		return "Final age reached"
	if flags.has("aging_" + faction):
		return "Already advancing"
	for r: Dictionary in next_age_reqs(faction):
		if not bool(r["done"]):
			return str(r["text"])
	var d: Dictionary = age_def(faction, age(faction) + 1)
	if check_cost and not can_afford(faction, research_cost(faction, d.get("cost", {}))):
		return "Not enough resources"
	return ""

func set_age(faction: String, n: int) -> void:
	n = clampi(n,1,max_age(faction))
	factions[faction]["age"] = n
	factions[faction]["age_t"] = time
	flags.erase("aging_" + faction)
	EventBus.age_changed.emit(faction, n)

## Why a building can't be started right now ("" if it can). Counts finished and planned ones for limits.
func building_locked(faction: String, id: String) -> String:
	var bd: Dictionary = DataDB.buildings[id]
	if age(faction) < building_age(id):
		return "Requires Age %s" % AGE_ROMAN[building_age(id)]
	var req: String = str(bd.get("requires", ""))
	if req != "" and not flags.has(req):
		return str(bd.get("requires_text", "Requirement not met"))
	var rb: String = str(bd.get("requires_building", ""))
	if rb != "" and world != null and world.count_buildings(faction, rb, true) == 0:
		return str(bd.get("requires_building_text", "Needs a %s" % str(DataDB.buildings[rb]["name"])))
	if bd.has("limit") and world != null and world.count_buildings(faction, id) >= int(bd["limit"]):
		return "Limit reached (%d)" % int(bd["limit"])
	return ""

func has_upgrade(faction: String, id: String) -> bool:
	return factions[faction]["upgrades"].has(id)

## Why an upgrade can't be started ("" if it can, ignoring cost).
func upgrade_locked(faction: String, id: String) -> String:
	var d: Dictionary = DataDB.upgrades[id]
	if has_upgrade(faction, id):
		return "Already developed"
	if flags.has("upgrading_%s_%s" % [faction, id]):
		return "In progress"
	if age(faction) < int(d.get("age", 1)):
		return "Requires Age %s" % AGE_ROMAN[int(d.get("age", 1))]
	var req: String = str(d.get("requires", ""))
	if req != "" and not has_upgrade(faction, req):
		return "Requires %s" % str(DataDB.upgrades[req]["name"])
	return ""

## Does this upgrade change units of this type?
static func upgrade_applies(d: Dictionary, type: String) -> bool:
	if str(d.get("kind", "tech")) == "line":
		return str(d["line"]) == type
	return (d.get("units", []) as Array).has(type)

## Training-time multiplier from techs such as Training Doctrine.
func train_mult(faction: String, type: String) -> float:
	var m: float = 1.0
	for id: String in factions[faction]["upgrades"]:
		var d: Dictionary = DataDB.upgrades[id]
		if upgrade_applies(d, type):
			for e: Dictionary in d["effects"]:
				if str(e["stat"]) == "train_time":
					m *= float(e["mult"])
	if world != null and is_instance_valid(world):
		m /= 1.0 + world.logistics(faction, "train")
	return m

## Worlds where no one may build or be attacked (Nox) / build (Tollana); the AI leaves them alone.
func is_sanctuary(planet: String) -> bool:
	return DataDB.planets.has(planet) and bool(DataDB.planets[planet].get("sanctuary", false))

func is_pacifist(planet: String) -> bool:
	return DataDB.planets.has(planet) and bool(DataDB.planets[planet].get("pacifist", false))

## A Jaffa world the Tau'ri took from the Goa'uld (see World.liberate).
func is_liberated(planet: String) -> bool:
	return flags.has("freed_" + planet) and DataDB.planets.has(planet) and bool(DataDB.planets[planet].get("jaffa_world", false))

func stage(planet: String) -> int:
	return int(planets[planet]["stage"])

func owner_of(planet: String) -> String:
	return str(planets[planet]["owner"])

## Raise the discovery stage of a planet. Returns true if it changed.
func discover(planet: String, new_stage: int, how: String = "", announce := true) -> bool:
	if not planets.has(planet):
		return false
	var old: int = int(planets[planet]["stage"])
	if new_stage <= old:
		return false
	planets[planet]["stage"] = new_stage
	EventBus.planet_discovered.emit(planet, new_stage)
	if old == STAGE_UNKNOWN and announce:
		var pname: String = str(DataDB.planets[planet]["name"])
		var msg: String = "New gate address: %s" % pname
		if how != "":
			msg = "%s  %s added to the dialing computer." % [how, pname]
		if flags.has("living_galaxy_v1"):
			msg = "Nouvelle adresse · " + UiTheme.world_name(planet)
		EventBus.alert.emit(msg, "discovery", planet, Vector3.ZERO)
		Audio.play_ui("discovery")
	return true

func set_planet_owner(planet: String, new_owner: String) -> void:
	if str(planets[planet]["owner"]) == new_owner:
		return
	planets[planet]["owner"] = new_owner
	EventBus.planet_owner_changed.emit(planet)

func planets_owned(faction: String) -> int:
	var n: int = 0
	for id: String in planets:
		if is_sub(id):
			continue
		var o: String = str(planets[id]["owner"])
		if o == faction or (faction == "tauri" and o == "allied"):
			n += 1
	return n

func end_game(win: bool, reason: String) -> void:
	if over:
		return
	over = true
	victory = win
	over_reason = reason
	EventBus.game_over.emit(win, reason)
