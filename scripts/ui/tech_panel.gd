class_name TechPanel
extends ScreenPanel
## Tech Tree screen (F7): every building, unit, upgrade and research of a faction, by age,
## marked done / available / locked with what is still needed.

var faction: String = "tauri"
var fac_btns: Dictionary = {}

const KIND_NAMES: Dictionary = {"building": "BUILDING", "unit": "UNIT", "upgrade": "UPGRADE", "research": "RESEARCH"}

func setup(h: Hud) -> void:
	build(h, "TECH TREE")
	for f: String in ["tauri", "goauld"]:
		var b: Button = Button.new()
		b.text = "TAU'RI" if f == "tauri" else "GOA'ULD (ENEMY)"
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void:
			faction = f
			refresh())
		top_extra.add_child(b)
		fac_btns[f] = b

## All entries of a faction for one age: [{kind, id, name, state, note, cost}] where state is done / ready / busy / locked.
static func entries(f: String, age: int) -> Array:
	var out: Array = []
	for id: String in DataDB.buildings:
		var bd: Dictionary = DataDB.buildings[id]
		if str(bd.get("faction", "")) != f or int(bd.get("age", 1)) != age or not bool(bd.get("buildable", true)):
			continue
		var n: int = GameState.world.count_buildings(f, id, true) if GameState.world != null else 0
		var why: String = GameState.building_locked(f, id)
		var st: String = "done" if n > 0 else ("ready" if why == "" else "locked")
		var note: String = ("Built: %d" % n) if n > 0 else ("Can be built" if why == "" else why)
		if n > 0 and why.begins_with("Limit"):
			note += " (limit reached)"
		out.append({"kind": "building", "id": id, "name": str(bd["name"]), "state": st, "note": note, "cost": bd.get("cost", {})})
	for id: String in DataDB.units:
		var ud: Dictionary = DataDB.units[id]
		if str(ud.get("faction", "")) != f or int(ud.get("age", 1)) != age or bool(ud.get("npc", false)):
			continue
		var at: Array = []
		for bid: String in DataDB.buildings:
			if (DataDB.buildings[bid].get("trains", []) as Array).has(id):
				at.append(str(DataDB.buildings[bid]["name"]))
		var ok: bool = GameState.age(f) >= age
		out.append({"kind": "unit", "id": id, "name": str(ud["name"]), "state": "ready" if ok else "locked",
			"note": ("Trained at " + ", ".join(PackedStringArray(at))) if ok else "Requires Age %s" % GameState.AGE_ROMAN[age], "cost": ud.get("cost", {})})
	for id: String in DataDB.upgrades:
		var pd: Dictionary = DataDB.upgrades[id]
		if not (pd is Dictionary) or str(pd.get("faction", "")) != f or int(pd.get("age", 1)) != age:
			continue
		var why2: String = GameState.upgrade_locked(f, id)
		var st2: String = "done" if why2 == "Already developed" else ("busy" if why2 == "In progress" else ("ready" if why2 == "" else "locked"))
		var where: String = str(DataDB.buildings[str(pd["building"])]["name"]) if DataDB.buildings.has(str(pd.get("building", ""))) else ""
		var note2: String = str(pd.get("desc", ""))
		if st2 == "ready" and where != "":
			note2 += "\nResearch at the " + where
		elif st2 == "locked":
			note2 += "\n" + why2
		out.append({"kind": "upgrade", "id": id, "name": str(pd["name"]), "state": st2, "note": note2, "cost": pd.get("cost", {})})
	if f == "tauri":
		for id: String in DataDB.research:
			var rd: Dictionary = DataDB.research[id]
			if not (rd is Dictionary) or int(rd.get("age", 1)) != age:
				continue
			var st3: String = "locked"
			var note3: String = str(rd.get("desc", ""))
			if GameState.flags.has("research_" + id):
				st3 = "done"
			elif GameState.flags.has("researching_" + id):
				st3 = "busy"
			else:
				var req: String = str(rd.get("requires", ""))
				if GameState.age(f) < age:
					note3 += "\nRequires Age %s" % GameState.AGE_ROMAN[age]
				elif req != "" and not GameState.flags.has(req):
					note3 += "\n" + str(rd.get("requires_text", "Requirement not met"))
				else:
					st3 = "ready"
					note3 += "\nResearch at the Research Lab"
			out.append({"kind": "research", "id": id, "name": str(rd["name"]), "state": st3, "note": note3, "cost": rd.get("cost", {})})
	return out

func _sync() -> void:
	for f: String in fac_btns:
		(fac_btns[f] as Button).button_pressed = f == faction
	var cur: int = GameState.age(faction)
	add_label(body, "Current age: %s.  Green: done.  Yellow: available now.  Blue: in progress.  Grey: locked (the reason is shown)." % GameState.age_name(faction), 16, UiTheme.DIM)
	var cols: HBoxContainer = HBoxContainer.new()
	cols.add_theme_constant_override("separation", 10)
	body.add_child(cols)
	for age: int in range(1, GameState.MAX_AGE + 1):
		var col: VBoxContainer = VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		col.custom_minimum_size = Vector2(322, 0)
		cols.add_child(col)
		var hc: Color = UiTheme.GREEN if age <= cur else (UiTheme.YELLOW if age == cur + 1 else UiTheme.DIM)
		add_label(col, "AGE %s  -  %s" % [GameState.AGE_ROMAN[age], GameState.age_name(faction, age).to_upper()], 19, hc, UiTheme.font_bold())
		for e: Dictionary in entries(faction, age):
			col.add_child(_card(e))

func _card(e: Dictionary) -> Control:
	var col: Color = {"done": UiTheme.GREEN, "ready": UiTheme.YELLOW, "busy": UiTheme.BLUE}.get(str(e["state"]), UiTheme.LINE)
	var pc: PanelContainer = PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.NAVY_LIGHT, col, 2 if str(e["state"]) != "locked" else 1, 3, 6))
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	pc.add_child(vb)
	var hb: HBoxContainer = HBoxContainer.new()
	vb.add_child(hb)
	var nm: Label = UiTheme.label(str(e["name"]), 16, UiTheme.TEXT if str(e["state"]) != "locked" else UiTheme.DIM, UiTheme.font_bold())
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb.add_child(nm)
	hb.add_child(UiTheme.label(str(KIND_NAMES[str(e["kind"])]), 12, col))
	var cost_t: String = DataDB.cost_text(e["cost"]) if not (e["cost"] as Dictionary).is_empty() else ""
	var note: String = str(e["note"]) + ("\nCost: " + cost_t if cost_t != "" and str(e["state"]) != "done" else "")
	var nl: Label = UiTheme.label(note, 13, UiTheme.DIM)
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.custom_minimum_size = Vector2(300, 0)
	vb.add_child(nl)
	return pc
