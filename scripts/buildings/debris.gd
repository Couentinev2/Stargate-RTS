extends RefCounted
## Cosmetic only. A compact footprint survives travel and save/load. No ruined
## structure enters the entity, collision, selection or pathfinding systems.
const Ruins := preload("res://scripts/buildings/ruins.gd")
const LIMIT := 32
var world: World
var sites: Dictionary = {}

func setup(w: World, saved: Dictionary) -> void:
	world = w
	sites = saved.duplicate(true)
	for id: String in sites.keys():
		if not w.zones.has(id):
			sites.erase(id)
			continue
		for b: Building in w.zones[id].buildings:
			clear_site(b)

func save() -> Dictionary:
	var result := {}
	for id: String in sites:
		result[id] = []
		for entry: Dictionary in sites[id]:
			var record := entry.duplicate()
			record.erase("visual")
			result[id].append(record)
	return result

func _remove(list: Array, index: int) -> void:
	var n: Node3D = list[index].get("visual")
	if is_instance_valid(n):
		n.hide()
		n.queue_free()
	list.remove_at(index)

func clear_site(b: Building) -> void:
	var list: Array = sites.get(b.zone.id,[])
	var rect := Rect2i(b.cell-b.size/2,b.size)
	for i in range(list.size()-1,-1,-1):
		var record: Dictionary = list[i]
		if rect.intersects(record.rect):
			_remove(list,i)

func destroy(b: Building) -> void:
	# Cancellations and unfinished foundations do not leave a standing ruin.
	if not b.built:
		return
	var z := b.zone
	if not sites.has(z.id):
		sites[z.id] = []
	var list: Array = sites[z.id]
	if list.size()>=LIMIT:
		_remove(list,0)
	var record := {"rect":Rect2i(b.cell-b.size/2,b.size),"faction":b.faction,
			"time":GameState.time,"seen":b.faction=="tauri" or z.is_visible_at(b.position)}
	list.append(record)
	_refresh(z,record)

func tick() -> void:
	if not world or not world.active_zone:
		return
	var z := world.active_zone
	for record: Dictionary in sites.get(z.id,[]):
		_refresh(z,record)

func _refresh(z: PlanetZone, record: Dictionary) -> void:
	var rect: Rect2i = record.rect
	var p := z.footprint_center(rect.position+rect.size/2,rect.size)
	var sight := z.is_visible_at(p)
	if sight:
		record.seen = true
	if GameState.headless or not z.active or not record.seen:
		return
	if not record.has("visual"):
		record.visual = Ruins.build(z,p,rect.size,record.faction)
	var n: Node3D = record.visual
	n.visible = z.is_explored_at(p)
	var hot := n.get_node_or_null("Cinders")
	if hot != null:
		if GameState.time-float(record.time)>45.:
			hot.queue_free()
		else:
			hot.visible = sight
