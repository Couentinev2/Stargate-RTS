class_name PlayerController
extends Node
const French := preload("res://scripts/ui/french.gd")
## Mouse / keyboard control: selection, contextual orders, building placement, control groups, command card contents.

const Orion := preload("res://scripts/campaign/orion.gd")
const FACTION: String = "tauri"
const FOOTPRINT_SHADER: Shader = preload("res://shaders/build_footprint.gdshader")
const SITE_CLEAR: Color = Color("#66ead2")
const SITE_BLOCKED: Color = Color("#ff7767")

const BUILD_MENU: Array = ["fob", "quarters", "supply_depot", "naq_mine", "barracks", "armory", "research_lab", "jaffa_camp", "mg_nest", "plasma_turret", "requisitions", "fabrication", "infirmary", "naq_generator", "research_complex", "hangar", "shipyard", "odb"]
var world: World
var cam: RtsCamera
var selection: Array = []
var selected_gate: bool = false
var groups: Dictionary = {}
var mode: String = "normal"        # normal | patrol | attack_move | place | bombard | ring_down | ring_up
var sel_ship: Dictionary = {}      # the selected capital ship (orbital layer), or empty
var target_ring: Node3D = null
var menu: String = ""              # "" | "build"
var place_type: String = ""
var place_rot: int = 0
var ghost: Node3D = null
var ghost_pad: MeshInstance3D = null
var ghost_range: Node3D = null
var ghost_ok: bool = false
var place_issue: String = ""
var _ghost_cell: Vector2i
var _ghost_size: Vector2i
var drag_start: Vector2 = Vector2.ZERO
var dragging: bool = false
var drag_rect: Rect2 = Rect2()
var hover: Node3D = null
var _last_click_t: int = 0
var _last_click_type: String = ""
var _last_group: int = -1
var _lmb_down: bool = false
var _last_group_t: int = 0
var _idle_i: int = 0
var marker: MeshInstance3D
var _marker_t: float = 0.0
var formation: int = Formation.Shape.GROUP
var _slot_markers: MultiMeshInstance3D
var ui_block: bool = false         # true while a modal dialog is open
var qa_mouse: bool = false         # QA: use the last simulated mouse event instead of the OS cursor
var _mouse: Vector2 = Vector2.ZERO

func mouse_pos() -> Vector2:
	return _mouse if qa_mouse else get_viewport().get_mouse_position()

func setup(w: World) -> void:
	world = w
	cam = w.cam
	process_mode = Node.PROCESS_MODE_ALWAYS
	marker = MeshInstance3D.new()
	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(2.2, 2.2)
	qm.orientation = PlaneMesh.FACE_Y
	marker.mesh = qm
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = load("res://shaders/select_ring.gdshader")
	sm.set_shader_parameter("color", Color(0.5, 1.0, 0.6))
	marker.material_override = sm
	marker.visible = false
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(marker)
	EventBus.active_zone_changed.connect(_on_zone_changed)

func zone() -> PlanetZone:
	return world.active_zone

# ------------------------------------------------------------------ context action cursor

var _act_layer: CanvasLayer
var _act_icon: TextureRect
var _act_label: Label
var _act_frame: int = 0
## The action a right-click would give right now: {"icon", "text"} or {} (QA reads it).
var hover_action: Dictionary = {}

func _ensure_action_cursor() -> void:
	if _act_layer != null:
		return
	_act_layer = CanvasLayer.new()
	_act_layer.layer = 90
	add_child(_act_layer)
	var bg: PanelContainer = PanelContainer.new()
	bg.name = "ActionBadge"
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_theme_stylebox_override("panel", UiTheme.box(Color(0.05, 0.07, 0.1, 0.82), UiTheme.YELLOW, 1, 4, 4))
	_act_layer.add_child(bg)
	var hb: HBoxContainer = HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 5)
	bg.add_child(hb)
	_act_icon = TextureRect.new()
	_act_icon.custom_minimum_size = Vector2(26, 26)
	_act_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_act_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_act_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(_act_icon)
	_act_label = Label.new()
	_act_label.add_theme_font_size_override("font_size", 15)
	_act_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.8))
	_act_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(_act_label)
	bg.visible = false

## What a right-click on the thing under the cursor would do for the current selection (mirrors _context_order).
func action_at(screen: Vector2) -> Dictionary:
	if mode != "normal" or selection.is_empty():
		return {}
	var t: Node3D = pick(screen)
	var us: Array = own_units()
	if us.is_empty():
		var b: Building = command_building()
		if b != null and b.faction == FACTION and b.def.has("trains") and b.built:
			if t is ResourceNode:
				return {"icon": _res_icon(t as ResourceNode), "text": "Ralliement · Récolte"}
			return {"icon": "rally", "text": "Définir le ralliement"}
		return {}
	if _freight_hit(screen):
		return {"icon":"naquadah","text":"Intercepter le convoi goa’uld  [U]"}
	var workers: bool = us.any(func(u: Unit) -> bool: return u.worker)
	if t is Stargate:
		return {"icon": "dial", "text": "Traverser la Porte"}
	if t is Artifact:
		var art: Artifact = t
		if art.wreck and us.any(func(u: Unit) -> bool: return u.can_carry()):
			return {"icon": "artifact", "text": "Récupérer l’épave"}
		if not art.wreck and art.carrier == null and us.any(func(u: Unit) -> bool: return u.can_carry() and u.carrying == null):
			return {"icon": "artifact", "text": "Ramasser"}
	if t is ResourceNode and workers and Unit.can_gather(t, zone()):
		return {"icon": _res_icon(t as ResourceNode), "text": "Gather %s" % (t as ResourceNode).kind}
	if t is Building:
		var b2: Building = t
		if b2.faction == FACTION or b2.dropoff_allied:
			if b2.def.get("research", false) and b2.faction == FACTION and us.any(func(u: Unit) -> bool: return u.carrying != null):
				return {"icon": "lab", "text": "Livrer l’artefact"}
			if workers and b2.faction == FACTION:
				if not b2.built:
					return {"icon": "build", "text": "Construire"}
				if b2.hp < b2.max_hp:
					return {"icon": "repair", "text": "Réparer"}
				if b2.staff_slots() > 0:
					return {"icon": "worker", "text": "Affecter ici"}
		elif b2.faction != "neutral" and b2.attackable:
			return {"icon": "attack", "text": "Attaquer"}
	if t is Unit and (t as Unit).faction != FACTION and (t as Unit).faction != "neutral":
		return {"icon": "attack", "text": "Attaquer"}
	if t==null and world.digs!=null and us.any(func(u: Unit) -> bool: return DigSites.study_rate(u)>0) and not world.digs.site_at(zone(),cam.ground_at(screen)).is_empty():
		return {"icon": "lab", "text": "Étudier les ruines"}
	return {}

static func _res_icon(r: ResourceNode) -> String:
	match r.kind:
		"naquadah": return "naquadah"
		"supplies": return "supplies"
		_: return "materials"

func _update_action_cursor() -> void:
	_ensure_action_cursor()
	var bg: Control = _act_icon.get_parent().get_parent()
	if world.paused or GameState.over or ui_block or cam.in_cinematic() or dragging:
		bg.visible = false
		hover_action = {}
		return
	var mp: Vector2 = mouse_pos()
	# picking walks every unit: refresh every 3rd frame, follow the mouse every frame
	_act_frame += 1
	if _act_frame % 3 == 0:
		hover_action = action_at(mp)
		if not hover_action.is_empty():
			_act_icon.texture = Kit.icon(str(hover_action["icon"]))
			_act_label.text = French.term(str(hover_action["text"]))
	bg.visible = not hover_action.is_empty() and not (get_viewport().gui_get_hovered_control() != null)
	bg.position = mp + Vector2(18, 14)
	bg.reset_size()

func _on_zone_changed(_id: String) -> void:
	cancel_mode()
	# keep only what is on the new planet selected
	var keep: Array = []
	for e: Entity in selection:
		if is_instance_valid(e) and e.alive and e.zone == world.active_zone:
			keep.append(e)
		elif is_instance_valid(e):
			e.set_selected(false)
	selection = keep
	selected_gate = false
	EventBus.selection_changed.emit()

# ------------------------------------------------------------------ selection

func _prune() -> void:
	var changed: bool = false
	var i: int = selection.size() - 1
	while i >= 0:
		var e: Entity = selection[i]
		if not is_instance_valid(e) or not e.alive or e.zone != world.active_zone or (e is Unit and (e as Unit).in_transit):
			if is_instance_valid(e):
				e.set_selected(false)
			selection.remove_at(i)
			changed = true
		i -= 1
	if changed:
		EventBus.selection_changed.emit()

func clear_selection() -> void:
	for e: Entity in selection:
		if is_instance_valid(e):
			e.set_selected(false)
	selection.clear()
	selected_gate = false
	sel_ship = {}
	menu = ""

## Every combat unit of ours on this planet (not Engineers, MALPs or units in transit). Ctrl+A, or the ARMY button.
func select_army(add: bool = false) -> void:
	var army: Array = []
	for u: Unit in zone().units:
		if u.alive and u.faction == FACTION and not u.worker and not u.probe and not u.in_transit:
			army.append(u)
	select(army, add)
	Audio.play_ui("click", 0.5)

## Store the current selection as control group n (Ctrl+number, or the group bar).
func set_group(n: int) -> void:
	var units: Array = []
	for e: Entity in selection:
		if is_instance_valid(e) and e.alive:
			units.append(e)
	if units.is_empty():
		groups.erase(n)
		return
	groups[n] = units
	EventBus.alert.emit("Groupe %d · %d unités sélectionnées" % [n, units.size()], "info", "", Vector3.ZERO)
	EventBus.selection_changed.emit()

## First free group number (1-9, then 0), or -1 when all ten are in use.
func free_group() -> int:
	for n: int in [1, 2, 3, 4, 5, 6, 7, 8, 9, 0]:
		if group_alive(n).is_empty():
			return n
	return -1

func group_alive(n: int) -> Array:
	var alive: Array = []
	for e: Variant in groups.get(n, []):
		if is_instance_valid(e) and (e as Entity).alive:
			alive.append(e)
	return alive

## Recall group n: select its members on this planet; a second press within 0.4 s (or a group elsewhere) moves the camera to it.
func select_group(n: int, add: bool = false) -> void:
	var alive: Array = group_alive(n)
	if alive.is_empty():
		groups.erase(n)
		return
	groups[n] = alive
	var now: int = Time.get_ticks_msec()
	var first: Entity = alive[0]
	var here_n: int = 0
	for e0: Entity in alive:
		if e0.zone == world.active_zone:
			here_n += 1
	if (_last_group == n and now - _last_group_t < 400) or here_n == 0:
		var lead: Entity = first
		for e1: Entity in alive:
			if e1.zone == world.active_zone:
				lead = e1
				break
		world.jump_to(lead.zone.id, lead.position)
	_last_group = n
	_last_group_t = now
	var here: Array = []
	for e: Entity in alive:
		if e.zone == world.active_zone and not (e is Unit and (e as Unit).in_transit):
			here.append(e)
	select(here, add)

func select(list: Array, add: bool = false) -> void:
	if not add:
		clear_selection()
	for e: Entity in list:
		if not selection.has(e):
			selection.append(e)
			e.set_selected(true)
	menu = ""
	selected_gate = false
	sel_ship = {}
	EventBus.selection_changed.emit()

## Select one of our capital ships and look at the planet it orbits.
func select_ship(s: Dictionary) -> void:
	clear_selection()
	cancel_mode()
	sel_ship = s
	if str(s["state"]) == "orbit":
		var zid: String = world.orbital.orbit_zone_id(str(s["loc"]))
		if world.active_zone.id != zid:
			world.jump_to(zid, Vector3.ZERO)
	EventBus.selection_changed.emit()
	Audio.play_ui("click", 0.5)

func ship_here(s: Dictionary) -> bool:
	return not s.is_empty() and world.orbital.ships.has(s) and str(s["state"]) == "orbit" and world.active_zone.id != "earth" and Orbital.orbit_of(world.active_zone.id) == str(s["loc"])

func own_units() -> Array:
	var out: Array = []
	for e: Entity in selection:
		if e is Unit and e.faction == FACTION:
			out.append(e)
	return out

func own_workers() -> Array:
	var out: Array = []
	for e: Entity in selection:
		if e is Unit and e.faction == FACTION and (e as Unit).worker:
			out.append(e)
	return out

func single_building() -> Building:
	if selection.size() == 1 and selection[0] is Building:
		return selection[0]
	return null

## Several of our own buildings of one type (double-click selects them): returned in selection order.
func building_group() -> Array:
	if selection.is_empty() or not (selection[0] is Building):
		return []
	var t: String = (selection[0] as Building).type_id
	for e: Entity in selection:
		if not (e is Building) or e.type_id != t or e.faction != FACTION:
			return []
	return selection.duplicate()

## The building whose commands the panel shows: the single selection, or the first of a same-type group.
func command_building() -> Building:
	var b: Building = single_building()
	if b != null:
		return b
	var grp: Array = building_group()
	return grp[0] if not grp.is_empty() else null

## Train one unit across the selected buildings of a type: it goes to the built one with the shortest queue.
## Returns "" or the last refusal when none could take it.
func train_in_group(id: String) -> String:
	var grp: Array = building_group()
	if grp.is_empty():
		var b: Building = single_building()
		return b.queue_unit(id) if b != null else "Nothing selected"
	var cands: Array = grp.filter(func(x: Building) -> bool: return x.alive and x.built)
	cands.sort_custom(func(a1: Building, b1: Building) -> bool: return a1.queue_len() < b1.queue_len())
	var err: String = "Nothing selected"
	for bb: Building in cands:
		err = bb.queue_unit(id)
		if err == "":
			return ""
	return err

## What is under the cursor: a unit, building, resource node, or the gate (returned as the Stargate node).
func pick(screen: Vector2) -> Node3D:
	var z: PlanetZone = zone()
	var best: Node3D = null
	var best_d: float = 1e9
	for u: Unit in z.units:
		if not u.alive or not u.visible or cam.is_behind(u.position):
			continue
		var sp: Vector2 = cam.to_screen(u.position + Vector3(0, 1.2, 0))
		var edge: Vector2 = cam.to_screen(u.position + Vector3(0, 1.2, 0) + cam.camera.global_transform.basis.x * (u.radius + 0.5))
		var pr: float = maxf(16.0, sp.distance_to(edge) * 1.3)
		var d: float = sp.distance_to(screen)
		if d < pr and d < best_d:
			best_d = d
			best = u
	if best != null:
		return best
	var g: Vector3 = cam.ground_at(screen)
	for a: Artifact in z.artifacts:
		if a.alive and a.carrier == null and a.visible and z.is_explored_at(a.position):
			var asp: Vector2 = cam.to_screen(a.position + Vector3(0, 0.9, 0))
			if asp.distance_to(screen) < 26.0 or Vector2(g.x - a.position.x, g.z - a.position.z).length() < a.radius + 1.2:
				return a
	for b: Building in z.buildings:
		if not b.alive or not b.visible:
			continue
		var hw: float = float(b.size.x)
		var hd: float = float(b.size.y)
		if absf(g.x - b.position.x) <= hw and absf(g.z - b.position.z) <= hd:
			return b
	# the gate: click on the ring or plinth
	if z.gate == null:
		return _pick_resource(z, g)
	var gc: Vector2 = cam.to_screen(z.gate_pos + Vector3(0, Stargate.CENTER_Y, 0))
	var ge: Vector2 = cam.to_screen(z.gate_pos + Vector3(Stargate.R_OUT, Stargate.CENTER_Y, 0))
	if screen.distance_to(gc) < maxf(20.0, gc.distance_to(ge) * 1.05) or g.distance_to(z.gate_pos) < 4.0:
		return z.gate
	return _pick_resource(z, g)

func _pick_resource(z: PlanetZone, g: Vector3) -> Node3D:
	for r: ResourceNode in z.resources:
		if r.alive and Vector2(g.x - r.position.x, g.z - r.position.z).length() <= r.radius + 0.7 and z.is_explored_at(r.position):
			return r
	return null

# ------------------------------------------------------------------ input

func _unhandled_input(ev: InputEvent) -> void:
	if world.paused or GameState.over or ui_block or cam.in_cinematic():
		return
	if ev is InputEventMouseButton:
		_mouse = (ev as InputEventMouseButton).position
		_mouse_button(ev)
	elif ev is InputEventMouseMotion:
		_mouse = (ev as InputEventMouseMotion).position
		if (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or ((ev as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0) and mode == "normal":
			var mm: InputEventMouseMotion = ev
			if not dragging and mm.position.distance_to(drag_start) > 8.0:
				dragging = true
			if dragging:
				drag_rect = Rect2(drag_start, mm.position - drag_start).abs()
	elif ev is InputEventKey:
		var ke: InputEventKey = ev
		if ke.pressed and not ke.echo:
			_key(ke)

func _mouse_button(mb: InputEventMouseButton) -> void:
	var shift: bool = mb.shift_pressed
	if mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			if mode == "place":
				_confirm_place(shift)
				return
			if mode == "bombard" or mode == "ring_down" or mode == "ring_up":
				_ship_target(cam.ground_at(mb.position))
				return
			if mode == "patrol":
				_patrol(cam.ground_at(mb.position),shift)
				return
			if mode == "attack_move":
				var g: Vector3 = cam.ground_at(mb.position)
				var t: Node3D = pick(mb.position)
				if t is Entity and (t as Entity).faction != FACTION and (t as Entity).faction != "neutral":
					_order_attack(t, shift)
				else:
					_order_move(g, shift, true)
				if not shift:
					mode = "normal"
				return
			drag_start = mb.position
			dragging = false
			_lmb_down = true
		else:
			# a release whose press went to the UI is not a click on the world
			if not _lmb_down:
				return
			_lmb_down = false
			if mode != "normal":
				return
			if dragging:
				dragging = false
				_box_select(drag_rect, shift)
				drag_rect = Rect2()
			else:
				_click_select(mb.position, shift)
	elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
		if mode != "normal":
			cancel_mode()
			return
		_context_order(mb.position, shift)

func _click_select(pos: Vector2, shift: bool) -> void:
	var t: Node3D = pick(pos)
	if not shift and not (t is Unit or t is Building) and world.hud!=null and world.hud.contact!=null:
		if world.hud.contact.try_click(pos): return
	var now: int = Time.get_ticks_msec()
	if t is Stargate:
		clear_selection()
		selected_gate = true
		EventBus.selection_changed.emit()
		Audio.play_ui("click", 0.5)
		return
	if t is Entity:
		var e: Entity = t
		var dbl: bool = now - _last_click_t < 350 and _last_click_type == e.type_id
		_last_click_t = now
		_last_click_type = e.type_id
		if e is Unit and e.faction == FACTION and (e as Unit).team > 0 and Input.is_key_pressed(KEY_ALT):
			# Alt+click: the soldier's whole team on this planet
			var mates: Array = []
			for u0: Unit in zone().units:
				if u0.alive and u0.faction == FACTION and u0.team == (e as Unit).team:
					mates.append(u0)
			select(mates, shift)
		elif dbl and e is Unit and e.faction == FACTION:
			var same: Array = []
			for u: Unit in zone().units:
				if u.alive and u.faction == FACTION and u.type_id == e.type_id and cam.is_on_screen(u.position):
					same.append(u)
			select(same, shift)
		elif dbl and e is Building and e.faction == FACTION:
			# like units: every building of that type on screen
			var same_b: Array = []
			for bb: Building in zone().buildings:
				if bb.alive and bb.faction == FACTION and bb.type_id == e.type_id and cam.is_on_screen(bb.position):
					same_b.append(bb)
			if not same_b.has(e):
				same_b.push_front(e)
			else:
				same_b.erase(e)
				same_b.push_front(e)
			select(same_b, shift)
		elif shift and e.faction == FACTION and e is Unit and (selection.is_empty() or selection[0] is Unit):
			if selection.has(e):
				selection.erase(e)
				e.set_selected(false)
				EventBus.selection_changed.emit()
			else:
				select([e], true)
		else:
			select([e])
		Audio.play_ui("click", 0.5)
	else:
		if not shift:
			clear_selection()
			EventBus.selection_changed.emit()

func _box_select(rect: Rect2, shift: bool) -> void:
	var found: Array = []
	var soldiers: Array = []
	for u: Unit in zone().units:
		if u.alive and u.faction == FACTION and not cam.is_behind(u.position):
			if rect.has_point(cam.to_screen(u.position + Vector3(0, 1.0, 0))):
				found.append(u)
				if not u.worker and not u.probe:
					soldiers.append(u)
	if found.is_empty():
		return
	# a box takes everyone in it: soldiers, Jaffa and scientists move out together as one team.
	# Only probes (MALP) are left out of a mixed box.
	var people: Array = found.filter(func(u: Unit) -> bool: return not u.probe)
	if not people.is_empty() and people.size() != found.size() and not shift:
		found = people
	select(found, shift)

func _key(ke: InputEventKey) -> void:
	var k: int = ke.keycode
	if k == KEY_ESCAPE:
		if mode != "normal" or menu != "":
			cancel_mode()
			menu = ""
			get_viewport().set_input_as_handled()
		elif not selection.is_empty() or selected_gate:
			clear_selection()
			EventBus.selection_changed.emit()
			get_viewport().set_input_as_handled()
		return
	if k == KEY_F and ke.ctrl_pressed:
		cam.toggle_follow(selection[0] if not selection.is_empty() and selection[0] is Unit else null)
		EventBus.alert.emit("Suivi de caméra " + ("activé" if cam.follow != null else "désactivé"), "info", "", Vector3.ZERO)
		get_viewport().set_input_as_handled()
		return
	if k == KEY_A and ke.ctrl_pressed:
		select_army(ke.shift_pressed)
		get_viewport().set_input_as_handled()
		return
	if k >= KEY_0 and k <= KEY_9:
		var n: int = k - KEY_0
		if ke.ctrl_pressed:
			set_group(n)
		else:
			select_group(n, ke.shift_pressed)
		return
	if k >= KEY_F1 and k <= KEY_F5:
		var id: String = str(DataDB.planet_order[k - KEY_F1])
		# F1 twice toggles between the SGC and Area 51
		if id == "earth" and world.area51_open() and world.active_zone.id == "earth":
			id = "area51"
		world.jump_to(id, Vector3.ZERO)
		return
	match k:
		KEY_SPACE:
			if world.last_alert_zone != "":
				world.jump_to(world.last_alert_zone, world.last_alert_pos)
			return
		KEY_PERIOD:
			_cycle_idle_worker()
			return
		KEY_DELETE:
			for e: Entity in selection.duplicate():
				if e.faction == FACTION and e.type_id != "sgc_command" and not e.def.get("hero",false):
					e.die(null)
			return
		KEY_R:
			if mode == "place":
				place_rot = (place_rot + 1) % 4
				return
	# command-card hotkeys
	var ks: String = OS.get_keycode_string(k)
	for c: Dictionary in get_commands():
		if str(c.get("hotkey", "")) == ks and bool(c.get("enabled", true)):
			(c["fn"] as Callable).call()
			Audio.play_ui("click", 0.5)
			get_viewport().set_input_as_handled()
			return

func _cycle_idle_worker() -> void:
	var idle: Array = []
	for u: Unit in world.all_units(FACTION):
		if u.worker and u.is_idle() and not u.in_transit:
			idle.append(u)
	if idle.is_empty():
		EventBus.alert.emit("Aucun ingénieur inoccupé", "info", "", Vector3.ZERO)
		return
	_idle_i = (_idle_i + 1) % idle.size()
	var u2: Unit = idle[_idle_i]
	world.jump_to(u2.zone.id, u2.position)
	select([u2])

func idle_worker_count() -> int:
	var n: int = 0
	for u: Unit in world.all_units(FACTION):
		if u.worker and u.is_idle() and not u.in_transit:
			n += 1
	return n

func cancel_mode() -> void:
	mode = "normal"
	if target_ring != null and is_instance_valid(target_ring):
		target_ring.visible = false
	place_type = ""
	place_issue = ""
	if ghost != null:
		ghost.queue_free()
		ghost = null
		ghost_pad = null
	if ghost_range != null:
		ghost_range.queue_free()
		ghost_range = null

# ------------------------------------------------------------------ orders

func _ping(p: Vector3, color: Color) -> void:
	if _slot_markers != null:
		_slot_markers.visible = false
	marker.global_position = zone().global_position + zone().snap(p) + Vector3(0, 0.2, 0)
	(marker.material_override as ShaderMaterial).set_shader_parameter("color", color)
	marker.visible = true
	_marker_t = 0.6

## Show only the next step of each upgrade chain (Tier II before III, armour I before II...).
func _upgrade_shown(id: String) -> bool:
	var d: Dictionary = DataDB.upgrades[id]
	var req: String = str(d.get("requires", ""))
	if req != "" and not GameState.has_upgrade(FACTION, req):
		return false
	if GameState.has_upgrade(FACTION, id):
		for k: String in DataDB.upgrades:
			if str(DataDB.upgrades[k].get("requires", "")) == id:
				return false
	return true

func cycle_formation() -> void:
	formation = (formation + 1) % Formation.LABELS.size()
	EventBus.alert.emit("Formation · %s au prochain déplacement" % Formation.LABELS[formation],"info","",Vector3.ZERO)
	EventBus.selection_changed.emit()

func _show_slots(dests: Array) -> void:
	if dests.size()<2 or world.headless:
		return
	if _slot_markers==null:
		_slot_markers = MultiMeshInstance3D.new()
		_slot_markers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_slot_markers.material_override = marker.material_override
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = marker.mesh
		_slot_markers.multimesh = batch
		world.add_child(_slot_markers)
	var instances := _slot_markers.multimesh
	if instances.instance_count < dests.size():
		instances.instance_count = maxi(32,dests.size())
	instances.visible_instance_count = dests.size()
	_slot_markers.global_position = zone().global_position
	for i in dests.size():
		var p := zone().snap(dests[i])+Vector3.UP*.23
		instances.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.48),p))
	_slot_markers.visible = true

func _order_move(p: Vector3, queue: bool, amove: bool, fwd: Vector3 = Vector3.ZERO) -> void:
	var us: Array = own_units()
	if us.is_empty():
		return
	var plan: Dictionary = Formation.plan(us, p, fwd, formation)
	var i: int = 0
	for u: Unit in us:
		var dest: Vector3 = zone().clamp_pos(plan["dests"][i], 3.0)
		u.give({"type": "move", "pos": dest, "amove": amove, "face": plan["face"], "gspd": plan["speed"] if us.size() > 1 else 0.0, "gpos": p}, queue)
		i += 1
	_ping(p, Color(1.0, 0.45, 0.2) if amove else Color(0.5, 1.0, 0.6))
	_show_slots(plan.dests)
	Audio.play_ui("order", 0.4)

func _order_attack(t: Entity, queue: bool) -> void:
	for u: Unit in own_units():
		u.order_attack(t, queue)
	_ping(t.position, Color(1.0, 0.2, 0.15))
	Audio.play_ui("order", 0.4)

func _freight_hit(screen: Vector2) -> bool:
	if not world.living() or not world.freight.visible(zone().id): return false
	var p:=world.freight.target(zone().id)+Vector3.UP*1.35
	if cam.is_behind(p): return false
	var center:=cam.to_screen(p)
	var edge:=cam.to_screen(p+cam.camera.global_transform.basis.x*2.1)
	return center.distance_to(screen)<=maxf(16.,center.distance_to(edge))

func _intercept() -> void:
	var id:=zone().id
	var error:=world.freight.intercept(id,own_units())
	if error!="":
		EventBus.alert.emit(error,"error","",Vector3.ZERO)
		return
	_ping(world.freight.target(id),UiTheme.GOLD)
	Audio.play_ui("order",.45)

func _context_order(screen: Vector2, shift: bool) -> void:
	_prune()
	var z: PlanetZone = zone()
	var g: Vector3 = cam.ground_at(screen)
	var t: Node3D = pick(screen)
	var us: Array = own_units()
	if us.is_empty():
		# rally point for production buildings (every selected one of a group)
		var b: Building = command_building()
		if b != null and b.faction == FACTION and (b.def.has("trains")):
			var rb: Array = building_group() if single_building() == null else [b]
			for r: Building in rb:
				r.rally = g
				r.rally_set = true
				r.rally_gather = t if t is ResourceNode else null
			_ping(g, Color(0.3, 0.7, 1.0))
			Audio.play_ui("order", 0.4)
		return
	if _freight_hit(screen):
		_intercept()
		return
	if t is Stargate:
		var gate: Stargate = t
		if gate.state == Stargate.ST_OPEN_OUT and Stargate.DISTANT.has(gate.dest_id):
			EventBus.alert.emit("Cette liaison est réservée à l’expédition intergalactique.","info","",Vector3.ZERO)
			return
		if gate.state == Stargate.ST_OPEN_OUT:
			for u: Unit in us:
				u.order_gate(gate.dest_id, shift)
			_ping(z.gate_pos, Color(0.3, 0.7, 1.0))
			Audio.play_ui("order", 0.4)
		else:
			var units_snapshot: Array = us.duplicate()
			world.hud.open_dial_dialog("Destination de l’équipe (%d)" % us.size(), func(dest: String) -> void:
				for u: Unit in units_snapshot:
					if is_instance_valid(u) and u.alive and u.zone == z:
						u.order_gate(dest, shift)
				Audio.play_ui("order", 0.4), [] if shift else units_snapshot)
		return
	if t is Artifact:
		var art: Artifact = t
		if art.wreck:
			var sal: bool = false
			for u: Unit in us:
				if u.can_carry():
					u.order_salvage(art, shift)
					sal = true
			if sal:
				_ping(art.position, Color(1.0, 0.85, 0.3))
				Audio.play_ui("order", 0.4)
				return
		elif art.carrier == null:
			# the closest free infantryman picks it up, the rest escort
			var best_u: Unit = null
			var bd: float = 1e9
			for u: Unit in us:
				if u.can_carry() and u.carrying == null and u.flat_dist(art.position) < bd:
					bd = u.flat_dist(art.position)
					best_u = u
			if best_u != null:
				best_u.order_pickup(art, shift)
				var rest: Array = us.duplicate()
				rest.erase(best_u)
				if not rest.is_empty():
					var keep_sel: Array = selection.duplicate()
					selection = rest
					_order_move(art.position, shift, true)
					selection = keep_sel
				_ping(art.position, art.color())
				Audio.play_ui("order", 0.4)
				return
	if t is ResourceNode and Unit.can_gather(t, zone()):
		var any: bool = false
		for u: Unit in us:
			if u.worker:
				u.order_gather(t, shift)
				any = true
		if any:
			_ping(t.position, Color(1.0, 0.85, 0.3))
			Audio.play_ui("order", 0.4)
			return
	if t is Building:
		var b2: Building = t
		if b2.faction == FACTION or b2.dropoff_allied:
			var did: bool = false
			if b2.def.get("research", false) and b2.faction == FACTION:
				for u: Unit in us:
					if u.carrying != null:
						u.order_deliver(shift)
						did = true
			for u: Unit in us:
				if u.worker and u.carrying == null:
					if b2.faction == FACTION and (not b2.built or b2.hp < b2.max_hp):
						u.order_build(b2, shift)
						did = true
					elif false and b2.def.has("node") and b2.built:
						u.order_gather(b2, shift)
						did = true
					elif b2.faction == FACTION and b2.staff_slots() > 0 and b2.built:
						if u.staff_at == b2 or b2.add_staff(u):
							b2.remove_staff(u)
							u.order_staff(b2, shift)
							did = true
			if did:
				_ping(b2.position, Color(1.0, 0.85, 0.3))
				Audio.play_ui("order", 0.4)
				return
		elif b2.faction != "neutral" and b2.attackable:
			_order_attack(b2, shift)
			return
	if t is Unit and (t as Unit).faction != FACTION and (t as Unit).faction != "neutral":
		_order_attack(t, shift)
		return
	var site:=world.digs.site_at(z,g)
	if not site.is_empty() and us.any(func(u: Unit) -> bool: return DigSites.study_rate(u)>0):
		_send_to_dig(site,shift)
		return
	_order_move(g, shift, false)

func _patrol(dest: Vector3, queued:=false) -> void:
	mode="normal"
	var group:=own_units().filter(func(u: Unit) -> bool: return World.can_team(u) and not u.worker and u.carrying==null)
	if group.is_empty(): return
	var layout:=Formation.plan(group,dest,Vector3.ZERO,formation)
	for i in group.size():
		var u: Unit=group[i]
		u.order_patrol(layout.dests[i],queued)
	_ping(dest,UiTheme.BLUE)
	Audio.play_ui("order",.45)

func _send_to_dig(site: Dictionary, queued:=false) -> void:
	var place:=world.digs.approach(site)
	var us:=own_units()
	var formation_plan:=Formation.plan(us,place,Vector3.ZERO,formation)
	for i in us.size():
		var u: Unit=us[i]
		if DigSites.study_rate(u)>0:
			u.order_move(place,queued)
		else:
			u.order_move(zone().clamp_pos(formation_plan.dests[i],3.),queued,true)
	_ping(place,UiTheme.GOLD)
	Audio.play_ui("order",.45)

func _nearest_dig() -> void:
	for u: Unit in own_units():
		if DigSites.study_rate(u)==0: continue
		var site:=world.digs.nearest_study(zone(),u.position)
		if not site.is_empty():
			_send_to_dig(site)
		else:
			EventBus.alert.emit("Aucune ruine repérée à étudier ici. Explorez le terrain ou utilisez les glyphes de Nadir.","info","",Vector3.ZERO)
		return

func _ability(id: String) -> void:
	var reason:=world.orion.use(id)
	if not reason.is_empty():
		EventBus.alert.emit(reason,"error","",Vector3.ZERO)

func _specialists(out: Array, us: Array) -> void:
	if not GalaxyCampaign.enabled(): return
	for id: String in Orion.TEAM:
		if not us.has(world.orion.get_member(id)): continue
		if id=="sg_scholar" and zone().id in ["earth","area51"]: continue
		var i:=Orion.TEAM.find(id)
		var spec: Array=Orion.ABILITIES[i]
		var cd:=world.orion.cooldown(id)
		var tip: String=spec[3]+"\nRecharge · %d s"%int(spec[4])
		var command:=_cmd(id,Orion.NAMES[i]+" · "+spec[0],spec[1],spec[2],tip,_ability.bind(id),cd==0)
		command["specialist"]=i
		command["remaining"]=cd
		out.append(command)
	if zone().id not in ["earth","area51"] and us.any(func(u: Unit) -> bool: return DigSites.study_rate(u)>0):
		out.append(_cmd("study","Fouilles","ruins","Y","Rejoindre les ruines repérées les plus proches et démarrer les fouilles. Les autres unités sélectionnées escortent l’équipe.",_nearest_dig))

func set_stance(s: int) -> void:
	for u: Unit in own_units():
		u.stance = s

# ------------------------------------------------------------------ building placement

func begin_place(type: String) -> void:
	var bd: Dictionary = DataDB.buildings[type]
	if not GameState.can_afford(FACTION, bd["cost"]):
		EventBus.alert.emit("Ressources insuffisantes pour %s (%s)" % [str(bd["name"]), DataDB.cost_text(bd["cost"])], "error", "", Vector3.ZERO)
		Audio.play_ui("error")
		return
	cancel_mode()
	mode = "place"
	place_type = type
	place_rot = 0
	var size: Vector2i = Vector2i(int(bd["size"][0]), int(bd["size"][1]))
	ghost = Node3D.new()
	zone().fx_root.add_child(ghost)
	var v: Node3D = BuildingVisuals.build(type, FACTION, size)
	v.name = "V"
	ghost.add_child(v)
	Kit.no_shadow(v)
	for part: Node in v.find_children("*", "GeometryInstance3D", true, false):
		(part as GeometryInstance3D).transparency = 0.22
	ghost_pad = MeshInstance3D.new()
	ghost_pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = FOOTPRINT_SHADER
	ghost_pad.material_override = sm
	ghost.add_child(ghost_pad)
	_ghost_size = Vector2i.ZERO
	var z: PlanetZone = zone()
	if bd.has("near_gate") and z.gate != null:
		var ink: StandardMaterial3D = StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ink.albedo_color = Color(SITE_CLEAR, 0.48)
		var ring: Node3D = Orbital.ground_ring(float(bd["near_gate"]), ink)
		ghost_range = Node3D.new()
		z.fx_root.add_child(ghost_range)
		ghost_range.position = z.gate_pos
		ghost_range.add_child(ring)
		Orbital.fit_ring(ring, z, z.gate_pos)
	_update_ghost()

func _place_size() -> Vector2i:
	var bd: Dictionary = DataDB.buildings[place_type]
	var s: Vector2i = Vector2i(int(bd["size"][0]), int(bd["size"][1]))
	return Vector2i(s.y, s.x) if place_rot % 2 == 1 else s

func _update_ghost() -> void:
	if ghost == null:
		return
	var z: PlanetZone = zone()
	var g: Vector3 = cam.ground_at(mouse_pos())
	var c: Vector2i = z.cell_of(g)
	var sz: Vector2i = _place_size()
	var bd: Dictionary = DataDB.buildings[place_type]
	var err: String = z.can_place_sized(bd, c, FACTION, sz)
	if err == "" and not z.area_explored(c, sz):
		err = "Unexplored"
	ghost_ok = err == ""
	place_issue = err
	ghost.position = z.footprint_center(c, sz)
	(ghost.get_node("V") as Node3D).rotation.y = float(place_rot) * PI * 0.5
	if c != _ghost_cell or sz != _ghost_size:
		_ghost_cell = c
		_ghost_size = sz
		_update_ghost_pad(z, sz)
	(ghost_pad.material_override as ShaderMaterial).set_shader_parameter("tone", SITE_CLEAR if ghost_ok else SITE_BLOCKED)

## Align each footprint tile to the same height field used by the building rules.
func _update_ghost_pad(z: PlanetZone, cells: Vector2i) -> void:
	var mesh: SurfaceTool = SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center: Vector3 = ghost.position
	var cell_count: Vector2 = Vector2(cells)
	for y: int in cells.y:
		for x: int in cells.x:
			var tile: Vector2 = Vector2(x, y)
			for corner: Vector2 in [Vector2.ZERO, Vector2.DOWN, Vector2.RIGHT, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
				var grid_pos: Vector2 = tile + corner
				var local: Vector2 = (grid_pos - cell_count * 0.5) * PlanetZone.CELL
				var height: float = z.height_at(center.x + local.x, center.z + local.y) - center.y
				mesh.set_uv(grid_pos / cell_count)
				mesh.add_vertex(Vector3(local.x, height + 0.16, local.y))
	ghost_pad.mesh = mesh.commit()
	(ghost_pad.material_override as ShaderMaterial).set_shader_parameter("cells", cell_count)

func _confirm_place(shift: bool) -> void:
	if ghost == null:
		return
	_update_ghost()
	var bd: Dictionary = DataDB.buildings[place_type]
	var lock: String = GameState.building_locked(FACTION, place_type)
	if lock != "":
		EventBus.alert.emit(lock, "error", "", Vector3.ZERO)
		Audio.play_ui("error")
		cancel_mode()
		return
	if not ghost_ok:
		EventBus.alert.emit("Construction impossible · %s" % French.message(place_issue), "error", "", Vector3.ZERO)
		Audio.play_ui("error")
		return
	if not GameState.spend(FACTION, bd["cost"]):
		EventBus.alert.emit("Ressources insuffisantes", "error", "", Vector3.ZERO)
		Audio.play_ui("error")
		cancel_mode()
		return
	var z: PlanetZone = zone()
	var c: Vector2i = z.cell_of(cam.ground_at(mouse_pos()))
	var b: Building = Building.new()
	z.ent_root.add_child(b)
	b.rot = place_rot
	b.setup(z, place_type, FACTION, c, false)
	Audio.play_ui("place", 0.7)
	for u: Unit in own_workers():
		u.order_build(b, shift)
	if not shift or not GameState.can_afford(FACTION, bd["cost"]):
		cancel_mode()

# ------------------------------------------------------------------ per-frame

func _process(delta: float) -> void:
	if world == null or world.active_zone == null:
		return
	_prune()
	_update_action_cursor()
	if _marker_t > 0.0:
		_marker_t -= delta
		marker.scale = Vector3.ONE * (0.6 + _marker_t * 1.6)
		if _marker_t <= 0.0:
			marker.visible = false
			if _slot_markers != null:
				_slot_markers.visible = false
	if mode == "place":
		_update_ghost()
	if mode == "bombard" or mode == "ring_down" or mode == "ring_up":
		if not ship_here(sel_ship):
			cancel_mode()
		else:
			var r: float = Orbital.BOMB_RADIUS if mode == "bombard" else Orbital.RING_RADIUS
			if target_ring == null or not is_instance_valid(target_ring) or float(target_ring.get_meta("r", 0.0)) != r or target_ring.get_parent() != world.active_zone.fx_root:
				if target_ring != null and is_instance_valid(target_ring):
					target_ring.queue_free()
				var holder: Node3D = Node3D.new()
				world.active_zone.fx_root.add_child(holder)
				holder.add_child(Orbital.ground_ring(r, Kit.unshaded("ui_target_bomb", Color(1.0, 0.35, 0.2), 2.0) if mode == "bombard" else Kit.unshaded("ui_target_ring", Color(1.0, 0.85, 0.4), 2.0)))
				holder.set_meta("r", r)
				target_ring = holder
			target_ring.visible = true
			var gp: Vector3 = cam.ground_at(mouse_pos())
			target_ring.position = Vector3(gp.x, 0, gp.z)
			Orbital.fit_ring(target_ring.get_child(0) as Node3D, world.active_zone, gp)

func _ship_target(p: Vector3) -> void:
	var s: Dictionary = sel_ship
	if not ship_here(s):
		cancel_mode()
		return
	var err: String = ""
	match mode:
		"bombard": err = world.orbital.bombard(s, p)
		"ring_down": err = world.orbital.ring_down(s, p)
		"ring_up": err = world.orbital.ring_up(s, p)
	if err != "":
		EventBus.alert.emit(err, "error", "", Vector3.ZERO)
		Audio.play_ui("error")
	else:
		Audio.play_ui("order", 0.6)
	cancel_mode()

func _ship_cmds(out: Array) -> void:
	var s: Dictionary = sel_ship
	var here: bool = ship_here(s)
	var orb: bool = str(s["state"]) == "orbit"
	var nm: String = str(s["name"])
	out.append(_cmd("s_hyper", "Hyperespace", "galaxy", "J", "Rejoindre une planète dont vous connaissez les coordonnées. Trajet de 30 à 60 s.", func() -> void:
		var snap: Dictionary = sel_ship
		world.hud.open_dial_dialog("Destination du %s" % nm, func(dest: String) -> void:
			var err: String = world.orbital.hyperspace(snap, dest)
			if err != "":
				EventBus.alert.emit(err, "error", "", Vector3.ZERO)
				Audio.play_ui("error")), orb))
	var bcd: int = int(ceil(float(s["bomb_cd"])))
	out.append(_cmd("s_bomb", "Frappe orbitale", "attack", "B", "Frappe un rayon de 12 m après une alerte de 3 s. Toute unité dans la zone subit de lourds dégâts. Recharge de %d s.%s" % [int(Orbital.BOMB_CD), "" if bcd <= 0 else "\n(Recharge en cours · %d s)" % bcd], func() -> void: mode = "bombard", here and bcd <= 0, mode == "bombard"))
	out.append(_cmd("s_rdown", "Débarquer", "move", "R", "Déployer les troupes à bord (%d places) avec les anneaux." % world.orbital.troop_pop(s), func() -> void: mode = "ring_down", here and not (s["troops"] as Array).is_empty(), mode == "ring_down"))
	out.append(_cmd("s_rup", "Embarquer", "rally", "U", "Transporter à bord l’infanterie dans un rayon de 10 m (%d places maximum)." % Orbital.RING_POP, func() -> void: mode = "ring_up", here, mode == "ring_up"))
	var nf: int = (s["docked"] as Array).size()
	out.append(_cmd("s_launch", "Lancer les X-302", "glider", "L", "Déployer les X-302 (%d à bord). Sélectionnez-les puis appuyez sur K pour les rappeler." % nf, func() -> void:
		var err: String = world.orbital.launch_fighters(sel_ship)
		if err != "":
			EventBus.alert.emit(err, "error", "", Vector3.ZERO)
			Audio.play_ui("error"), here and nf > 0))

# ------------------------------------------------------------------ command card

func _cmd(id: String, label: String, icon: String, hotkey: String, tip: String, fn: Callable, enabled: bool = true, active: bool = false, cost: Dictionary = {}) -> Dictionary:
	return {"id": id, "label": label, "icon": icon, "hotkey": hotkey, "tip": tip, "fn": fn, "enabled": enabled, "active": active, "cost": cost}

func can_use_gate(z: PlanetZone) -> bool:
	if z.id == "earth" or z.has_command(FACTION):
		return true
	for u: Unit in z.units_near(z.gate_pos, 40.0):
		if u.faction == FACTION:
			return true
	return false

func _gate_cmds(z: PlanetZone, out: Array) -> void:
	var g: Stargate = z.gate
	var usable: bool = can_use_gate(z)
	out.append(_cmd("dial", "Composer", "dial", "G", "Choisissez une adresse. Quand la Porte est ouverte, un clic droit y envoie les unités sélectionnées.", func() -> void:
		world.hud.open_dial_dialog("Adresse de la Porte", func(dest: String) -> void:
			var err: String = world.dial(z.id, dest, FACTION)
			if err == "busy":
				EventBus.alert.emit("Porte occupée. Composition ajoutée à la file.", "info", "", Vector3.ZERO)
			elif err != "":
				EventBus.alert.emit(err, "error", "", Vector3.ZERO)
				Audio.play_ui("error")), usable and not g.is_busy()))
	out.append(_cmd("close", "Fermer la Porte", "close_gate", "X", "Interrompre la connexion en cours.", func() -> void: world.close_wormhole(z.id), usable and g.state == Stargate.ST_OPEN_OUT and g.dial_faction == FACTION))
	out.append(_cmd("malp", "Sonde MALP", "malp", "V", "Reconnaît le monde et dévoile les environs de sa Porte pendant 60 s.", func() -> void:
		world.hud.open_dial_dialog("Destination de la sonde MALP", func(dest: String) -> void:
			var err: String = world.send_malp(z.id, dest)
			if err != "":
				EventBus.alert.emit(err, "error", "", Vector3.ZERO)
				Audio.play_ui("error")), usable, false, {"materials": 50}))

func get_commands() -> Array:
	var out: Array = []
	var z: PlanetZone = zone()
	if z == null:
		return out
	var us: Array = own_units()
	if not sel_ship.is_empty() and world.orbital.ships.has(sel_ship):
		_ship_cmds(out)
		if mode == "bombard" or mode == "ring_down" or mode == "ring_up":
			out.append(_cmd("cancel", "Annuler", "close_gate", "Escape", "Échap ou clic droit pour annuler la visée.", func() -> void: cancel_mode()))
	elif selected_gate:
		_gate_cmds(z, out)
	elif mode == "place":
		out.append(_cmd("cancel", "Annuler", "close_gate", "Escape", "Échap ou clic droit pour annuler. R pour pivoter.", func() -> void: cancel_mode()))
	elif menu == "build":
		for id: String in BUILD_MENU:
			var bd: Dictionary = DataDB.buildings[id]
			var ok: bool = true
			var why: String = ""
			if bd.get("earth_only", false) and z.id != "earth":
				ok = false; why = "\n(Sur Terre uniquement)"
			if bd.get("offworld_only", false) and (z.id == "earth" or GameState.is_sub(z.id)):
				ok = false; why = "\n(Hors de la Terre uniquement)"
			if bd.get("area51_only", false) and z.id != "area51":
				ok = false; why = "\n(Zone 51 uniquement)"
			if bd.get("jaffa_world", false) and not GameState.is_liberated(z.id):
				ok = false; why = "\n(Sur un monde jaffa libéré)"
			if bd.get("not_sgc", false) and z.id == "earth":
				ok = false; why = "\n(Impossible sous la montagne)"
			if z.id == "area51" and (bd.get("earth_only", false) or bd.get("command", false)):
				continue
			var lock: String = GameState.building_locked(FACTION, id)
			if lock != "":
				ok = false; why = "\n(%s)" % French.message(lock)
			out.append(_cmd("b_" + id, str(bd["name"]), str(bd["icon"]), str(bd["hotkey"]), str(bd["desc"]) + why, func() -> void: begin_place(id), ok, false, bd["cost"]))
		out.append(_cmd("back", "Retour", "close_gate", "Escape", "Retour", func() -> void: menu = ""))
	elif not us.is_empty():
		var u0: Unit = us[0]
		if world.living() and world.freight.visible(z.id):
			out.append(_cmd("intercept","Intercepter le convoi","naquadah","U","Combattez l’escorte puis gardez un soldat près du fret pendant 6 s. Gain de 75 naquadah et 40 XP aux soldats hors SG-1 sur place.",_intercept))
		_specialists(out,us)
		out.append(_cmd("amove", "Marche d’attaque", "attack_move", "A", "Avancer en attaquant les ennemis rencontrés. Appuyez sur A, puis cliquez sur la destination.", func() -> void: mode = "attack_move"))
		if us.any(func(u: Unit) -> bool: return World.can_team(u) and not u.worker and u.carrying==null):
			out.append(_cmd("patrol","Patrouiller","patrol","R","Cliquez sur une destination pour faire des allers-retours et défendre le chemin. S pour arrêter.",func() -> void: mode="patrol",true,mode=="patrol"))
		if us.any(func(u: Unit) -> bool: return World.can_team(u)):
			out.append(_cmd("team", "Former une équipe", "jaffa", "M", "Regrouper les unités sous un même numéro SG, alliés compris. Alt+clic sur un membre pour sélectionner toute l’équipe.", func() -> void:
				var n: int = world.form_team(own_units())
				if n > 0:
					EventBus.alert.emit("Équipe SG-%d créée · %d membres." % [n, world.team_members(n).size()], "info", "", Vector3.ZERO)
					EventBus.selection_changed.emit()))
		out.append(_cmd("stop", "Arrêt", "stop", "S", "S’arrêter et annuler tous les ordres.", func() -> void:
			for u: Unit in own_units(): u.order_stop()))
		out.append(_cmd("hold", "Tenir la position", "hold", "H", "Défendre la position sans se déplacer.", func() -> void:
			for u: Unit in own_units(): u.order_hold(), true, u0.hold))
		out.append(_cmd("st_a", "Offensive", "stance_aggressive", "Z", "Poursuivre les ennemis qui approchent.", func() -> void: set_stance(Unit.STANCE_AGGRESSIVE), true, u0.stance == Unit.STANCE_AGGRESSIVE))
		out.append(_cmd("st_d", "Défensive", "stance_defensive", "X", "Riposter aux attaques proches, puis revenir au poste.", func() -> void: set_stance(Unit.STANCE_DEFENSIVE), true, u0.stance == Unit.STANCE_DEFENSIVE))
		out.append(_cmd("st_h", "Cessez le feu", "stance_holdfire", "C", "Ne pas engager le combat. Utile en reconnaissance.", func() -> void: set_stance(Unit.STANCE_HOLD_FIRE), true, u0.stance == Unit.STANCE_HOLD_FIRE))
		if us.size()>1:
			var label := "Formation · %s" % Formation.LABELS[formation]
			var tip := "Cliquez ou appuyez sur F pour changer la disposition du prochain déplacement.\nGroupe · Ligne · Colonne · Dispersé\nLes rangs se resserrent dans les passages étroits."
			var shape_cmd := _cmd("formation",label,"formation","F",tip,cycle_formation,true,formation!=Formation.Shape.GROUP)
			shape_cmd["shape"] = formation
			out.append(shape_cmd)
		if not own_workers().is_empty():
			out.append(_cmd("build", "Construire", "build", "B", "Ouvre le menu de construction.", func() -> void: menu = "build"))
		var carriers: Array = us.filter(func(cu: Unit) -> bool: return cu.carrying != null)
		if not carriers.is_empty():
			out.append(_cmd("deliver", "Livrer l’artefact", "artifact", "V", "Passer la Porte pour rapporter l’artefact au laboratoire du SGC.", func() -> void:
				for cu: Unit in own_units():
					if cu.carrying != null:
						cu.order_deliver()))
			out.append(_cmd("drop", "Poser l’artefact", "delete", "N", "Poser l’artefact ici. Les porteurs avancent 30 % plus lentement et ne peuvent pas combattre.", func() -> void:
				for cu: Unit in own_units():
					if cu.carrying != null:
						cu.carrying.drop()))
		var x302s: Array = us.filter(func(cu: Unit) -> bool: return cu.type_id == "x302")
		if not x302s.is_empty():
			var carrier: Dictionary = {}
			for s2: Dictionary in world.orbital.ships_over(Orbital.orbit_of(z.id), FACTION):
				if DataDB.units[str(s2["type"])].has("carry_fighters"):
					carrier = s2
			out.append(_cmd("dock", "Rejoindre le Prométhée", "pad", "K", "Faire rentrer les X-302 sélectionnés dans le hangar du Prométhée. Il peut en transporter six d’un monde à l’autre.", func() -> void:
				var err: String = world.orbital.dock(carrier, own_units())
				if err != "":
					EventBus.alert.emit(err, "error", "", Vector3.ZERO)
					Audio.play_ui("error"), not carrier.is_empty() and z.id != "earth"))
		if z.id == "earth" or z.id == "area51":
			var dest_t: String = "area51" if z.id == "earth" else "earth"
			var t_lock: String = "" if world.area51_open() else "\n(Âge III requis)"
			out.append(_cmd("transport", "Transport · %s" % ("Zone 51" if dest_t == "area51" else "SGC"), "dial", "T", "Envoyer les unités %s en %d s, sans passer par la Porte.%s" % ["à la Zone 51, au Nevada" if dest_t == "area51" else "au mont Cheyenne (les aéronefs restent à la Zone 51)", int(World.TRANSPORT_TIME), t_lock], func() -> void:
				var err: String = world.transport(own_units(), dest_t)
				if err != "":
					EventBus.alert.emit(err, "error", "", Vector3.ZERO)
					Audio.play_ui("error"), world.area51_open()))
		out.append(_cmd("gate", "Voyager", "dial", "G", "Choisissez une destination. Les unités se regroupent à la Porte, puis traversent une fois la connexion stable.", func() -> void:
			var snap: Array = own_units()
			world.hud.open_dial_dialog("Destination de l’équipe (%d)" % snap.size(), func(dest: String) -> void:
				for u: Unit in snap:
					if is_instance_valid(u) and u.alive:
						u.order_gate(dest), snap), z.gate != null))
	else:
		var b: Building = command_building()
		if b != null and b.faction == FACTION and b.built:
			for id: String in b.def.get("trains", []):
				var ud: Dictionary = DataDB.units[id]
				var u_ok: bool = GameState.age(FACTION) >= GameState.unit_age(id)
				var u_note: String = "" if u_ok else "\n(Âge %s requis)" % GameState.AGE_ROMAN[GameState.unit_age(id)]
				out.append(_cmd("t_" + id, str(ud["name"]), str(ud["icon"]), str(ud["hotkey"]), "%s\nPV %d  Dégâts %d  Portée %d m  Population %d%s" % [str(ud["desc"]), int(ud["hp"]), int(ud["damage"]), int(ud["range"]), int(ud["pop"]), u_note], func() -> void:
					var err: String = train_in_group(id)
					if err != "":
						EventBus.alert.emit(err, "error", "", Vector3.ZERO)
						Audio.play_ui("error"), u_ok, false, ud["cost"]))
			for id: String in b.def.get("upgrades", []):
				var up: Dictionary = DataDB.upgrades[id]
				if not _upgrade_shown(id):
					continue
				var u_lock: String = GameState.upgrade_locked(FACTION, id)
				var done: bool = u_lock == "Already developed" or u_lock == "In progress"
				var u_tip: String = "%s\nDurée · %d s" % [str(up["desc"]), int(up["time"])]
				if u_lock != "":
					u_tip += "\n(%s)" % ("Terminé" if u_lock == "Already developed" else French.message(u_lock))
				out.append(_cmd("u_" + id, str(up["name"]), str(up["icon"]), str(up["hotkey"]), u_tip, func() -> void:
					var err: String = b.queue_tech("upgrade", id)
					if err != "":
						EventBus.alert.emit(err, "error", "", Vector3.ZERO)
						Audio.play_ui("error"), u_lock == "", u_lock == "In progress", up["cost"]))
			if b.def.get("research", false):
				for id: String in DataDB.research:
					var rd: Dictionary = DataDB.research[id]
					var req: String = str(rd.get("requires", ""))
					var known: bool = GameState.stage(str(rd["reveals"])) >= GameState.STAGE_KNOWN if rd.has("reveals") else GameState.flags.has("research_" + id)
					var age_ok: bool = GameState.age(FACTION) >= int(rd.get("age", 1))
					# tech projects stay hidden until their artifact (or other requirement) is in hand
					if not rd.has("reveals") and req != "" and not GameState.flags.has(req):
						continue
					var ok2: bool = not known and age_ok and (req == "" or GameState.flags.has(req)) and not GameState.flags.has("researching_" + id)
					var note: String = ""
					if known: note = "\n(Adresse déjà connue)" if rd.has("reveals") else "\n(Terminé)"
					elif req != "" and not GameState.flags.has(req): note = "\n(%s)" % str(rd.get("requires_text", "Condition non remplie"))
					elif not age_ok: note = "\n(Âge %s requis)" % GameState.AGE_ROMAN[int(rd.get("age", 1))]
					out.append(_cmd("r_" + id, str(rd["name"]), str(rd["icon"]), str(rd["hotkey"]), "%s\nDurée · %d s%s" % [str(rd["desc"]), int(rd["time"]), note], func() -> void:
						var err: String = b.queue_tech("research", id)
						if err != "":
							EventBus.alert.emit(err, "error", "", Vector3.ZERO)
							Audio.play_ui("error"), ok2, false, GameState.research_cost(FACTION, rd["cost"])))
			if b.def.has("levels") and b.level < (b.def["levels"] as Array).size():
				var nxt: Dictionary = b.def["levels"][b.level]
				var lv_ok: bool = GameState.age(FACTION) >= int(nxt.get("age", 1))
				var lv_note: String = "" if lv_ok else "\n(Âge %s requis)" % GameState.AGE_ROMAN[int(nxt.get("age", 1))]
				var rates: Array = b.def["production"]["rates"] if b.def.has("production") else []
				var gain: String = ("\nProduction de base de %d à %d par minute." % [int(rates[b.level - 1]), int(rates[b.level])]) if rates.size() > b.level else ""
				out.append(_cmd("lv", "Passer au niveau %d" % (b.level + 1), "upgrade", "V", "Améliorer le bâtiment « %s ».%s\nDurée · %d s%s" % [str(b.def["name"]), gain, int(nxt.get("time", 40)), lv_note], func() -> void:
					var err: String = b.queue_level()
					if err != "":
						EventBus.alert.emit(err, "error", "", Vector3.ZERO)
						Audio.play_ui("error"), lv_ok, false, nxt["cost"]))
			if b.type_id == "sgc_command" and GameState.age(FACTION) < GameState.max_age(FACTION):
				var na: int = GameState.age(FACTION) + 1
				var ad: Dictionary = GameState.age_def(FACTION, na)
				var a_lock: String = GameState.age_locked(FACTION, false)
				var aging: bool = GameState.flags.has("aging_" + FACTION)
				var a_tip: String = "Âge %s · %s\n%s\n" % [GameState.AGE_ROMAN[na], str(ad["name"]), str(ad.get("unlocks", ""))]
				for r: Dictionary in GameState.next_age_reqs(FACTION):
					a_tip += "\n%s %s%s" % ["[x]" if r["done"] else "[ ]", str(r["text"]), (" (%s)" % r["progress"]) if str(r["progress"]) != "" else ""]
				a_tip += "\nDurée estimée · %d s" % ceili(float(ad.get("time",60))/GameState.research_speed(FACTION))
				out.append(_cmd("age", "Passer à l’âge %s" % GameState.AGE_ROMAN[na], "age", "Y", a_tip, func() -> void:
					var err: String = b.queue_age()
					if err != "":
						EventBus.alert.emit(err, "error", "", Vector3.ZERO)
						Audio.play_ui("error"), a_lock == "" and not aging, aging, GameState.research_cost(FACTION, ad.get("cost", {}))))
			if b.type_id == "sgc_command":
				for sid: String in ["B", "C", "D"]:
					var sd: Dictionary = EarthSectors.SECTORS[sid]
					if EarthSectors.is_open(sid):
						continue
					var lock2: String = EarthSectors.locked_reason(sid)
					var opening: bool = GameState.flags.has("sector_opening_" + sid)
					out.append(_cmd("sec_" + sid, "Ouvrir · %s" % French.term(str(sd["name"])), "blast_door", ["J", "K", "U"][["B", "C", "D"].find(sid)], "%s\nOuvrez la porte blindée pour libérer de l’espace à aménager.%s" % [French.term(str(sd["desc"])), "" if lock2 == "" else "\n(%s)" % French.message(lock2)], func() -> void:
						var err: String = EarthSectors.open_sector(world, sid)
						if err != "":
							EventBus.alert.emit(err, "error", "", Vector3.ZERO)
							Audio.play_ui("error"), lock2 == "" and not opening, opening, sd["cost"]))
			if b.def.get("command", false):
				_gate_cmds(z, out)
				if b.type_id == "sgc_command":
					out.append(_cmd("iris", "Iris automatique" if Settings.iris_auto else "Iris ouvert", "iris", "I", "Fermer automatiquement l’iris lors des activations imprévues. Les équipes SG transmettent leur code de retour pour entrer.", func() -> void:
						Settings.iris_auto = not Settings.iris_auto
						EventBus.alert.emit("Iris · %s" % ("automatique" if Settings.iris_auto else "ouvert"), "info", "", Vector3.ZERO), true, Settings.iris_auto))
				if z.id == "abydos" and not GameState.flags.has("abydos_allied"):
					out.append(_cmd("gift", "Envoyer de l’aide", "supplies", "T", "Aidez Nagada pour conclure une alliance. Traduisez le cartouche ou étudiez les langues extraterrestres pour communiquer. Le commerce rapporte jusqu’à %d naquadah/min tant qu’Abydos reste libre." % int(World.ABYDOS_TRADE), func() -> void:
						var err: String = world.gift_abydos()
						if err != "":
							EventBus.alert.emit(err, "error", "", Vector3.ZERO)
							Audio.play_ui("error"), true, false, {}))
			if not b.queue.is_empty():
				out.append(_cmd("cancel_q", "Annuler le dernier", "close_gate", "Backspace", "Retirer le dernier élément de la file et récupérer son coût total.", func() -> void: b.cancel_last()))
	# tell the camera which WASD/QE keys are in use as hotkeys right now
	var blocked: Dictionary = {}
	for c: Dictionary in out:
		var hk: String = str(c.get("hotkey", ""))
		if hk.length() == 1:
			blocked[OS.find_keycode_from_string(hk)] = true
	cam.blocked_keys = blocked
	return out
