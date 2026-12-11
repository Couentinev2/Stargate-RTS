extends SceneTree

func _init() -> void:
	await process_frame
	var inst: Node3D = (load("res://assets/characters/Rogue.glb") as PackedScene).instantiate()
	root.add_child(inst)
	var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = inst.find_children("*", "AnimationPlayer", true, false)[0]
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for an: String in ["Idle", "2H_Melee_Idle", "2H_Ranged_Aiming", "2H_Ranged_Shoot", "1H_Ranged_Aiming", "Running_A"]:
		ap.play(an, 0.0)
		ap.advance(0.3)
		sk.force_update_all_bone_transforms()
		for b: String in ["handslot.r", "handslot.l", "head"]:
			var t: Transform3D = sk.get_bone_global_pose(sk.find_bone(b))
			print("%s %s origin %s X %s Y %s Z %s" % [an, b, t.origin.snapped(Vector3.ONE * 0.01), t.basis.x.snapped(Vector3.ONE * 0.01), t.basis.y.snapped(Vector3.ONE * 0.01), t.basis.z.snapped(Vector3.ONE * 0.01)])
	quit()
