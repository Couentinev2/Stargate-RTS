class_name SaveGame
extends RefCounted
## Save / load. The terrain, decor and resource layout are generated from fixed seeds, so a save holds
## only what changes: GameState, every unit, building, artifact, ship, resource amount, fog, open sectors,
## transits and the AI. Object references inside saved values (unit targets, squad members, carried
## artifacts...) are written as {"__ref": key} and resolved after everything is rebuilt.

const VERSION: int = 1
const DIR: String = "user://saves/"
const SLOTS: Array = ["slot1", "slot2", "slot3", "autosave"]

const UNIT_SKIP: Array = ["vis", "squad", "zone", "def", "selected", "_ring", "_bar", "uid", "_team_tag"]
const BUILDING_SKIP: Array = ["vis", "scaffold", "zone", "def", "selected", "_ring", "_bar", "uid", "cell", "size", "cells", "rot"]
const ARTIFACT_SKIP: Array = ["vis", "beam", "glow", "zone", "def", "site"]
const GS_SKIP: Array = ["world", "headless"]
const WORLD_KEEP: Array = ["loss_timer", "abydos_raid_seen", "abydos_raid_clear_t", "dial_queue", "transits", "speed", "_art_t", "_poi_t", "_sec_t"]
const AI_SKIP: Array = ["world", "fleet", "squads", "cfg"]

static func path(slot: String) -> String:
	return DIR + slot + ".sav"

static func exists(slot: String) -> bool:
	return FileAccess.file_exists(path(slot))

## Header of a slot for menus: {time, difficulty, saved, ages} or {} if empty or unreadable.
static func info(slot: String) -> Dictionary:
	var d: Dictionary = read(slot)
	return d.get("meta", {}) if not d.is_empty() else {}

static func read(slot: String) -> Dictionary:
	if not exists(slot):
		return {}
	var f: FileAccess = FileAccess.open(path(slot), FileAccess.READ)
	if f == null:
		return {}
	var v: Variant = f.get_var(false)
	if typeof(v) != TYPE_DICTIONARY or int((v as Dictionary).get("version", 0)) != VERSION:
		return {}
	return v

static func write(world: World, slot: String) -> bool:
	if world.tutorial != null:
		return false  # the guided episode is short and scripted: it is not saved
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var data: Dictionary = capture(world)
	var f: FileAccess = FileAccess.open(path(slot), FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(data, false)
	f.close()
	return true

# ------------------------------------------------------------------ generic encoding

static func _enc(v: Variant, ids: Dictionary) -> Variant:
	match typeof(v):
		TYPE_OBJECT:
			if v == null or not is_instance_valid(v):
				return null
			var k: Variant = ids.get((v as Object).get_instance_id(), null)
			return {"__ref": k} if k != null else null
		TYPE_ARRAY:
			var out: Array = []
			for e: Variant in v:
				out.append(_enc(e, ids))
			return out
		TYPE_DICTIONARY:
			var od: Dictionary = {}
			for key: Variant in v:
				od[_enc(key, ids)] = _enc(v[key], ids)
			return od
	return v

static func _dec(v: Variant, objs: Dictionary) -> Variant:
	match typeof(v):
		TYPE_ARRAY:
			var out: Array = []
			for e: Variant in v:
				out.append(_dec(e, objs))
			return out
		TYPE_DICTIONARY:
			var d: Dictionary = v
			if d.size() == 1 and d.has("__ref"):
				var o: Variant = objs.get(d["__ref"], null)
				return o if o != null and is_instance_valid(o) else null
			var od: Dictionary = {}
			for key: Variant in d:
				od[_dec(key, objs)] = _dec(d[key], objs)
			return od
	return v

## Script variables of `obj` (own and inherited), encoded. Object values that are not saved entities are left out.
static func _props(obj: Object, ids: Dictionary, skip: Array = [], keep: Array = []) -> Dictionary:
	var out: Dictionary = {}
	for p: Dictionary in obj.get_property_list():
		if not (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var n: String = str(p["name"])
		if skip.has(n) or (not keep.is_empty() and not keep.has(n)):
			continue
		var v: Variant = obj.get(n)
		if typeof(v) == TYPE_OBJECT and v != null and is_instance_valid(v) and not ids.has((v as Object).get_instance_id()):
			continue   # visual nodes, materials, helpers
		if typeof(v) == TYPE_CALLABLE or typeof(v) == TYPE_SIGNAL:
			continue
		out[n] = _enc(v, ids)
	return out

static func _apply(obj: Object, d: Dictionary, objs: Dictionary) -> void:
	for n: Variant in d:
		var v: Variant = _dec(d[n], objs)
		var cur: Variant = obj.get(str(n))
		if typeof(cur) == TYPE_ARRAY and (cur as Array).is_typed():
			(cur as Array).clear()
			if typeof(v) == TYPE_ARRAY:
				(cur as Array).assign(v)
		elif typeof(cur) == TYPE_DICTIONARY and (cur as Dictionary).is_typed():
			(cur as Dictionary).clear()
			if typeof(v) == TYPE_DICTIONARY:
				(cur as Dictionary).assign(v)
		elif cur != null and typeof(cur) != typeof(v) and not (typeof(cur) == TYPE_OBJECT and v == null) and not (typeof(cur) in [TYPE_INT, TYPE_FLOAT] and typeof(v) in [TYPE_INT, TYPE_FLOAT]):
			continue   # the variable changed type since the save: keep the fresh value
		else:
			obj.set(str(n), v)

static func _res_key(z: PlanetZone, r: Node3D) -> String:
	return "r:%s:%d,%d" % [z.id, roundi(r.position.x * 4.0), roundi(r.position.z * 4.0)]

# ------------------------------------------------------------------ capture

static func _all_units(world: World) -> Array:
	var out: Array = []
	for z: PlanetZone in world.zone_list:
		for c: Node in z.ent_root.get_children():
			if c is Unit and (c as Unit).alive and not c.is_queued_for_deletion():
				out.append(c)
	return out

static func capture(world: World) -> Dictionary:
	var ids: Dictionary = {}
	var units: Array = _all_units(world)
	for u: Unit in units:
		ids[u.get_instance_id()] = "u%d" % u.uid
	for z: PlanetZone in world.zone_list:
		ids[z.get_instance_id()] = "z:" + z.id
		for b: Building in z.buildings:
			if b.alive:
				ids[b.get_instance_id()] = "b%d" % b.uid
		for r: Node3D in z.resources:
			ids[r.get_instance_id()] = _res_key(z, r)
	var arts: Array = []
	for a: Artifact in world.artifacts:
		if is_instance_valid(a) and a.alive:
			ids[a.get_instance_id()] = "a%d" % arts.size()
			arts.append(a)
	var d: Dictionary = {"version": VERSION}
	var ages: Dictionary = {}
	for f: String in ["tauri", "goauld"]:
		ages[f] = GameState.age(f)
	d["meta"] = {"time": GameState.time, "difficulty": GameState.difficulty, "saved": Time.get_datetime_string_from_system(false, true), "ages": ages}
	d["gs"] = _props(GameState, ids, GS_SKIP)
	d["world"] = _props(world, ids, [], WORLD_KEEP)
	d["active"] = world.active_zone.id if world.active_zone != null else "earth"
	if world.cam != null:
		d["cam"] = {"focus": world.cam.focus, "yaw": world.cam.yaw, "dist": world.cam.dist}
	var zl: Dictionary = {}
	for z: PlanetZone in world.zone_list:
		var res: Dictionary = {}
		for r: Node3D in z.resources:
			res[_res_key(z, r)] = float(r.get("amount"))
		var gd: Dictionary = {}
		if z.gate != null:
			var g: Stargate = z.gate
			gd = {"iris": g.iris_closed, "arrivals": _enc(g.arrivals, ids)}
		zl[z.id] = {"res": res, "fog": z.fog_exp, "reveal_all": z.reveal_all, "reveals": z.temp_reveals.duplicate(true), "gate": gd}
	d["zones"] = zl
	var bl: Array = []
	for z: PlanetZone in world.zone_list:
		for b: Building in z.buildings:
			if b.alive:
				bl.append({"uid": b.uid, "type": b.type_id, "faction": b.faction, "zone": z.id, "cell": b.cell, "rot": b.rot, "built": b.built, "p": _props(b, ids, BUILDING_SKIP)})
	d["buildings"] = bl
	var ul: Array = []
	for u: Unit in units:
		ul.append({"uid": u.uid, "type": u.type_id, "faction": u.faction, "zone": u.zone.id, "pos": u.position, "in_zone": u.zone.units.has(u), "p": _props(u, ids, UNIT_SKIP)})
	d["units"] = ul
	var al: Array = []
	for a: Artifact in arts:
		al.append({"type": a.type, "zone": a.zone.id, "pos": a.position, "site": a.site, "wreck": a.wreck, "p": _props(a, ids, ARTIFACT_SKIP)})
	d["artifacts"] = al
	d["orbital"] = {"ships": _enc(world.orbital.ships, ids), "uid": world.orbital._uid}
	d["digs"] = world.digs.save()
	d["debris"] = world.debris.save()
	if world.living():
		d["freight"] = world.freight.save().duplicate(true)
		d["distress"] = world.distress.save().duplicate(true)
		d["trade"] = world.trade.save().duplicate(true)
		d["rivalry"] = world.rivalry.save().duplicate(true)
		d["relief"] = world.relief.save()
		d["echoes"] = world.echoes.save()
		d["deep"] = world.deep.save()
	if world.ai != null:
		var sq: Array = []
		for s: Variant in world.ai.squads:
			sq.append(_props(s, ids))
		d["ai"] = {"p": _props(world.ai, ids, AI_SKIP), "fleet": _props(world.ai.fleet, ids, ["ai", "world"]) if world.ai.fleet != null else {}, "squads": sq}
	return d

# ------------------------------------------------------------------ restore

## First step of a load, before the world is built: resources, ages, research, flags, clock.
static func apply_game_state(d: Dictionary) -> void:
	# Keep defaults for planets that didn't exist when this campaign was saved.
	var planet_defaults := GameState.planets
	_apply(GameState, d["gs"], {})
	GameState.planets.merge(planet_defaults, false)
	GameState.over = false

## Called by World._ready (instead of the starting setup) when World.load_data is set.
static func restore(world: World, d: Dictionary) -> void:
	var objs: Dictionary = {}
	for z: PlanetZone in world.zone_list:
		objs["z:" + z.id] = z
	# Opening doors have already been paid for. Complete their animation on load.
	for id: String in EarthSectors.SECTORS:
		if id != "A" and (GameState.flags.has("sector_" + id) or GameState.flags.has("sector_opening_" + id)):
			EarthSectors.restore_open(world.zones["earth"], id)
	# resources: drop the ones used up, set the rest
	for z: PlanetZone in world.zone_list:
		if not d["zones"].has(z.id):
			continue  # new world, including its untouched resource deposits
		var zd: Dictionary = d["zones"][z.id]
		var res: Dictionary = zd.get("res", {})
		for r: Node3D in z.resources.duplicate():
			var k: String = _res_key(z, r)
			if res.has(k):
				r.set("amount", float(res[k]))
				objs[k] = r
			else:
				r.call("deplete")
		if zd.has("fog") and (zd["fog"] as PackedByteArray).size() == z.fog_exp.size():
			z.fog_exp = zd["fog"]
		z.reveal_all = bool(zd.get("reveal_all", false))
		z.temp_reveals = zd.get("reveals",[]).duplicate(true)
		if z.gate != null and zd.has("gate") and not (zd["gate"] as Dictionary).is_empty():
			(z.gate as Stargate).iris_closed = bool(zd["gate"]["iris"])
	var max_uid: int = 0
	var blist: Array = []
	for bd: Dictionary in d["buildings"]:
		var z: PlanetZone = world.zones[str(bd["zone"])]
		var b: Building = Building.new()
		z.ent_root.add_child(b)
		b.rot = int(bd["rot"])
		b.setup(z, str(bd["type"]), str(bd["faction"]), bd["cell"], bool(bd["built"]))
		b.uid = int(bd["uid"])
		max_uid = maxi(max_uid, b.uid)
		objs["b%d" % b.uid] = b
		blist.append([b, bd])
	var ulist: Array = []
	for ud: Dictionary in d["units"]:
		var z2: PlanetZone = world.zones[str(ud["zone"])]
		var u: Unit = Unit.new()
		z2.ent_root.add_child(u)
		u.setup(z2, str(ud["type"]), str(ud["faction"]), ud["pos"])
		u.position = ud["pos"]
		u.uid = int(ud["uid"])
		max_uid = maxi(max_uid, u.uid)
		if not bool(ud["in_zone"]):
			z2.units.erase(u)
			u.visible = false
		objs["u%d" % u.uid] = u
		ulist.append([u, ud])
	Entity._next_uid = maxi(Entity._next_uid, max_uid + 1)
	var alist: Array = []
	for i: int in (d["artifacts"] as Array).size():
		var ad: Dictionary = d["artifacts"][i]
		var a: Artifact = world.spawn_artifact(str(ad["type"]), world.zones[str(ad["zone"])], ad["pos"], ad["site"], bool(ad["wreck"]))
		objs["a%d" % i] = a
		alist.append([a, ad])
	# second pass: state and references
	for e: Array in blist:
		var b2: Building = e[0]
		_apply(b2, e[1]["p"], objs)
		if b2.vis != null:
			BuildingVisuals.set_level(b2.vis, b2.type_id, b2.level)
			b2.refresh_age_look()
			b2._update_construction_visual()
		b2._update_bar()
	for e: Array in ulist:
		var u2: Unit = e[0]
		_apply(u2, e[1]["p"], objs)
		u2.position = e[1]["pos"]
		# The old lift was a facade. Clear only the newly occupied strip.
		if GameState.flags.has(World.BasePlan.FLAG) and u2.zone.id=="earth" and not u2.flying and bool(e[1]["in_zone"]):
			if World.BasePlan.Wings.LIFT_SHAFT.has_point(Vector2(u2.position.x,u2.position.z)):
				u2.position = u2.zone.nearest_free_pos(u2.position)
		u2.squad = null
		if u2.vis != null:
			u2.vis.set_tier(u2.tier)
			u2.vis.set_rank(u2.rank)
		u2._update_bar()
	for e: Array in alist:
		var a2: Artifact = e[0]
		_apply(a2, e[1]["p"], objs)
		a2.position = e[1]["pos"]
	_apply(world, d["world"], objs)
	# units that were stepping through a Stargate arrive at the far gate now
	for z: PlanetZone in world.zone_list:
		var gd2: Dictionary = d["zones"].get(z.id, {}).get("gate", {})
		for arr: Variant in _dec(gd2.get("arrivals", []), objs):
			var au: Unit = (arr as Array)[0] if typeof(arr) == TYPE_ARRAY else null
			if au != null and is_instance_valid(au):
				# A new incoming rescue can restart immediately after loading.
				var distance := 10.5 if world.living() else 6.0
				world.relocate(au, z, z.nearest_free_pos(z.gate_pos + z.gate_dir * distance))
	var in_world_transit: Array = []
	for tr: Array in world.transits:
		in_world_transit.append(tr[0])
	world.orbital.ships.clear()
	for s: Variant in _dec(d["orbital"]["ships"], objs):
		world.orbital.ships.append(s)
		# Keep passengers in orbit. Older saves may contain the same person
		# in the ship's manifest and on the ground after a reload.
		for passenger: Unit in s.get("troops",[])+s.get("docked",[]):
			if not is_instance_valid(passenger): continue
			in_world_transit.append(passenger)
			passenger.in_transit=true
			passenger.zone.units.erase(passenger)
			passenger.visible=false
	for e: Array in ulist:
		var u3: Unit = e[0]
		if u3.in_transit and not in_world_transit.has(u3):
			world.relocate(u3, u3.zone, u3.zone.nearest_free_pos(u3.zone.gate_pos + u3.zone.gate_dir * 6.0))
	world.orbital._uid = int(d["orbital"]["uid"])
	if d.has("digs"):
		world.digs.restore(d["digs"])
	if d.has("ai") and world.ai != null:
		var intel: Dictionary = world.ai.known
		var weights: Dictionary = world.ai.fail_mult
		_apply(world.ai, d["ai"]["p"], objs)
		world.ai.known.merge(intel, false)
		world.ai.fail_mult.merge(weights, false)
		if world.ai.fleet != null:
			_apply(world.ai.fleet, d["ai"]["fleet"], objs)
		world.ai.squads.clear()
		for sd: Dictionary in d["ai"]["squads"]:
			var sq: AISquad = AISquad.new()
			_apply(sq, sd, objs)
			var alive_units: Array = []
			for su: Variant in sq.units:
				if su != null and is_instance_valid(su):
					(su as Unit).squad = sq
					alive_units.append(su)
			sq.units = alive_units
			world.ai.squads.append(sq)
