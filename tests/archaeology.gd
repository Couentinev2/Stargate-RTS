extends "res://tests/sgc_visit.gd"
## Archaeological work, visibility, income, and routes in an ordinary campaign.

func _run() -> void:
	boot()
	if GameState.headless:
		_mechanics()
	else:
		await _interface()
	print("Archaeology · ", checks, " checks / ", fails, " failures")
	w.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if fails else 0)

func _researcher(kind: String, site: Dictionary) -> Unit:
	var u:=w.spawn_unit(kind,"tauri",site.zone,w.digs.approach(site))
	u.order_stop()
	site.zone.rebuild_hash()
	site.zone.update_fog(not GameState.headless)
	return u

func _mechanics() -> void:
	var d := w.digs
	for site: Dictionary in d.sites:
		var zone: PlanetZone = site.zone
		var p := d.approach(site)
		var label := zone.id + " site " + str(site.number)
		check(not zone.pos_blocked(p) and p.distance_to(site.pos)<DigSites.STUDY_RADIUS,label+" walkable")
		var path := zone.find_path(zone.gate_pos + zone.gate_dir*10.,p)
		check(not path.is_empty() and path[-1].distance_to(p)<0.1,label+" reachable from the gate")
		check(d.nearest_study(zone,p,true)==site,label+" nearest survey")
		check(d.site_at(zone,site.pos).is_empty(),label+" hidden cursor")
		check(d.nearest_study(zone,p).is_empty(),label+" hidden order")
		check(not GameState.is_infinite(DigSites.FINDS[site.find].reward),label+" useful yield")
		var cell := zone.cell_of(site.pos)
		check(zone.nobuild[cell.y*zone.n+cell.x] != PlanetZone.ROAD,label+" clear of roads")
	var ab: PlanetZone = w.zones.abydos
	var sites := d.sites_of(ab)
	var first: Dictionary = sites[0]
	var other: Dictionary = sites[1]
	GameState.discover("abydos",GameState.STAGE_SCOUTED,"",false)
	var hero := _researcher("sg_scholar",first)
	check(d.nearest_study(ab,hero.position)==first,"charted site")
	check(d.site_at(ab,first.pos)==first,"visible cursor")
	var initial := GameState.res("tauri","naquadah")
	for i in 4: d.tick()
	check(first.progress==12.0 and not first.done,"scholar 4 seconds")
	var snapshot := d.save()
	hero.order_move(ab.gate_pos)
	d.tick()
	check(first.progress==12.0 and first.rate==0,"walking pauses the dig")
	hero.order_stop()
	hero.stun_t=2.0
	d.tick()
	check(first.progress==12.0,"stunned")
	hero.stun_t=0.0
	hero.in_transit=true
	d.tick()
	check(first.progress==12.0,"in transit")
	hero.in_transit=false
	first.progress=0.
	first.translation=0.
	d.restore(snapshot)
	check(first.progress==12.0 and DigSites.translated(first),"translation work preserved")
	for i in 6: d.tick()
	check(first.done and first.progress==DigSites.STUDY_TIME,"hero completes in ten seconds")
	check(GameState.res("tauri","naquadah")==initial+25,"translation bonus")
	check(hero.xp==100.0,"local experience")
	check(not ab.reveal_all and not ab.is_visible_at(other.pos) and ab.is_explored_at(other.pos),"geography only")
	check(d.nearest_study(ab,hero.position)==other,"completed sites skipped")
	d.tick()
	check(GameState.res("tauri","naquadah")==initial+25,"no duplicate bonus")
	var previous_owner := GameState.owner_of(ab.id)
	GameState.planets[ab.id].owner = "tauri"
	check(not DigSites.exposed(other),"no fresh patrols at a secured site")
	GameState.planets[ab.id].owner = previous_owner
	var student := _researcher("archaeologist",other)
	for i in 14: d.tick()
	check(other.progress==28.0 and not other.done,"14 seconds of specialist work")
	d.tick()
	check(other.done and other.ambushed and student.alive,"specialist at 15 seconds")
	check(GameState.res("tauri","naquadah")==initial+200,"mineral yield plus translation")
	check(d.nearest_study(ab,hero.position,true).is_empty(),"planet complete")
	var third: Dictionary = d.sites_of(w.zones.edora)[0]
	for i in 3: _researcher("engineer",third)
	_researcher("archaeologist",third)
	_researcher("sg_scholar",third)
	d.tick()
	check(third.rate==6 and third.translation==5,"best three rather than first three")
	var legacy:=d.save()
	var previous := str(first.result)
	first.erase("result")
	d.restore(legacy)
	check(first.result==previous, "translated report survives reload")
	for row: Array in legacy: row.resize(3)
	d.restore(legacy)
	check(not DigSites.translated(first) and first.done and third.progress==6,"legacy rows load")

func _interface() -> void:
	var archive: ArchivePanel=w.hud.archive
	w.hud.toggle_archive()
	archive._sites_tab.pressed.emit()
	check(archive.visible and archive._live_cards.is_empty(),"unknown dig positions hidden from archive")
	await shot("fouilles_intro")
	var first: Dictionary = w.digs.sites_of(w.zones.abydos)[0]
	var second: Dictionary = w.digs.sites_of(w.zones.abydos)[1]
	GameState.discover("abydos",GameState.STAGE_SCOUTED,"",false)
	_researcher("sg_scholar",first)
	for i in 10: w.digs.tick()
	var person:=_researcher("archaeologist",second)
	for i in 6: w.digs.tick()
	await shot("fouilles")
	check(archive._live_cards.size()==2 and not archive._live_cards[0].done and archive._live_cards[1].done,"cards updated and ordered by status")
	check(archive._live_cards[0].bar.value==12.0,"field progress in archive")
	check(first.lights[5].visible and second.lights[1].visible and not second.lights[2].visible,"six segments of inscription illuminate as the dig progresses")
	archive._locate(second)
	check(not archive.visible and w.active_zone==second.zone and second.zone.snap(w.cam.focus).distance_to(second.pos)<.1,"locate")
	check(person.is_idle(),"no order issued")
	w.cam.override_active=true
	w.cam.dist=27.
	w.cam._apply()
	for i in 3: w.digs.tick()
	for i in 22: person.tick(.04)
	await shot("fouilles_terrain")
	w.hud.toggle_archive()
	archive._artifacts_tab.pressed.emit()
	check(archive.grid.get_child_count()==DataDB.artifacts.types.size(),"artifact grid preserved")
	archive.close()
