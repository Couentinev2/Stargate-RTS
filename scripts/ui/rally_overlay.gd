extends Control
## Ground rally routes are visible only during selection. Markers ignore input.

var h: Hud
var routes := {}
var _refresh := 0.

func setup(hud: Hud) -> void:
	h = hud
	name = "RallyOverlay"
	mouse_filter = MOUSE_FILTER_IGNORE
	h.root.add_child(self)
	h.root.move_child(self, 0)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	EventBus.selection_changed.connect(_reset)

func _reset() -> void:
	routes.clear()
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree() or h.controller.selection.is_empty() or not (h.controller.selection.front() is Building) or h.modal_open() or h.world.cam.in_cinematic():
		if not routes.is_empty():
			_reset()
		return
	_refresh -= delta
	if _refresh <= 0.:
		_refresh = .75
		_reset()
	for e: Variant in h.controller.selection:
		if not is_instance_valid(e) or not (e is Building):
			continue
		var b: Building = e
		if not b.alive or not b.rally_set or b.faction != "tauri" or b.zone != h.world.active_zone:
			continue
		if routes.has(b.uid) and routes[b.uid].target == b.rally:
			continue
		routes[b.uid] = {"target":b.rally, "path":_preview(b)}
	if not routes.is_empty():
		queue_redraw()

## Never disclose hidden terrain or enemy buildings by tracing around them.
## In fog, only the flag at the position the player clicked is drawn.
func _preview(b: Building) -> PackedVector3Array:
	var z := b.zone
	var path := PackedVector3Array([b.spawn_point()])
	if not z.is_visible_at(b.rally):
		return path
	for waypoint: Vector3 in z.find_path(path[0], b.rally):
		var a := path[-1]
		var count := maxi(1, ceili(a.distance_to(waypoint) / PlanetZone.CELL))
		for i in count + 1:
			if not z.is_visible_at(a.lerp(waypoint, float(i) / count)):
				return PackedVector3Array([path[0]])
		path.append(z.snap(waypoint))
	return path

func _draw() -> void:
	var cam := h.world.cam
	var z := h.world.active_zone
	var targets := {}
	for route: Dictionary in routes.values():
		var path: PackedVector3Array = route.path
		for i in range(1, path.size()):
			var a := path[i-1]
			var b := path[i]
			if not z.is_visible_at(a) or not z.is_visible_at(b):
				break
			if cam.is_behind(a) or cam.is_behind(b):
				continue
			var p := cam.to_screen(a)
			var q := cam.to_screen(b)
			if p.distance_to(q) < 4. * size.length():
				draw_dashed_line(p, q, Color(UiTheme.BLUE,.84), 2., 6.)
		if targets.has(route.target):
			continue
		targets[route.target] = true
		var goal: Vector3 = route.target
		if path.size() > 1 and z.is_visible_at(path[-1]):
			goal = path[-1]
		if cam.is_on_screen(goal):
			_flag(cam.to_screen(goal))

func _flag(p: Vector2) -> void:
	var ink := Color("#0a1d29")
	var top := p + Vector2(0,-37)
	draw_circle(p, 6., ink)
	draw_circle(p, 4., UiTheme.BLUE)
	draw_line(p, top, ink, 5.)
	draw_line(p, top, UiTheme.TEXT, 2.)
	var banner := PackedVector2Array([top, top+Vector2(23,3), top+Vector2(17,9), top+Vector2(23,16), top+Vector2(0,13), top])
	draw_colored_polygon(banner, UiTheme.BLUE)
	draw_polyline(banner, ink, 1.5, true)
