extends "res://tests/sgc_visit.gd"
const Contact:=preload("res://scripts/ui/local_contact.gd")
func _run()->void:
	if GameState.headless:
		get_tree().quit(1)
		return
	boot()
	var contact:=w.hud.contact as Contact
	var pc:=w.controller
	var expected:={"abydos":"fear","edora":"reverence","chulak":"resistance","langara":"caution","cimmeria":"reverence","tollana":"friendly"}
	for id:String in expected:
		z=w.zones[id]
		w.set_active_zone(id)
		w.cam.override_active=true
		w.cam.focus=z.gate_pos+Vector3(0.,0.,13.)
		w.cam.dist=40.
		w.cam._apply()
		var location:=z.gate_pos+Vector3(-1.,0.,11.)
		var u:=w.spawn_unit("malp","tauri",z,location)
		w.on_unit_arrived(u,z,"earth")
		z.update_fog(true)
		z._apply_visibility()
		for i in 9: await get_tree().process_frame
		check(contact.badge.visible and not GameState.flags.has("met_"+id),id+" MALP can speak, crew greeting still available")
		contact.badge.pressed.emit()
		check(contact.card.visible and contact.speaker.text.contains("MALP"),id+" radio")
		contact.close()
		var crew:=w.spawn_unit("engineer","tauri",z,location+Vector3(3.,0.,3.))
		w.on_unit_arrived(crew,z,"earth")
		pc.select([crew])
		z.update_fog(true)
		for i in 35: await get_tree().process_frame
		check(contact._last==expected[id],id+" greeting "+contact._last)
		if id in ["abydos","edora"]: await shot("hello_"+id)
		var p:=contact._life().greeter_position()
		pc._click_select(w.cam.to_screen(p+Vector3.UP*1.1),false)
		check(contact.card.visible and not contact.speaker.text.contains("MALP"),id+" speaking to a pedestrian")
		if id in ["abydos","chulak","edora"]: await shot("contact_"+id)
		contact.first.pressed.emit()
		var target:=contact.waypoint(id)
		check(not target.is_empty() and target.target.distance_to(z.snap(w.cam.focus))<.1 and not z.pos_blocked(target.target) and not z.find_path(crew.position,target.target).is_empty(),id+" civilian marks traversable ground")
		check(pc.own_units().has(crew) and crew.is_idle() and not w.paused,id+" no forced unit action")
		if id=="abydos": await shot("contact_pin")
		contact.pin.pressed.emit()
		check(contact.waypoint(id).is_empty(),id+" pin dismissed")
		contact.talk()
		contact.second.pressed.emit()
		target=contact.waypoint(id)
		check(target.has("target") and not z.pos_blocked(target.target) and target.target.distance_to(z.gate_pos)>5. and not z.find_path(crew.position,target.target).is_empty(),id+" second choice")
		contact.pin.pressed.emit()
	var data:=SaveGame.capture(w)
	check(data.gs.flags.has("met_abydos") and data.gs.flags.has("spoke_edora"),"encounters saved")
	print("Contacts ",checks," checks / ",fails," failures")
	w.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if fails else 0)
