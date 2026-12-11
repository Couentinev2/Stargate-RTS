extends SceneTree
## Dev probe: prints structure of the KayKit character scenes. Run: godot --headless --path . -s res://tests/tools/probe_chars.gd

func _init() -> void:
	for m: String in ["Knight", "Barbarian", "Rogue", "Mage_missing"]:
		if not ResourceLoader.exists("res://assets/characters/%s.glb" % m):
			continue
		var ps: PackedScene = load("res://assets/characters/%s.glb" % m)
		var inst: Node3D = ps.instantiate()
		root.add_child(inst)
		print("== ", m)
		var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
		for b: String in ["root", "hips", "head", "chest", "handslot.r", "handslot.l", "hand.r", "IK-foot.l", "foot.l"]:
			var i: int = sk.find_bone(b)
			if i >= 0:
				var t: Transform3D = sk.get_bone_global_rest(i)
				print("  bone %s origin %s basisX %s Y %s Z %s" % [b, t.origin, t.basis.x.snapped(Vector3.ONE * 0.01), t.basis.y.snapped(Vector3.ONE * 0.01), t.basis.z.snapped(Vector3.ONE * 0.01)])
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			var p: Node = mi.get_parent()
			var extra: String = ""
			if p is BoneAttachment3D:
				extra = " bone=" + (p as BoneAttachment3D).bone_name
			print("  mesh %s parent %s(%s)%s aabb %s skin %s xf %s" % [mi.name, p.name, p.get_class(), extra, mi.get_aabb(), mi.skin != null, mi.transform.origin])
		var ap: AnimationPlayer = inst.find_children("*", "AnimationPlayer", true, false)[0]
		print("  ap root ", ap.root_node, " skel path ", inst.get_path_to(sk))
		for an: String in ["Idle", "Walking_A", "Running_A", "2H_Ranged_Shoot", "2H_Ranged_Shooting", "2H_Ranged_Aiming", "1H_Melee_Attack_Chop", "Death_A", "Interact"]:
			var a: Animation = ap.get_animation(an)
			if a == null:
				continue
			var info: String = ""
			for ti: int in a.get_track_count():
				var path: String = str(a.track_get_path(ti))
				if path.ends_with(":IK-foot.l") or path.ends_with(":foot.l"):
					if a.track_get_type(ti) == Animation.TYPE_POSITION_3D:
						var mn: float = 1e9
						var mx: float = -1e9
						for k: int in a.track_get_key_count(ti):
							var v: Vector3 = a.track_get_key_value(ti, k)
							mn = minf(mn, v.z); mx = maxf(mx, v.z)
						info += " %s z[%.3f..%.3f]" % [path.get_slice(":", 1), mn, mx]
			print("  anim %s len %.2f loop %d%s" % [an, a.length, a.loop_mode, info])
	quit()
