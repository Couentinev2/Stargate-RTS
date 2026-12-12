extends "res://tests/sgc_visit.gd"
## Verify the thick lift wall from its exposed side, rear and boarding area.

func _run() -> void:
	boot()
	check(z.pos_blocked(Vector3(29.,0.,7.)),"solid cells behind elevators")
	check(connected(Vector3(20.,0.,0.),Vector3(43.,0.,0.)),"B tunnel clear")
	check(connected(Vector3(21.,0.,9.),Vector3(30.,0.,12.)),"lift approach clear")
	if GameState.headless:
		# A unit could stand against the back of the old thin wall.
		var data:=SaveGame.capture(w)
		var uid: int=z.units[0].uid
		for ud: Dictionary in data.units:
			if ud.uid==uid:
				ud.pos=Vector3(29.,0.,7.)
		boot(bytes_to_var(var_to_bytes(data)))
		var ok:=false
		for u: Unit in z.units:
			if u.uid==uid:
				ok=not z.pos_blocked(u.position) and u.position.distance_to(Vector3(29.,0.,7.))<3.
		check(ok,"old save moves stranded engineer onto nearest free tile")
	else:
		var t:=w.hud.tour as Tour
		t.start()
		t.jump("lift")
		t.walk(Vector2(0.,-8.))
		check(t.feet.z>10. and t.feet.z<10.25,"doors block front")
		t.feet=Vector3(30.,0.,1.)
		t.walk(Vector2(0.,10.))
		check(t.feet.z>5.45 and t.feet.z<5.75,"rear wall blocks approach")
		t.feet=Vector3(18.,0.,7.)
		t.walk(Vector2(16.,0.))
		check(t.feet.x>25.45 and t.feet.x<25.75,"side wall blocks approach")
		await _angle(t,"lift_profile",Vector3(21.7,0.,8.4),Vector3(26.,2.05,7.8))
		await _angle(t,"lift_corner",Vector3(21.8,0.,13.6),Vector3(28.,2.03,8.22))
		await _angle(t,"lift_rear",Vector3(24.,0.,.4),Vector3(29.,2.11,6.6))
		t.jump("lift")
		await shot("lift_front")
		t._use_link()
		await _angle(t,"lift_upper",Vector3(3.43,5.,26.8),Vector3(3.74,7.1,32.6))
		t.finish()
		w.cam.override_active=true
		w.cam.camera.global_position=z.global_position+Vector3(12.,20.,25.)
		w.cam.camera.look_at(z.global_position+Vector3(29.,1.2,10.))
		await shot("lift_tactical")
	print("Lift ",checks," checks / ",fails," failures")
	w.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if fails else 0)

func _angle(t: Tour,id: String,at: Vector3,aim: Vector3) -> void:
	check(t.clear_at(at),id+" accessible")
	t.feet=at
	var dir: Vector3=(at+Vector3.UP*Tour.EYE).direction_to(aim)
	t.heading=atan2(-dir.x,-dir.z)
	t.pitch=asin(dir.y)
	t._sync_camera()
	await shot(id)
