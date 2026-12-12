class_name Objectives
extends PanelContainer
## Objectives / hints box at the top right: the next few things worth doing, worked out from the game state.
## Click the header to fold it.

var hud: Hud
var list: Label
var head: Button
var folded: bool = false
var _t: float = 0.0

## Up to `n` current objectives, most important first.
static func current(w: World, n: int = 4) -> Array:
	var out: Array = []
	if w == null:
		return out
	if w.tutorial != null:
		return w.tutorial.lines()
	if GalaxyCampaign.enabled():
		return _expedition(w).slice(0, n)
	var ab: String = "abydos"
	var age: int = GameState.age("tauri")
	# defence first
	for s: Dictionary in w.orbital.ships:
		if str(s["faction"]) == "goauld" and str(s["state"]) == "orbit" and str(s["loc"]) == "earth":
			out.append("A Ha'tak is over Earth: build Orbital Defense Batteries at Area 51 or bring the Prometheus home.")
			break
	if GameState.stage(ab) < GameState.STAGE_SCOUTED:
		out.append("Dial Abydos: select troops and press G at the Stargate (send a MALP first with V).")
	elif not GameState.flags.has("abydos_allied"):
		if not w.zones[ab].has_command("tauri"):
			out.append("Build a Forward Operating Base on Abydos near the gate.")
		else:
			out.append("Win over the Abydonians (they trade naquadah): drive Goa'uld raiders off Abydos, or Send Aid once you can speak with them.")
	# naquadah: Earth has none
	if GameState.stage(ab) >= GameState.STAGE_SCOUTED and w.count_buildings("tauri", "naq_mine") == 0:
		out.append("Earth has no naquadah: build a Naquadah Mine (Engineers, K) next to the crystals on another world, and guard it.")
	# Jaffa: take a Goa'uld world, then recruit
	if age >= 2 and not GameState.flags.has("jaffa_freed") and GameState.stage("tollan") >= GameState.STAGE_KNOWN and GameState.owner_of("tollan") == "goauld":
		out.append("Free the Jaffa: take %s from Apophis (destroy his garrison, then build a FOB there)." % str(DataDB.planets["tollan"]["name"]))
	elif GameState.flags.has("jaffa_freed") and w.count_buildings("tauri", "jaffa_camp") == 0:
		out.append("Jaffa will join you: build a Rebel Jaffa Camp on a liberated Jaffa world, and use Free Jaffa to talk wounded Jaffa into defecting.")
	# next age
	if age < GameState.max_age("tauri"):
		var todo: Array = []
		for r: Dictionary in GameState.next_age_reqs("tauri"):
			if not bool(r["done"]):
				todo.append(str(r["text"]) + (" (%s)" % str(r["progress"]) if str(r["progress"]) != "" else ""))
		if todo.is_empty():
			out.append("Advance to Age %s: open the age panel (Age button, top left)." % GameState.AGE_ROMAN[age + 1])
		else:
			out.append("To reach Age %s: %s." % [GameState.AGE_ROMAN[age + 1], "; ".join(PackedStringArray(todo))])
	# artifacts
	for a: Artifact in w.artifacts:
		if is_instance_valid(a) and a.alive and a.carrier != null and is_instance_valid(a.carrier) and a.carrier.faction == "tauri":
			out.append("Carry the %s home through the Stargate to the Research Lab." % a.display_name())
			break
	# Area 51
	if age >= 3 and w.area51_open() and w.count_buildings("tauri", "research_complex") == 0:
		out.append("Area 51 is open: press F1 twice to visit and build the Research Complex.")
	# win condition
	if GameState.stage("chulak") < GameState.STAGE_KNOWN:
		out.append("Find Chulak: research the Goa'uld dialing logs at the Research Lab.")
	else:
		out.append("Destroy the Palace of Apophis on Chulak.")
	# economy nudges
	var idle: int = 0
	for z: PlanetZone in w.zone_list:
		for u: Unit in z.units:
			if u.alive and u.faction == "tauri" and u.worker and u.state == Unit.S.IDLE and u.gather_node == null and u.build_target == null and u.staff_at == null:
				idle += 1
	if idle >= 2:
		out.insert(mini(1, out.size()), "%d Engineers are idle: press Period to cycle through them." % idle)
	return out.slice(0, n)

static func _expedition(w: World) -> Array:
	match GalaxyCampaign.prologue_stage():
		"watch": return ["Garde de nuit. Surveillez la Porte."]
		"opening": return ["Activation imprévue. Écartez vos troupes du sas."]
		"defend": return ["Sékhem est invulnérable. Sélectionnez vos soldats puis faites un clic droit sur les trois Jaffas."]
		"escape": return ["L’escorte est vaincue. Sékhem s’enfuit par la Porte."]
	var stage: int = GameState.stage("abydos")
	var here: String = w.active_zone.id if w.active_zone != null else "earth"
	if stage < GameState.STAGE_SCOUTED and here == "earth":
		return ["Ouvrez l’Atlas [Tab], sélectionnez Abydos et envoyez une sonde MALP."]
	if stage < GameState.STAGE_EXPLORED and here in ["earth", "abydos"]:
		return ["Au SGC, sélectionnez des ingénieurs et des soldats, puis utilisez le clic droit sur la Porte pour partir vers Abydos."]

	var abydos: PlanetZone = w.zones["abydos"]
	var opening: bool = here in ["earth", "abydos"] and GameState.age("tauri") == 1
	var out: Array = []
	var lead: Dictionary = GalaxyCampaign.world_lead(w, here)
	var dossier: Dictionary = w.accord(here)
	if opening:
		if not abydos.has_command("tauri"):
			out.append("Sur Abydos, placez un avant-poste [B puis F] au sud-ouest de la Porte, près des balises.")
		else:
			var mine: String = _mine_hint(abydos)
			if not mine.is_empty():
				out.append(mine)
		out.append(_age_two_hint(w))
		# The age cue already names the Cartouche and its route while no sample is delivered.
		if here == "abydos" and not GameState.has_accord("abydos"):
			out.append("Parlez à Nagada à l’est. Le dossier d’Abydos dans l’Atlas indique les conditions de l’accord.")
	else:
		if lead.has("target"):
			out.append("%s. Consultez ce monde dans l’Atlas [Tab]." % str(lead["title"]))
		if str(dossier.get("status", "")) in ["pending", "available"]:
			out.append("%s. Voir les conditions dans l’Atlas [Tab]." % str(dossier["name"]))
		if GameState.flags.has("jaffa_freed") and w.count_buildings("tauri", "jaffa_camp") == 0:
			out.append("Sur un monde jaffa libéré, construisez un camp rebelle [B puis J] pour recruter des alliés.")
	if w.echoes.stage in [1,2,3,4,5] and w.echoes.destination()==here:
		out.insert(mini(1,out.size()),"Signal · %s [Tab]" % w.echoes.lead(here).title)
	if w.living():
		var operation:=w.operations.hint(here)
		if operation!="": out.push_front(operation)
	if w.living() and w.relief.pending(here):
		var call: Dictionary = w.relief.dossier(here)
		out.insert(mini(out.size(),1),"Appel civil · %s [Tab]" % call.title)
	if w.living() and GameState.age("tauri")>=5 and not GameState.flags.has("destiny_link"):
		if not GameState.flags.has("atlantis_link"):
			out.push_front("Atlas [Tab] · Expédition Atlantis")
		elif GameState.age("tauri")==6:
			out.push_front("Atlas [Tab] · Signal du Destinée")
	if GameState.flags.has("network_secured"):
		out.append("Réseau sécurisé · Les expéditions continuent.")
	elif GalaxyCampaign.held_seconds() > 0:
		out.push_front("Maintenez le réseau pendant %d s." % maxi(0, GalaxyCampaign.HOLD_TIME - GalaxyCampaign.held_seconds()))
	var secure: Array[String] = GalaxyCampaign.secure_worlds(w)
	var freed: String = "Oui" if GalaxyCampaign.has_liberated_world(secure) else "À libérer"
	var partner: String = "Actif" if GalaxyCampaign.has_partner() else "À conclure"
	out.append("Mondes sécurisés %d/%d · Monde libéré %s · Accord %s" % [secure.size(), GalaxyCampaign.REQUIRED_WORLDS, freed, partner])
	if not opening and GameState.age("tauri") < GameState.max_age("tauri"):
		out.append("Le bouton Âge affiche les conditions de la prochaine avancée.")
	return out

static func _mine_hint(zone: PlanetZone) -> String:
	var site_exists: bool = false
	for b: Building in zone.buildings:
		if not b.alive or b.faction != "tauri" or b.type_id != "naq_mine":
			continue
		site_exists = true
		if b.built:
			if not b.staff.is_empty():
				return ""
			return "Affectez un ingénieur à la mine finie avec un clic droit."
	if site_exists:
		return "Terminez la mine, puis affectez-y un ingénieur par clic droit."
	return "Construisez une mine de naquadah [B puis K] près des cristaux."

static func _age_two_hint(w: World) -> String:
	if GameState.artifact_types_delivered() == 0:
		var earth: PlanetZone = w.zones["earth"]
		if w.find_delivery_building(earth.gate_pos) == null:
			return "Âge II · Au SGC, finissez un laboratoire [B puis L] pour réceptionner le premier artefact."
		return "Âge II · Clic droit sur le relevé dans les ruines d’Abydos, à l’ouest. Le porteur le ramène au SGC."
	if GameState.flags.has("aging_tauri"):
		return "Le SGC prépare le passage à l’âge II."
	if not GameState.age_locked("tauri", false).is_empty():
		return "Âge II · Terminez un avant-poste hors Terre."
	if GameState.age_locked("tauri").is_empty():
		return "Cliquez sur Âge, puis sur Passer à l’âge II."
	var cost: Dictionary = GameState.research_cost("tauri", GameState.age_def("tauri", 2)["cost"])
	return "Âge II · Réservez %d naquadah pour l’avancée." % int(cost.get("naquadah", 0))

func setup(h: Hud) -> void:
	hud = h
	add_theme_stylebox_override("panel", UiTheme.box(UiTheme.NAVY, UiTheme.LINE, 1, 3, 8))
	custom_minimum_size = Vector2(400, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	add_child(vb)
	head = Button.new()
	head.flat = true
	head.focus_mode = Control.FOCUS_NONE
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_theme_font_override("font", UiTheme.font_bold())
	head.add_theme_font_size_override("font_size", 17)
	head.add_theme_color_override("font_color", UiTheme.YELLOW)
	head.pressed.connect(func() -> void:
		folded = not folded
		_refresh())
	vb.add_child(head)
	list = UiTheme.label("", 15)
	list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.custom_minimum_size = Vector2(384, 0)
	vb.add_child(list)
	_refresh()

func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 1.0
		_refresh()

func _refresh() -> void:
	var title: String = "EXPÉDITION GALACTIQUE" if GalaxyCampaign.enabled() else "OBJECTIFS"
	head.text = title + ("  [+]" if folded else "  [−]")
	list.visible = not folded
	if folded:
		size = Vector2.ZERO
		reset_size()
		return
	var lines: PackedStringArray = []
	for o: String in current(hud.world):
		lines.append("-  " + o)
	list.text = "\n".join(lines)
	reset_size()
