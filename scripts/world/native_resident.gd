extends UnitVisual
## Local clothing built on the same CC0 skeleton as the game units. A resident
## is only a visual, with no Unit, selection proxy, collision, health or orders.

const DYES := {
	"edora": ["c6ab76", "74492c", "59757b", "tan"],
	"langara": ["425778", "323a48", "cd9b65", "light"],
	# Work tunic, trousers, accent, skin tone
	"abydos": ["e3c893", "906449", "1c5b66", "tan"],
	"chulak": ["ac6a37", "563b33", "6b2836", "dark"],
	"cimmeria": ["537786", "443b37", "ccac83", "light"],
	"tollana": ["dbe2e8", "5d7796", "265579", "light"],
}

func prepare(id: String, variant: int, offset: float, spokesperson:=false) -> void:
	var dye: Array = DYES[id]
	var accent := Color(dye[2]) if variant % 2 == 0 else Color(dye[1])
	var tunic := Color(dye[0]).darkened(0.094 * (variant % 3))
	var modern := id in ["tollana","langara"]
	var rugged := id == "cimmeria"
	var style := "ranger" if modern or rugged else "peasant"
	var hair := "Hair_SimpleParted" if modern or rugged else ""
	var palette := {"cloth_a": tunic, "cloth_b": Color(dye[1]), "leather": accent,
		"metal": tunic, "leather_as_cloth": 0.82, "metallic": 0.11}
	_model = QRig.instance({"outfit": style, "hair": hair, "beard": rugged or (not modern and variant % 2 == 1)})
	_model.position.y = 0.043
	add_child(_model)
	_sk = _model.get_node("Armature/Skeleton3D")
	_ap = _model.get_node("AnimationPlayer")
	_ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	QRig.dress(_model, "Ranger" if style == "ranger" else "Peasant", "local_%s_%d" % [id, variant],
		palette, dye[3], Color("86502e") if rugged else Color("291d18"))
	_tailor(id, accent, tunic, variant, spokesperson)
	_play("Idle", 0.0)
	_ap.advance(offset)
	set_process(false)

func _tailor(id: String, accent: Color, tunic: Color, variant: int, spokesperson: bool) -> void:
	var torso := _att("spine_03")
	var waist := _att("spine_01")
	var border := Color("ce9f57") if id != "tollana" else Color("98f9fe")
	Wardrobe._shell(waist, accent, [[0, 18, 14], [3, 19, 15], [9, 18, 15, 0, 0, -1, 1]], false, 12)
	Wardrobe._shell(waist, border, [[2, 19.3, 15.1], [3.5, 19.3, 15.1]], true, 12)
	match id:
		"abydos":
			var head := _att("Head")
			var linen := tunic.lightened(0.22)
			Wardrobe._shell(head, linen, [[11, 11, 13, 0, 0, 3], [15, 14, 14], [22, 11, 13], [25, 6, 9]], false, 16)
			Wardrobe._shell(head, accent, [[12, 13, 14, 0, 0, 2, -2], [15, 14.5, 15, 0, 0, 2, 1]], false, 16)
			Wardrobe._shell(head, linen, [[15, 14.5, 15, 0, 0, 1, 3], [20, 14.2, 14.5, 0, 0, 0, -2]], false, 16)
			Wardrobe._shell(torso, accent, [[3, 21, 17, -1, 0, -8, 3], [13, 20, 16], [21, 12, 12]], false, 14)
			if variant % 2 == 0:
				# Woven carrying basket, bound in two shades of reed.
				var offset := Vector3(0, 0, -28)
				Wardrobe._shell(torso, Color("bc803f"), [[-20, 10, 9], [-13, 12, 10], [11, 16, 13]], false, 12, 1, offset)
				for j: int in 5:
					var h := -16.0 + j * 6.5
					Wardrobe._disc(torso, offset + Vector3(0, h, 0), 11.5 + 1.2 * j, 1.9, Color("edc487"), false, Vector3.ZERO)
				Wardrobe._disc(torso, offset + Vector3(0, 11.4, 0), 14, 0.8, Color("553920"), false, Vector3.ZERO)
		"chulak":
			Wardrobe._shell(torso, accent, [[-9, 18, 15, -1, 0, -2, 2], [8, 24, 17], [18, 15, 12]], false, 14)
			for j: int in 3:
				Wardrobe._shell(torso, border, [[4+j*3, 23-j*2, 18-j*1.3, 0, 0, -6], [5+j*3, 23-j*2, 18-j*1.3, 0, 0, -6]], true, 14)
			Wardrobe._disc(_att("Head"), Vector3(0, 11.7, 11.9), 1.42, 0.62, border, true)
		"cimmeria":
			Wardrobe._shell(torso, accent, [[4, 29, 20, -2, 0, 1, 4], [11, 27, 18, -2], [18, 16, 14]], false, 16)
			Wardrobe._shell(torso, accent.lightened(0.18), [[9, 25, 19, -1, 0, -6], [15, 19, 17], [21, 12, 12]], false, 16)
			Wardrobe._disc(torso, Vector3(-9, 8, 16), 3.7, 2.5, border, true)
		"tollana":
			Wardrobe._shell(torso, tunic, [[6, 21, 17, -1, 0, -2], [16, 18, 13], [22, 11, 11]], false, 14)
			Wardrobe._shell(torso, accent, [[13, 20, 15, -1, 0, -7], [15, 19, 14, -1, 0, -7]], false, 14)
			Wardrobe._disc(torso, Vector3(0, 7, 16), 1.9, 1.4, border, true)
		"edora":
			Wardrobe._shell(torso,accent,[[2,20,15,0,0,-6],[7,22,16],[9,23,16]],false,14)
			Wardrobe._disc(_att("Head"),Vector3(0,20,0),18.8,1.7,Color("ddad69"),false)
			Wardrobe._shell(_att("Head"),Color("be853f"),[[19,12,12],[25,9,9]],false,14)
		"langara":
			Wardrobe._shell(torso,accent,[[6,22,17],[18,15,13]],false,14)
			Wardrobe._shell(torso,tunic,[[8,22.5,17.5],[16,18,14]],false,14)
	if spokesperson:
		# Shoulders remain legible from the elevated tactical camera.
		Wardrobe._shell(torso,border,[[14,25,19],[17,23,18],[20,14,12]],true,14)
		Wardrobe._disc(torso,Vector3(0,10,17),3.5,2.,border,true)
	var parts := []
	for bone: String in _atts:
		var frame: Node3D = _atts[bone]
		for piece: Node in frame.get_children():
			parts.append([bone, frame, piece])
	var merged := _merge_gear(parts)
	for mount: Node in _gear_root:
		mount.free()
	_gear_root.clear()
	_atts.clear()
	_gear_mi = MeshInstance3D.new()
	_gear_mi.mesh = merged[0]
	_gear_mi.skin = merged[1]
	_sk.add_child(_gear_mi)
	_gear_mi.skeleton = NodePath("..")

func step(dt: float, gesture: String, pace: float) -> void:
	_anim_acc += dt
	if _anim_acc < 0.033 and gesture == _cur_anim:
		return
	_play(gesture if _ap.has_animation(gesture) else "Idle", 0.27, pace)
	_ap.advance(_anim_acc)
	_anim_acc = 0.0
