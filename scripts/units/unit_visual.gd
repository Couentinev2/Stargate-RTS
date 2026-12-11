class_name UnitVisual
extends Node3D
## Stylised procedural unit models with procedural animation (walk, work, recoil, hit, death).

var body: Node3D
var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var weapon: Node3D
var flash: MeshInstance3D
var carry: MeshInstance3D
var humanoid: bool = true
var wheels: Array = []
var _walk: float = 0.0
var _recoil: float = 0.0
var _hit: float = 0.0
var _work: float = 0.0
var _flash_t: float = 0.0
var _dead: bool = false
var _base_scale: float = 1.35
var _type: String = ""
var _arm_rest: float = -1.0

func build(type: String, faction: String) -> void:
	_type = type
	body = Node3D.new()
	add_child(body)
	match type:
		"glider": _build_glider()
		"malp": _build_malp()
		_: _build_humanoid(type)
	scale = Vector3.ONE * _base_scale

func _pivot(parent: Node3D, p: Vector3) -> Node3D:
	var n: Node3D = Node3D.new()
	n.position = p
	parent.add_child(n)
	return n

func _build_humanoid(type: String) -> void:
	var skin: Material = Kit.mat("u_skin", Color(0.82, 0.62, 0.48), 0.7)
	var uniform: Material
	var vest: Material
	var trousers: Material
	var bulk: float = 1.0
	match type:
		"engineer":
			uniform = Kit.mat("u_olive", Color(0.3, 0.36, 0.2), 0.85)
			vest = Kit.mat("u_tan", Color(0.66, 0.55, 0.36), 0.85)
			trousers = uniform
		"rifleman":
			uniform = Kit.mat("u_olive", Color(0.3, 0.36, 0.2), 0.85)
			vest = Kit.mat("u_black", Color(0.08, 0.09, 0.1), 0.7)
			trousers = uniform
		"heavy":
			uniform = Kit.mat("u_olive_dk", Color(0.22, 0.27, 0.17), 0.85)
			vest = Kit.mat("u_black", Color(0.08, 0.09, 0.1), 0.7)
			trousers = uniform
			bulk = 1.22
		"missile":
			uniform = Kit.mat("u_olive", Color(0.3, 0.36, 0.2), 0.85)
			vest = Kit.mat("u_blue", Color(0.16, 0.3, 0.6), 0.7)
			trousers = uniform
		"slave":
			uniform = Kit.mat("u_robe", Color(0.6, 0.5, 0.36), 0.95)
			vest = uniform
			trousers = Kit.mat("u_robe_dk", Color(0.42, 0.34, 0.24), 0.95)
		"militia":
			uniform = Kit.mat("u_abydos", Color(0.82, 0.72, 0.52), 0.95)
			vest = Kit.mat("u_abydos_dk", Color(0.5, 0.36, 0.22), 0.95)
			trousers = uniform
		"jaffa":
			uniform = Kit.mat("u_mail", Color(0.42, 0.44, 0.48), 0.35, 0.85)
			vest = Kit.mat("u_bronze", Color(0.62, 0.42, 0.16), 0.35, 0.9)
			trousers = Kit.mat("u_jaffa_cloth", Color(0.2, 0.17, 0.15), 0.9)
		_: # serpent
			uniform = Kit.mat("u_steel_dk", Color(0.16, 0.17, 0.2), 0.3, 0.9)
			vest = Kit.mat("u_gold", Color(0.95, 0.72, 0.22), 0.25, 1.0)
			trousers = Kit.mat("u_steel_dk", Color(0.16, 0.17, 0.2), 0.3, 0.9)
			bulk = 1.18
	var boots: Material = Kit.mat("u_boots", Color(0.07, 0.06, 0.05), 0.8)
	# legs
	leg_l = _pivot(body, Vector3(-0.13 * bulk, 0.85, 0))
	leg_r = _pivot(body, Vector3(0.13 * bulk, 0.85, 0))
	for leg: Node3D in [leg_l, leg_r]:
		Kit.box(leg, Vector3(0.2 * bulk, 0.62, 0.22 * bulk), Vector3(0, -0.34, 0), trousers)
		Kit.box(leg, Vector3(0.21 * bulk, 0.22, 0.3 * bulk), Vector3(0, -0.74, 0.04), boots)
	# torso
	Kit.box(body, Vector3(0.5 * bulk, 0.6, 0.28 * bulk), Vector3(0, 1.17, 0), uniform)
	Kit.box(body, Vector3(0.54 * bulk, 0.4, 0.33 * bulk), Vector3(0, 1.22, 0), vest)
	# arms
	arm_l = _pivot(body, Vector3(-0.33 * bulk, 1.42, 0))
	arm_r = _pivot(body, Vector3(0.33 * bulk, 1.42, 0))
	for arm: Node3D in [arm_l, arm_r]:
		Kit.box(arm, Vector3(0.14 * bulk, 0.52, 0.15 * bulk), Vector3(0, -0.24, 0), uniform)
		Kit.sphere(arm, 0.08, Vector3(0, -0.53, 0), skin)
	# head
	Kit.sphere(body, 0.17, Vector3(0, 1.66, 0), skin)
	weapon = _pivot(body, Vector3(0.2 * bulk, 1.2, 0.25))
	var gun: Material = Kit.mat("u_gun", Color(0.06, 0.06, 0.07), 0.45, 0.6)
	match type:
		"engineer":
			Kit.sphere(body, 0.2, Vector3(0, 1.74, 0), Kit.mat("u_hardhat", Color(0.95, 0.72, 0.1), 0.5), Vector3(1.0, 0.62, 1.1))
			Kit.box(body, Vector3(0.36, 0.42, 0.18), Vector3(0, 1.2, -0.24), Kit.mat("u_pack", Color(0.4, 0.34, 0.2), 0.9))
			Kit.box(weapon, Vector3(0.06, 0.12, 0.22), Vector3(0, 0, 0.1), gun)
			Kit.cyl(body, 0.03, 0.7, Vector3(-0.2, 1.5, -0.26), Kit.mat("u_tool", Color(0.5, 0.5, 0.52), 0.4, 0.8), 5, 1.0, Vector3(0, 0, 20))
			_arm_rest = -0.5
		"rifleman":
			Kit.sphere(body, 0.2, Vector3(0, 1.72, 0), Kit.mat("u_helmet", Color(0.2, 0.26, 0.15), 0.7), Vector3(1.05, 0.72, 1.15))
			Kit.box(body, Vector3(0.12, 0.1, 0.02), Vector3(-0.38, 1.42, 0.02), Kit.mat("u_blue", Color(0.16, 0.3, 0.6), 0.7))
			Kit.box(weapon, Vector3(0.07, 0.11, 0.5), Vector3(0, 0, 0.2), gun)
			Kit.box(weapon, Vector3(0.05, 0.2, 0.07), Vector3(0, -0.13, 0.22), gun)
			Kit.box(body, Vector3(0.3, 0.3, 0.14), Vector3(0, 1.22, -0.22), Kit.mat("u_pack", Color(0.4, 0.34, 0.2), 0.9))
		"heavy":
			Kit.sphere(body, 0.21, Vector3(0, 1.72, 0), Kit.mat("u_helmet_blk", Color(0.1, 0.11, 0.1), 0.6), Vector3(1.05, 0.72, 1.15))
			Kit.box(weapon, Vector3(0.11, 0.15, 0.95), Vector3(0, -0.05, 0.3), gun)
			Kit.cyl(weapon, 0.035, 0.5, Vector3(0, -0.02, 0.95), gun, 6, 1.0, Vector3(90, 0, 0))
			Kit.box(weapon, Vector3(0.2, 0.2, 0.16), Vector3(-0.14, -0.14, 0.25), Kit.mat("u_ammo", Color(0.3, 0.32, 0.18), 0.7))
			Kit.box(body, Vector3(0.44, 0.5, 0.24), Vector3(0, 1.22, -0.3), Kit.mat("u_pack_dk", Color(0.2, 0.22, 0.16), 0.9))
			Kit.box(body, Vector3(0.6, 0.1, 0.36), Vector3(0, 1.0, 0), Kit.mat("u_belt", Color(0.75, 0.62, 0.2), 0.5, 0.6))
		"missile":
			Kit.sphere(body, 0.2, Vector3(0, 1.72, 0), Kit.mat("u_helmet", Color(0.2, 0.26, 0.15), 0.7), Vector3(1.05, 0.72, 1.15))
			Kit.box(body, Vector3(0.42, 0.05, 0.44), Vector3(0, 1.76, 0), Kit.mat("u_blue", Color(0.16, 0.3, 0.6), 0.7))
			weapon.position = Vector3(0.3, 1.62, 0.0)
			Kit.cyl(weapon, 0.1, 1.5, Vector3(0, 0, 0.1), Kit.mat("u_tube", Color(0.24, 0.3, 0.18), 0.6), 8, 1.0, Vector3(90, 0, 0))
			Kit.cyl(weapon, 0.13, 0.25, Vector3(0, 0, 0.8), gun, 8, 1.0, Vector3(90, 0, 0))
			Kit.box(weapon, Vector3(0.08, 0.16, 0.2), Vector3(0, -0.12, 0.3), gun)
			_arm_rest = -2.2
		"slave":
			Kit.cyl(body, 0.34, 0.75, Vector3(0, 0.78, 0), uniform, 8, 0.7)
			Kit.sphere(body, 0.19, Vector3(0, 1.7, -0.02), Kit.mat("u_wrap", Color(0.75, 0.68, 0.55), 0.95), Vector3(1.0, 0.7, 1.0))
			Kit.cyl(body, 0.2, 0.26, Vector3(0, 1.25, -0.26), Kit.mat("u_basket", Color(0.5, 0.36, 0.16), 0.95), 8, 1.3)
			weapon.visible = false
			_arm_rest = -0.25
		"militia":
			Kit.cyl(body, 0.36, 0.8, Vector3(0, 0.8, 0), uniform, 8, 0.7)
			Kit.sphere(body, 0.21, Vector3(0, 1.7, -0.02), Kit.mat("u_wrap", Color(0.75, 0.68, 0.55), 0.95), Vector3(1.05, 0.85, 1.05))
			_staff(weapon)
		"jaffa":
			Kit.sphere(body, 0.175, Vector3(0, 1.68, -0.02), Kit.mat("u_skin_dk", Color(0.5, 0.36, 0.26), 0.7))
			Kit.sphere(body, 0.05, Vector3(0, 1.72, 0.15), Kit.mat("u_gold", Color(0.95, 0.72, 0.22), 0.25, 1.0))
			for sx: float in [-0.36, 0.36]:
				Kit.sphere(body, 0.17, Vector3(sx, 1.46, 0), vest, Vector3(1.1, 0.7, 1.2))
			Kit.box(body, Vector3(0.46, 0.4, 0.05), Vector3(0, 0.82, -0.16), trousers)
			_staff(weapon)
		_:
			# Serpent Guard: tall cobra helmet with glowing eyes, gold collar, cape
			var helm: Material = Kit.mat("u_gold", Color(0.95, 0.72, 0.22), 0.25, 1.0)
			Kit.sphere(body, 0.26, Vector3(0, 1.74, 0.0), helm, Vector3(0.95, 1.25, 1.0))
			Kit.box(body, Vector3(0.22, 0.26, 0.42), Vector3(0, 1.9, 0.22), helm, Vector3(-28, 0, 0))
			Kit.sphere(body, 0.36, Vector3(0, 1.82, -0.12), uniform, Vector3(1.25, 1.2, 0.35))
			var eye: Material = Kit.mat("u_eye", Color(1, 0.2, 0.05), 0.3, 0.0, Color(1.0, 0.25, 0.05), 4.0)
			for sx: float in [-0.08, 0.08]:
				Kit.sphere(body, 0.035, Vector3(sx, 1.96, 0.36), eye)
			for sx: float in [-0.38, 0.38]:
				Kit.sphere(body, 0.2, Vector3(sx, 1.46, 0), helm, Vector3(1.15, 0.7, 1.25))
			Kit.box(body, Vector3(0.6, 0.16, 0.36), Vector3(0, 1.5, 0), helm)
			Kit.box(body, Vector3(0.56, 0.95, 0.05), Vector3(0, 1.0, -0.2), Kit.mat("u_cape", Color(0.4, 0.06, 0.05), 0.9), Vector3(6, 0, 0))
			_staff(weapon)
	# muzzle flash
	flash = Kit.sphere(weapon, 0.16, Vector3(0, 0, 1.0 if type in ["heavy", "missile"] else 0.55), Kit.unshaded("fx_muzzle", Color(1.0, 0.85, 0.4), 3.0), Vector3(1, 1, 2.2))
	if type in ["jaffa", "serpent", "militia"]:
		flash.position = Vector3(0, 0.15, 1.15)
		flash.material_override = Kit.unshaded("fx_muzzle_staff", Color(1.0, 0.5, 0.1), 3.5)
	flash.visible = false
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	carry = Kit.box(body, Vector3(0.34, 0.3, 0.3), Vector3(0, 1.3, -0.36), Kit.mat("u_carry", Color(0.75, 0.6, 0.3), 0.8))
	carry.visible = false
	arm_l.rotation.x = _arm_rest
	arm_r.rotation.x = _arm_rest

func _staff(w: Node3D) -> void:
	var shaft: Material = Kit.mat("u_staff", Color(0.3, 0.24, 0.14), 0.4, 0.7)
	var head: Material = Kit.mat("u_staff_head", Color(0.6, 0.45, 0.2), 0.3, 0.9)
	w.position = Vector3(0.36, 1.2, 0.2)
	Kit.cyl(w, 0.035, 2.3, Vector3(0, 0.1, 0.1), shaft, 6, 1.0, Vector3(72, 0, 0))
	Kit.sphere(w, 0.1, Vector3(0, 0.45, 1.15), head, Vector3(1, 1, 2.4))
	Kit.sphere(w, 0.08, Vector3(0, -0.25, -0.95), head, Vector3(1, 1, 1.6))
	_arm_rest = -0.9

func _build_glider() -> void:
	humanoid = false
	_base_scale = 1.0
	var hull: Material = Kit.mat("g_hull", Color(0.2, 0.19, 0.2), 0.3, 0.9)
	var gold: Material = Kit.mat("u_gold", Color(0.95, 0.72, 0.22), 0.25, 1.0)
	var glow: Material = Kit.mat("g_engine", Color(1.0, 0.5, 0.1), 0.3, 0.0, Color(1.0, 0.45, 0.1), 5.0)
	Kit.sphere(body, 0.8, Vector3(0, 0, 0.2), hull, Vector3(0.8, 0.5, 2.4))
	Kit.sphere(body, 0.45, Vector3(0, 0.25, 0.9), Kit.mat("g_canopy", Color(0.5, 0.35, 0.1), 0.1, 0.9, Color(1.0, 0.6, 0.2), 0.4), Vector3(0.8, 0.6, 1.5))
	# crescent wings that sweep forward and droop
	for sx: float in [-1.0, 1.0]:
		var w1: MeshInstance3D = Kit.box(body, Vector3(2.4, 0.16, 1.5), Vector3(sx * 1.5, -0.1, -0.2), hull, Vector3(0, sx * -18.0, sx * -14.0))
		var w2: MeshInstance3D = Kit.box(body, Vector3(1.9, 0.13, 1.0), Vector3(sx * 3.2, -0.85, 0.5), hull, Vector3(0, sx * -42.0, sx * -38.0))
		Kit.box(body, Vector3(2.3, 0.05, 0.3), Vector3(sx * 1.5, 0.0, 0.5), gold, Vector3(0, sx * -18.0, sx * -14.0))
		Kit.cyl(body, 0.09, 1.4, Vector3(sx * 0.7, -0.3, 1.5), gold, 6, 1.0, Vector3(90, 0, 0))
		Kit.sphere(body, 0.28, Vector3(sx * 0.55, 0, -1.6), glow, Vector3(1, 1, 0.8))
	weapon = _pivot(body, Vector3(0, -0.3, 2.0))
	flash = Kit.sphere(weapon, 0.3, Vector3(0, 0, 0.3), Kit.unshaded("fx_muzzle_staff", Color(1.0, 0.5, 0.1), 3.5), Vector3(1, 1, 2.0))
	flash.visible = false
	Kit.omni(body, Vector3(0, 0, -2.0), Color(1.0, 0.5, 0.15), 1.5, 6.0)

func _build_malp() -> void:
	humanoid = false
	_base_scale = 1.0
	var grey: Material = Kit.mat("m_grey", Color(0.45, 0.47, 0.44), 0.6, 0.5)
	var dark: Material = Kit.mat("u_boots", Color(0.07, 0.06, 0.05), 0.8)
	Kit.box(body, Vector3(1.3, 0.45, 2.2), Vector3(0, 0.7, 0), grey)
	Kit.box(body, Vector3(1.0, 0.3, 1.2), Vector3(0, 1.05, -0.3), Kit.mat("u_olive", Color(0.3, 0.36, 0.2), 0.85))
	for i: int in 3:
		for sx: float in [-0.75, 0.75]:
			var w: MeshInstance3D = Kit.cyl(body, 0.36, 0.26, Vector3(sx, 0.36, -0.8 + float(i) * 0.8), dark, 10, 1.0, Vector3(0, 0, 90))
			wheels.append(w)
	Kit.cyl(body, 0.05, 1.3, Vector3(0.3, 1.8, 0.5), grey, 6)
	Kit.box(body, Vector3(0.4, 0.26, 0.3), Vector3(0.3, 2.5, 0.55), dark)
	Kit.sphere(body, 0.07, Vector3(0.3, 2.5, 0.72), Kit.mat("m_lens", Color(0.2, 0.5, 1.0), 0.1, 0.0, Color(0.3, 0.6, 1.0), 2.0))
	Kit.cyl(body, 0.4, 0.1, Vector3(-0.35, 1.5, -0.5), grey, 10, 0.3, Vector3(40, 0, 0))
	Kit.sphere(body, 0.09, Vector3(-0.4, 1.3, 0.9), Kit.mat("m_strobe", Color(1, 0.7, 0.1), 0.3, 0.0, Color(1.0, 0.7, 0.1), 3.0))

# ------------------------------------------------------------------ animation

func animate(dt: float, moving: bool, carrying: bool) -> void:
	if _dead:
		return
	if _flash_t > 0.0:
		_flash_t -= dt
		if _flash_t <= 0.0 and flash != null:
			flash.visible = false
	_recoil = maxf(0.0, _recoil - dt * 6.0)
	_hit = maxf(0.0, _hit - dt * 5.0)
	var s: float = _base_scale * (1.0 + _hit * 0.12)
	scale = Vector3(s, s, s)
	if not humanoid:
		if _type == "glider":
			body.rotation.z = lerpf(body.rotation.z, 0.0, dt * 3.0)
			body.position.y = sin(Time.get_ticks_msec() * 0.003 + float(get_instance_id() % 10)) * 0.25
		elif moving:
			for w: MeshInstance3D in wheels:
				w.rotate_object_local(Vector3.UP, dt * 6.0)
		return
	if carry != null:
		carry.visible = carrying
	if moving:
		_walk += dt * 9.0
		var sw: float = sin(_walk) * 0.65
		leg_l.rotation.x = sw
		leg_r.rotation.x = -sw
		arm_l.rotation.x = _arm_rest - sw * 0.25
		body.position.y = absf(cos(_walk)) * 0.05
	else:
		leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, dt * 10.0)
		leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.0, dt * 10.0)
		body.position.y = lerpf(body.position.y, 0.0, dt * 10.0)
		if _work > 0.0:
			_work -= dt
			var c: float = sin(Time.get_ticks_msec() * 0.012) * 0.9
			arm_r.rotation.x = -1.4 + c
			arm_l.rotation.x = -1.2 - c * 0.5
			body.rotation.x = 0.12 + c * 0.06
		else:
			arm_r.rotation.x = lerpf(arm_r.rotation.x, _arm_rest, dt * 10.0)
			arm_l.rotation.x = lerpf(arm_l.rotation.x, _arm_rest, dt * 10.0)
			body.rotation.x = lerpf(body.rotation.x, 0.0, dt * 8.0)
	if weapon != null:
		weapon.position.z = (0.25 if _type != "missile" else 0.0) - _recoil * 0.14
	body.rotation.x = body.rotation.x - _recoil * 0.02

func work(_dt: float) -> void:
	_work = 0.25

func fire() -> void:
	_recoil = 1.0
	if flash != null:
		flash.visible = true
		_flash_t = 0.07

func hit() -> void:
	_hit = 1.0

func bank(amount: float) -> void:
	if body != null:
		body.rotation.z = amount

func die(air: bool) -> void:
	if _dead:
		return
	_dead = true
	if flash != null:
		flash.visible = false
	var tw: Tween = create_tween()
	if air:
		tw.set_parallel(true)
		tw.tween_property(self, "position:y", position.y - 9.0, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(self, "rotation:z", 2.5, 0.9)
		tw.tween_property(self, "scale", Vector3.ONE * 0.3, 0.9)
	else:
		var dir: float = -1.0 if randf() < 0.75 else 1.0
		tw.tween_property(self, "rotation:x", dir * PI * 0.5, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(self, "position:y", 0.22, 0.45)
		tw.tween_interval(2.8)
		tw.tween_property(self, "position:y", -1.2, 1.0)
