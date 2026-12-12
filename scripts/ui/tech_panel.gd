class_name TechPanel
extends ScreenPanel
## Tech Tree screen (F7): every building, unit, upgrade and research of a faction, by age,
## marked done / available / locked with what is still needed.

var faction: String = "tauri"
var fac_btns: Dictionary = {}

const KIND_NAMES := {"building":"BÂTIMENT","unit":"UNITÉ","upgrade":"AMÉLIORATION","research":"RECHERCHE","programme":"PROGRAMME"}
const FR := preload("res://scripts/ui/french.gd")
const STEPS := ["","Réactivation","Naquadah","Programme spatial","Asgards","Atlantis","Destinée"]
var selected_age := 0

func setup(h: Hud) -> void:
	build(h, "TECHNOLOGIES")
	for f: String in ["tauri", "goauld"]:
		var b: Button = Button.new()
		b.text = "TAU’RI" if f == "tauri" else "GOA’ULDS"
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void:
			faction = f
			selected_age = 0
			refresh())
		top_extra.add_child(b)
		fac_btns[f] = b

## All entries of a faction for one age: [{kind, id, name, state, note, cost}] where state is done / ready / busy / locked.
static func entries(f: String, age: int) -> Array:
	var out: Array = []
	for id: String in DataDB.buildings:
		var bd: Dictionary = DataDB.buildings[id]
		if str(bd.get("faction", "")) != f or GameState.building_age(id) != age or not bool(bd.get("buildable", true)):
			continue
		var n: int = GameState.world.count_buildings(f, id, true) if GameState.world != null else 0
		var why: String = GameState.building_locked(f, id)
		var st: String = "done" if n > 0 else ("ready" if why == "" else "locked")
		var note: String = ("Construits · %d" % n) if n > 0 else ("Construction possible" if why == "" else FR.message(why))
		if n > 0 and why.begins_with("Limit"):
			note += " (limite atteinte)"
		out.append({"kind": "building", "id": id, "name": str(bd["name"]), "state": st, "note": note, "cost": bd.get("cost", {})})
	for id: String in DataDB.units:
		var ud: Dictionary = DataDB.units[id]
		if str(ud.get("faction", "")) != f or GameState.unit_age(id) != age or bool(ud.get("npc", false)) or ud.get("hero",false):
			continue
		var at: Array = []
		for bid: String in DataDB.buildings:
			if (DataDB.buildings[bid].get("trains", []) as Array).has(id):
				at.append(str(DataDB.buildings[bid]["name"]))
		var ok: bool = GameState.age(f) >= age
		out.append({"kind": "unit", "id": id, "name": str(ud["name"]), "state": "ready" if ok else "locked",
			"note": ("Entraînement · " + ", ".join(PackedStringArray(at))) if ok else "Âge %s requis" % GameState.AGE_ROMAN[age], "cost": ud.get("cost", {})})
	for id: String in DataDB.upgrades:
		var pd: Dictionary = DataDB.upgrades[id]
		if not (pd is Dictionary) or str(pd.get("faction", "")) != f or int(pd.get("age", 1)) != age:
			continue
		var why2: String = GameState.upgrade_locked(f, id)
		var st2: String = "done" if why2 == "Already developed" else ("busy" if why2 == "In progress" else ("ready" if why2 == "" else "locked"))
		var where: String = str(DataDB.buildings[str(pd["building"])]["name"]) if DataDB.buildings.has(str(pd.get("building", ""))) else ""
		var note2: String = str(pd.get("desc", ""))
		if st2 == "ready" and where != "":
			note2 += "\nRecherche · " + where
		elif st2 == "locked":
			note2 += "\n" + FR.message(why2)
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
					note3 += "\nÂge %s requis" % GameState.AGE_ROMAN[age]
				elif req != "" and not GameState.flags.has(req):
					note3 += "\n" + str(rd.get("requires_text", "Condition non remplie"))
				else:
					st3 = "ready"
					note3 += "\nRecherche au laboratoire"
			out.append({"kind": "research", "id": id, "name": str(rd["name"]), "state": st3, "note": note3, "cost": rd.get("cost", {})})
	if f=="tauri" and GameState.expedition_ages() and age>=4 and age<=6:
		var details := GameState.age_def(f,age)
		var title := ["Coopération asgarde","Expédition Atlantis","Mission du Destinée"][age-4] as String
		out.append({"kind":"programme","id":"era_"+str(age),"name":title,"state":"done" if GameState.age(f)>=age else "locked","note":details.unlocks,"cost":{}})
	return out

func open() -> void:
	selected_age = 0
	super.open()

func _sync() -> void:
	for f: String in fac_btns:
		(fac_btns[f] as Button).button_pressed = f == faction
	var current := GameState.age(faction)
	var limit := GameState.max_age(faction)
	if selected_age<1 or selected_age>limit:
		selected_age = current
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation",6)
	body.add_child(nav)
	for n in range(1,limit+1):
		var b := Button.new()
		var short := STEPS[n] as String if faction=="tauri" and GameState.expedition_ages() else GameState.age_name(faction,n)
		b.text = "%s   %s" % [GameState.AGE_ROMAN[n],short]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.button_pressed = n==selected_age
		b.custom_minimum_size.y = 45
		b.add_theme_color_override("font_color",UiTheme.GREEN if n<=current else UiTheme.DIM)
		b.pressed.connect(func() -> void:
			selected_age = n
			refresh())
		nav.add_child(b)
	var data := GameState.age_def(faction,selected_age)
	var reached := selected_age<=current
	var active := selected_age==current+1 and GameState.flags.has("aging_"+faction)
	var stage := "En cours" if active else ("Acquis" if reached else "À débloquer")
	var header := "ÂGE %s   ·   %s      /      %s" % [GameState.AGE_ROMAN[selected_age],str(data.name).to_upper(),stage]
	add_label(body,header,26,UiTheme.YELLOW,UiTheme.font_bold())
	add_label(body,data.quote,18,UiTheme.TEXT)
	if not reached:
		var reqs := PackedStringArray()
		for r: Dictionary in data.get("reqs",[]):
			var info := GameState.age_req(faction,r)
			reqs.append(("[OK]  " if info[0] else "[  ]  ")+str(r.text)+("  (%s)" % info[1] if info[1]!="" else ""))
		if not reqs.is_empty():
			add_label(body,"       ".join(reqs),17,UiTheme.TEXT)
		var price := DataDB.cost_text(GameState.research_cost(faction,data.cost))
		add_label(body,"%s    ·    environ %d s" % [price,ceili(float(data.time)/GameState.research_speed(faction))],17,UiTheme.YELLOW)
	if selected_age>=5:
		_expedition(selected_age-5,data)
		return
	add_label(body,"Vert · obtenu       Or · disponible       Bleu · en cours       Gris · verrouillé",16,UiTheme.DIM)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",9)
	grid.add_theme_constant_override("v_separation",8)
	body.add_child(grid)
	for item: Dictionary in entries(faction,selected_age):
		grid.add_child(_card(item))

func _expedition(index: int,data: Dictionary) -> void:
	var w := GameState.world as World
	var job: Dictionary = w.deep.jobs[w.deep.ROUTES[index]]
	var locked: bool = not w.deep.available(index)
	var tint := UiTheme.YELLOW if index else UiTheme.BLUE
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",UiTheme.box(Color("0b1c2c"),UiTheme.LINE,1,5,18))
	body.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",34)
	panel.add_child(row)
	var scope := Control.new()
	scope.custom_minimum_size = Vector2(305,290)
	row.add_child(scope)
	scope.draw.connect(func() -> void:
		var center := scope.size*.5
		for star in 185:
			var p := Vector2(sin(star*5.1),cos(star*12.7))*scope.size*.47
			scope.draw_circle(center+p,1.+.7*sin(star*8.),Color(tint,.35))
		for rad: float in [57.,88.,101.,108.,125.]:
			scope.draw_arc(center,rad,0.,TAU,110,Color(tint,.47),1.4,true)
		for j in 72:
			var axis := Vector2.UP.rotated(float(j)*TAU/72.)
			scope.draw_line(center+axis*91.,center+axis*98.,Color(tint,.63),1.9,true)
		for j in 8+index:
			var a := float(j)*TAU/(8.+index)
			var radius := Vector2.UP.rotated(a)
			var across := radius.orthogonal()*10.
			var tip := center+radius*85.
			var edge := center+radius*110.
			scope.draw_colored_polygon(PackedVector2Array([edge-across,tip,edge+across]),UiTheme.YELLOW)
			scope.draw_circle(center+radius*121.,4.,UiTheme.GOLD)
		for j in 6:
			var f := float(j)*TAU/6.
			scope.draw_line(center,center+Vector2.UP.rotated(f)*42.,tint,1.8,true)
			scope.draw_circle(center+Vector2.UP.rotated(f)*42.,4.,UiTheme.TEXT)
		scope.draw_circle(center,15.,tint)
		scope.draw_circle(center,8.,UiTheme.NAVY))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation",10)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	var target := "DESTINÉE" if index else "ATLANTIS"
	add_label(info,"SGC   /   %s   ·   %d CHEVRONS" % [target,8+index],24,tint,UiTheme.font_stencil())
	add_label(info,data.unlocks,19,UiTheme.TEXT)
	var price: int = w.deep.COST[index]
	var job_text := "Depuis l’Atlas [Tab], lancez l’expédition pour %d naquadah. La Porte du SGC doit être libre." % price
	if job.state=="done":
		job_text = "Liaison établie · " + str({"docks":"Docks","medicine":"Médecine","relay":"Relais","archive":"Matrice"}.get(job.choice,target))
	elif job.state!="ready":
		job_text = "Expédition en cours · consultez la liaison dans l’Atlas [Tab]."
	elif locked:
		job_text = "Liaison disponible dès l’âge %s  ·  %d naquadah" % [GameState.AGE_ROMAN[5+index],price]
	add_label(info,job_text,18,UiTheme.DIM if locked else UiTheme.GREEN)
	var choices := ["Docks · Réparation de la flotte en orbite contrôlée","Médecine · Soins hors combat près des bases"] if index==0 else ["Relais · Surveillance des Portes","Matrice · Production de naquadah"]
	for option: String in choices:
		add_label(info,option,17,UiTheme.YELLOW)

func _card(e: Dictionary) -> Control:
	var col: Color = {"done": UiTheme.GREEN, "ready": UiTheme.YELLOW, "busy": UiTheme.BLUE}.get(str(e["state"]), UiTheme.LINE)
	var pc: PanelContainer = PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.NAVY_LIGHT, col, 2 if str(e["state"]) != "locked" else 1, 3, 6))
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	pc.add_child(vb)
	var hb: HBoxContainer = HBoxContainer.new()
	vb.add_child(hb)
	var nm: Label = UiTheme.label(str(e["name"]), 19, UiTheme.TEXT if str(e["state"]) != "locked" else UiTheme.DIM, UiTheme.font_bold())
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb.add_child(nm)
	hb.add_child(UiTheme.label(str(KIND_NAMES[str(e["kind"])]), 12, col))
	var cost_t: String = DataDB.cost_text(e["cost"]) if not (e["cost"] as Dictionary).is_empty() else ""
	var note: String = str(e["note"]) + ("\nCoût · " + cost_t if cost_t != "" and str(e["state"]) != "done" else "")
	var nl: Label = UiTheme.label(note, 16, UiTheme.DIM)
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.custom_minimum_size = Vector2(350, 0)
	vb.add_child(nl)
	return pc
