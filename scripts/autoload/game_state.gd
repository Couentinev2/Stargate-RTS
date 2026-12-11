extends Node
## Factions, resources, population, planet discovery and ownership.

const POP_MAX: int = 200
const RES: Array = ["supplies", "materials", "naquadah"]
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
	res_mult = {"tauri": 1.0, "goauld": [0.8, 1.0, 1.3][clampi(diff, 0, 2)]}
	factions = {
		"tauri": _new_faction(300, 300, 0),
		"goauld": _new_faction(400, 400, 100),
		"neutral": _new_faction(0, 0, 0),
	}
	planets = {}
	for id: String in DataDB.planets:
		planets[id] = {"stage": int(DataDB.planets[id].get("start_stage", 0)), "owner": "none", "threat": 0.0}

func _new_faction(s: int, m: int, n: int) -> Dictionary:
	return {
		"res": {"supplies": float(s), "materials": float(m), "naquadah": float(n)},
		"pop": 0, "pop_cap": 0,
		"upgrades": {},
		"age": 1,
		"stats": {"trained": 0, "lost": 0, "kills": 0, "gathered": 0.0, "buildings_lost": 0, "artifacts": 0},
	}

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
		r[k] = float(r[k]) - float(cost.get(k, 0))
	EventBus.resources_changed.emit(faction)
	return true

func refund(faction: String, cost: Dictionary, frac: float = 1.0) -> void:
	var r: Dictionary = factions[faction]["res"]
	for k: String in RES:
		r[k] = float(r[k]) + float(cost.get(k, 0)) * frac
	EventBus.resources_changed.emit(faction)

func add_res(faction: String, kind: String, amount: float, gathered: bool = true) -> void:
	var f: Dictionary = factions[faction]
	if gathered:
		amount *= float(res_mult.get(faction, 1.0))
	f["res"][kind] = float(f["res"][kind]) + amount
	if gathered:
		f["stats"]["gathered"] = float(f["stats"]["gathered"]) + amount
	EventBus.resources_changed.emit(faction)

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
	for id: String in planets:
		if bonus_faction(id) == faction:
			m += float(DataDB.planets[id].get("bonus", {}).get("research_speed", 0.0))
	return m

## One line per active planet bonus, for tooltips.
func bonus_lines(faction: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for id: String in planets:
		if bonus_faction(id) == faction:
			var pd: Dictionary = DataDB.planets[id]
			if pd.has("bonus_text"):
				out.append("%s: %s" % [str(pd["name"]), str(pd["bonus_text"])])
			if int(pd.get("funding_per_min", 0)) > 0 and faction == "tauri":
				out.append("%s: +%d Supplies / min (funding)" % [str(pd["name"]), int(pd["funding_per_min"])])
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

const AGE_ROMAN: Array = ["", "I", "II", "III", "IV"]

## Why a building can't be started right now ("" if it can). Counts finished and planned ones for limits.
func building_locked(faction: String, id: String) -> String:
	var bd: Dictionary = DataDB.buildings[id]
	if age(faction) < int(bd.get("age", 1)):
		return "Requires Age %s" % AGE_ROMAN[int(bd.get("age", 1))]
	var req: String = str(bd.get("requires", ""))
	if req != "" and not flags.has(req):
		return str(bd.get("requires_text", "Requirement not met"))
	if bd.has("limit") and world != null and world.count_buildings(faction, id) >= int(bd["limit"]):
		return "Limit reached (%d)" % int(bd["limit"])
	return ""

func has_upgrade(faction: String, id: String) -> bool:
	return factions[faction]["upgrades"].has(id)

func stage(planet: String) -> int:
	return int(planets[planet]["stage"])

func owner_of(planet: String) -> String:
	return str(planets[planet]["owner"])

## Raise the discovery stage of a planet. Returns true if it changed.
func discover(planet: String, new_stage: int, how: String = "") -> bool:
	if not planets.has(planet):
		return false
	var old: int = int(planets[planet]["stage"])
	if new_stage <= old:
		return false
	planets[planet]["stage"] = new_stage
	EventBus.planet_discovered.emit(planet, new_stage)
	if old == STAGE_UNKNOWN:
		var pname: String = str(DataDB.planets[planet]["name"])
		var msg: String = "New gate address: %s" % pname
		if how != "":
			msg = "%s  %s added to the dialing computer." % [how, pname]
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
