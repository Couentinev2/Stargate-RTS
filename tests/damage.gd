extends Node
## Simulate a complete repair, two losses, a save/load and a partial rebuild.
## Run with --headless res://tests/damage.tscn
var checks := 0
var failures := 0

func _ready() -> void:
	GameState.headless = true
	_test.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		print("FAIL ",message)
		failures += 1

func _world(data := {}) -> World:
	GameState.reset(1)
	GameState.flags[GalaxyCampaign.FLAG] = true
	var w := World.new()
	w.paused = true
	w.with_ui = false
	w.enable_ai = false
	w.load_data = data
	add_child(w)
	return w

func _test() -> void:
	var w := _world()
	var z: PlanetZone = w.zones.abydos
	var b := w.place_near("barracks","tauri",z,z.poi.fob,true)
	var c := b.cell
	_check(Building.Scars.grade(1.)==0,"new building")
	for level in range(1,4):
		b.take_damage(.26*b.max_hp,null)
		_check(Building.Scars.grade(b.hp/b.max_hp)==level,"stage "+str(level))
	b.add_work(b.build_time*2.+10.)
	_check(b.hp==b.max_hp and Building.Scars.grade(b.hp/b.max_hp)==0,"fully repaired")
	var occupied := b.cells.duplicate()
	b.take_damage(2.*b.max_hp,null)
	_check(w.debris.sites.abydos.size()==1,"one ruin")
	_check(w.debris.sites.abydos[0].seen,"own destruction known")
	_check(not w.debris.sites.abydos[0].has("visual"),"no geometry headless")
	for at: Vector2i in occupied:
		_check(not z.occ[at.y*z.n+at.x],"walkable rubble "+str(at))
	var ch: PlanetZone = w.zones.chulak
	var enemy := w.place_near("garrison","goauld",ch,ch.poi.fob,true)
	ch.fog_vis.fill(0)
	enemy.take_damage(enemy.max_hp*2.,null)
	_check(not w.debris.sites.chulak[0].seen,"hidden destruction")
	var save: Dictionary = bytes_to_var(var_to_bytes(SaveGame.capture(w)))
	_check(save.debris.abydos.size()==1 and save.debris.chulak.size()==1,"serialized debris")
	w.free()
	w = _world(save)
	z = w.zones.abydos
	_check(w.debris.save()==save.debris,"same ruins after save/load")
	w.set_active_zone("chulak")
	ch = w.zones.chulak
	ch.fog_vis.fill(1)
	w.debris.tick()
	_check(w.debris.sites.chulak[0].seen,"scouting discovers hidden damage")
	_check(z.can_place(DataDB.buildings.barracks,c,"tauri")=="","ruins permit reconstruction")
	b = w.place_building("barracks","tauri",z,c,false)
	_check(w.debris.sites.abydos.is_empty(),"new foundation clears ruin")
	_check(w.debris.sites.chulak.size()==1,"other world preserved")
	b.die(null)
	_check(w.debris.sites.abydos.is_empty(),"cancelled building leaves no debris")
	w.debris.setup(w,{})
	_check(w.debris.sites.is_empty(),"legacy save has no debris")
	w.free()
	print("Building damage: ",checks," checks / ",failures," failures.")
	get_tree().quit(1 if failures else 0)
