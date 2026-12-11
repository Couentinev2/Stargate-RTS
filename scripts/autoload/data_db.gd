extends Node
## Loads all balance data from data/*.json.

var units: Dictionary = {}
var buildings: Dictionary = {}
var planets: Dictionary = {}
var planet_order: Array = []
var zone_ids: Array = []        # planets reachable by gate, then sub-locations (Area 51)
var research: Dictionary = {}
var artifacts: Dictionary = {}
var ages: Dictionary = {}
var upgrades: Dictionary = {}
var lore: Dictionary = {}

const GLYPH_FALLBACK: Array = ["Crater", "Virgo", "Bootes", "Centaurus", "Libra", "Serpens Caput", "Norma", "Scorpius", "Corona Australis", "Scutum", "Sagittarius", "Aquila", "Microscopium", "Capricornus", "Piscis Austrinus", "Equuleus", "Aquarius", "Pegasus", "Sculptor", "Pisces", "Andromeda", "Triangulum", "Aries", "Perseus", "Cetus", "Taurus", "Auriga", "Eridanus", "Orion", "Canis Minor", "Monoceros", "Gemini", "Hydra", "Lynx", "Cancer", "Sextans", "Leo Minor", "Leo", "Earth"]

func _ready() -> void:
	reload()

func _load(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var txt: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		return parsed
	push_error("DataDB: failed to parse " + path)
	return {}

func reload() -> void:
	units = _load("res://data/units.json")
	buildings = _load("res://data/buildings.json")
	var p: Dictionary = _load("res://data/planets.json")
	planets = p.get("planets", {})
	planet_order = p.get("order", [])
	zone_ids = planet_order + p.get("extra", [])
	research = _load("res://data/research.json")
	upgrades = _load("res://data/upgrades.json")
	lore = _load("res://data/lore.json")
	artifacts = _load("res://data/artifacts.json")
	ages = _load("res://data/ages.json")
	for id: String in units:
		units[id]["id"] = id
	for id: String in buildings:
		buildings[id]["id"] = id
	# canon addresses from lore research override the placeholders
	var addr: Dictionary = lore.get("addresses", {})
	for id: String in planets:
		planets[id]["id"] = id
		if addr.has(id) and addr[id] is Array and (addr[id] as Array).size() == 6:
			planets[id]["address"] = addr[id]
		var des: Dictionary = lore.get("designations", {})
		if des.has(id) and des[id] is String:
			planets[id]["designation"] = des[id]

func glyph_name(n: int) -> String:
	var g: Array = lore.get("glyphs", GLYPH_FALLBACK)
	if g.size() < 39:
		g = GLYPH_FALLBACK
	return str(g[clampi(n - 1, 0, 38)])

func cost_text(cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	if int(cost.get("supplies", 0)) > 0:
		parts.append("%d Supplies" % int(cost["supplies"]))
	if int(cost.get("materials", 0)) > 0:
		parts.append("%d Materials" % int(cost["materials"]))
	if int(cost.get("naquadah", 0)) > 0:
		parts.append("%d Naquadah" % int(cost["naquadah"]))
	return "  ".join(parts) if parts.size() > 0 else "Free"

func tips() -> Array:
	var t: Array = lore.get("tips", [])
	if t.is_empty():
		t = ["The Stargate was unearthed at Giza in 1928.", "Jaffa carry a larval Goa'uld that grants strength and long life.", "A wormhole only travels one way: never step into an incoming one."]
	return t
