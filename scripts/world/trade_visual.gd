extends Node3D
## Pure presentation. The caravan, its escort and its deliveries are simulated
## by SettlementTrade even while the player commands a different planet.
const Resident := preload("res://scripts/world/native_resident.gd")
const Fauna := preload("res://scripts/world/native_fauna.gd")
const Detail := preload("res://scripts/world/static_detail.gd")
const PLOT := Vector2i(2,2)
const COLOURS := {
	"abydos":["175767","f7ce85","d69756"],
	"chulak":["842337","ffc471","90512b"],
	"cimmeria":["274868","a3d9ed","666371"]
}
var _time := 0.
var _last_level := -1
var _lead: MeshInstance3D
var _tail: MeshInstance3D
var _porter: Resident
var _badge: Label3D
var _sites: Array[Node3D] = []
var _staff: Array[Resident] = []
var _stone: Material
var _wood: Material
var _beam: Material
var _fabric: Material
var _border: Material
var _brass: Material
var _lamp: Material
var _mineral: Material

func build(z: PlanetZone,r: Dictionary) -> void:
	var dye: Array = COLOURS[z.id]
	_stone = Kit.tmat("trade_base_"+z.id,"sandstone" if z.id=="abydos" else "rock_grey",Color(dye[2]).lightened(.22),.4)
	_wood = Kit.mat("trade_planks",Color("9c6136"))
	_beam = Kit.mat("trade_beams",Color("48271b"))
	_fabric = Kit.tmat("trade_canvas_"+z.id,"canvas",Color(dye[0]),.53)
	_border = Kit.mat("trade_band_"+z.id,Color(dye[1]))
	_brass = Kit.mat("trade_brass",Color("d29148"),.36,.42)
	_lamp = Kit.mat("trade_lamp",Color("ffbd67"),.51,.11,Color("ff9933"),1.6)
	_mineral = Kit.mat("trade_ore",Color("196d6d"),.24,.56,Color("19eee5"),1.1)
	_lead = MeshInstance3D.new()
	_lead.mesh = Fauna.new().build("carrier")
	_tail = MeshInstance3D.new()
	_tail.mesh = _lead.mesh
	for animal: MeshInstance3D in [_lead,_tail]:
		add_child(animal)
		animal.visible = false
		_load(animal)
	_porter = _resident(z,1)
	_badge = Label3D.new()
	add_child(_badge)
	_badge.visible = false
	_badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_badge.fixed_size = true
	_badge.no_depth_test = true
	_badge.pixel_size = .001
	_badge.font = UiTheme.font_semi()
	_badge.font_size = 19
	_badge.outline_size = 7
	_badge.outline_modulate = Color("101924")
	expand(z,r)

func _resident(z: PlanetZone,variant: int) -> Resident:
	var person := Resident.new()
	add_child(person)
	person.prepare(z.id,variant,.17*variant)
	person.visible = false
	return person

func _load(animal: MeshInstance3D) -> void:
	var crate := Node3D.new()
	animal.add_child(crate)
	crate.position = Vector3(0,1.99,-.39)
	Kit.box(crate,Vector3(1.02,.43,.76),Vector3.ZERO,_wood)
	for sign_x: int in [-1,1]:
		Kit.box(crate,Vector3(.08,.48,.80),Vector3(.35*sign_x,0,0),_brass)
		Kit.box(crate,Vector3(1.08,.08,.84),Vector3(0,.19*sign_x,0),_beam)
	if animal==_lead:
		for i in 5:
			Kit.cyl(crate,.16,.38+.18*sin(i*3.7),Vector3(.18*i-.36,.25,.09*cos(i*2.)),_mineral,5,.5,Vector3(0,0,30-i*15))
	else:
		Kit.cyl(crate,.21,1.06,Vector3(0,.41,0),_fabric,12,1.,Vector3(0,0,90))
		for sign_x: int in [-1,1]:
			Kit.cyl(crate,.22,.08,Vector3(.35*sign_x,.41,0),_border,12,1.,Vector3(0,0,90))
	Detail.batch(crate)

func expand(z: PlanetZone,r: Dictionary) -> void:
	if r.level == _last_level:
		return
	for i in r.plots.size():
		if i < _sites.size():
			if i < _last_level or i >= r.level:
				continue
			_sites[i].free()
		var site := Node3D.new()
		add_child(site)
		site.position = z.footprint_center(r.plots[i],PLOT)
		site.visible = z.is_explored_at(site.position)
		if i >= _sites.size():
			_sites.push_back(site)
		else:
			_sites[i] = site
		Kit.box(site,Vector3(4.08,.86,4.08),Vector3(0,-.27,0),_stone)
		if i >= r.level:
			for j in 4:
				Kit.cyl(site,.16,2.86,Vector3(-.9+j*.34,.31,-1.),_wood,8,1.,Vector3(90,0,0))
			for j in 3:
				Kit.box(site,Vector3(.72,.43,.8),Vector3(.95,.37+j*.44,.21),_stone)
		else:
			if i == 0:
				_market(site)
			else:
				_hall(site,z.id)
			var host := _resident(z,i+2)
			host.position = site.position+Vector3(-.85,.16,1.57)
			host.rotation.y = .71
			_staff.append(host)
		Detail.batch(site)
	_last_level = r.level

func _market(n: Node3D) -> void:
	for x: float in [-1.76,1.76]:
		for d: float in [-1.52,1.52]:
			Kit.cyl(n,.104,3.07,Vector3(x,1.54,d),_beam,8)
			for h: float in [.41,2.58,3.04]:
				Kit.cyl(n,.126,.16,Vector3(x,h,d),_brass,8)
		Kit.box(n,Vector3(.18,.22,3.71),Vector3(x,2.74,0),_wood)
		Kit.cyl(n,.034,.39,Vector3(x*.82,2.80,1.42),_brass,6)
		Kit.cyl(n,.15,.41,Vector3(x*.82,2.44,1.42),_lamp,6,.66)
	for i in 9:
		var x := (i-4)*.5
		var cloth := _border if i in [1,7] else _fabric
		for side: float in [-1.,1.]:
			Kit.box(n,Vector3(.5,.105,2.27),Vector3(x,3.22,side*1.03),cloth,Vector3(21.*side,0,0))
			Kit.box(n,Vector3(.495,.29,.07),Vector3(x,2.69,side*2.08),cloth)
			Kit.box(n,Vector3(.49,.07,.08),Vector3(x,2.59,side*2.08),_border)
	Kit.box(n,Vector3(4.69,.15,.15),Vector3(0,3.56,0),_beam)
	Kit.box(n,Vector3(3.41,.88,1.06),Vector3(0,.61,.26),_wood)
	for h: float in [.32,.91,1.06]:
		Kit.box(n,Vector3(3.56,.094,1.18),Vector3(0,h,.26),_beam)
	for i in 4:
		var x := .78*i-1.17
		Kit.cyl(n,.22,.29,Vector3(x,1.26,.3),_brass,9,1.41)
		for j in 5:
			var goods := [_border,_mineral,_fabric,_wood][i] as Material
			Kit.sphere(n,.12,Vector3(x+.16*sin(j*1.6),1.47 if j<4 else 1.62,.3+.15*cos(j*1.6)),goods)

func _hall(n: Node3D,id: String) -> void:
	Kit.box(n,Vector3(3.67,3.42,3.05),Vector3(0,1.84,-.36),_stone)
	Kit.box(n,Vector3(1.16,2.36,.2),Vector3(0,1.36,1.19),_beam)
	for x: float in [-1.7,-.67,.67,1.7]:
		Kit.box(n,Vector3(.19,3.56,.23),Vector3(x,1.79,1.21),_beam)
	for h: float in [.47,2.62,3.48]:
		Kit.box(n,Vector3(3.88,.17,3.43),Vector3(0,h,-.31),_beam)
	for x: float in [-1.16,1.16]:
		Kit.box(n,Vector3(.58,1.07,.08),Vector3(x,1.72,1.2),_lamp)
		for a: float in [-.18,0.,.18]:
			Kit.box(n,Vector3(.08,1.3,.12),Vector3(x+a,1.72,1.3),_wood)
	Kit.box(n,Vector3(2.46,.13,1.29),Vector3(0,2.88,1.72),_fabric,Vector3(15,0,0))
	Kit.box(n,Vector3(2.46,.18,.14),Vector3(0,2.69,2.29),_border)
	Kit.box(n,Vector3(1.51,.026,.76),Vector3(0,.17,1.59),_fabric)
	for x: float in [-.64,.64]:
		Kit.box(n,Vector3(.067,.012,.76),Vector3(x,.186,1.59),_border)
	for x: float in [-1.16,1.16]:
		Kit.box(n,Vector3(.4,.4,.08),Vector3(x,2.94,1.24),_brass,Vector3(0,0,45))
		Kit.box(n,Vector3(.25,.25,.11),Vector3(x,2.94,1.26),_fabric,Vector3(0,0,45))
	for h: float in [.48,1.97]:
		Kit.box(n,Vector3(1.05,.08,.09),Vector3(0,h,1.31),_brass)
	if id=="abydos":
		Kit.box(n,Vector3(4.1,.36,3.57),Vector3(0,3.79,-.3),_stone)
		Kit.sphere(n,1.55,Vector3(0,3.89,-.29),_border,Vector3(1,.84,1))
		for i in 3:
			Kit.cyl(n,1.54-i*.025,.087,Vector3(0,3.98+i*.17,-.29),_brass,18)
	elif id=="chulak":
		var canopy := Kit.tmat("trade_roof_jaffa","canvas",Color("bc6f37"),.47)
		Kit.cyl(n,2.72,.16,Vector3(0,3.56,-.2),_beam,10)
		Kit.cyl(n,2.72,1.87,Vector3(0,4.57,-.2),canopy,10,.14)
		for i in 10:
			var a := float(i)*TAU/10.
			Kit.box(n,Vector3(.072,.091,3.07),Vector3(sin(a)*1.56,4.59,cos(a)*1.56-.2),_border,Vector3(38.6,rad_to_deg(a),0))
		for h in [.40,1.13]:
			var radius := 2.76-float(h)*1.25
			Kit.cyl(n,radius,.074,Vector3(0,3.64+h,-.2),_beam,10,1.-.09/radius)
		Kit.cyl(n,.49,.25,Vector3(0,5.55,-.2),_brass,10,.61)
	else:
		for d: float in [-1.,1.]:
			Kit.box(n,Vector3(3.04,.21,4.37),Vector3(1.04*d,4.41,-.28),_beam,Vector3(0,0,-43*d))
			Kit.box(n,Vector3(3.17,.16,4.55),Vector3(1.13*d,4.59,-.28),_border,Vector3(0,0,-43*d))
		Kit.box(n,Vector3(2.52,2.52,3.02),Vector3(0,3.55,-.36),_wood,Vector3(0,0,45))
		Kit.cyl(n,.41,.12,Vector3(0,4.04,1.22),_beam,12,1.,Vector3(90,0,0))
		Kit.cyl(n,.26,.14,Vector3(0,4.04,1.24),_brass,12,1.,Vector3(90,0,0))
		Kit.box(n,Vector3(.24,.26,5.03),Vector3(0,5.49,-.24),_beam)
	Kit.cyl(n,.095,1.16,Vector3(0,5.51,-.25),_brass,8,.71)
	Kit.sphere(n,.19,Vector3(0,6.09,-.25),_lamp)

# Retrace the actual waypoints. Offsetting a follower by a constant vector
# would cut through a building or leave the bridge whenever the leader turns.
func _follow(z: PlanetZone,r: Dictionary,body: Node3D,gap: float,dt: float) -> void:
	var last: Vector3 = r.pos
	body.visible = false
	for i in range(r.next-1,-1,-1):
		var prev: Vector3 = r.path[i]
		var d := prev.distance_to(last)
		if d >= gap:
			var p := z.snap(last.move_toward(prev,gap))
			if not z.pos_blocked(p):
				body.rotation.y = rotate_toward(body.rotation.y,atan2(last.x-prev.x,last.z-prev.z),5.*dt)
				body.position = p
				body.visible = true
			return
		last = prev
		gap -= d

func update_route(z: PlanetZone,r: Dictionary,dt: float) -> void:
	_time += dt
	for site: Node3D in _sites:
		site.visible = z.is_explored_at(site.position)
	for person: Resident in _staff:
		person.visible = z.is_visible_at(person.position)
		if person.visible:
			person.step(dt,"Idle_Talking" if sin(_time*.79)>0 else "Interact",.89)
	_lead.visible = z.is_visible_at(r.pos) or r.cargo > 0
	_tail.visible = false
	_porter.visible = false
	_badge.visible = false
	if not _lead.visible:
		return
	var moving: bool = r.wait <= 0 and r.delay<=0 and r.status=="" and not r.blocked
	var gait := 1. if moving else 0.
	_lead.position = r.pos
	_lead.rotation.y = rotate_toward(_lead.rotation.y,r.heading,4.8*dt)
	_lead.set_instance_shader_parameter(&"motion",Vector3(r.phase,gait,_time))
	_follow(z,r,_porter,2.48,dt)
	_follow(z,r,_tail,5.66,dt)
	_tail.set_instance_shader_parameter(&"motion",Vector3(r.phase+1.67,gait,_time))
	if _porter.visible:
		var jog: bool = r.speed>2.12
		var pace := clampf(r.speed/(3.1 if jog else 1.35),.74,1.6) if moving else .96
		_porter.step(dt,("Jog_Fwd" if jog else "Walk") if moving else "Idle",pace)
	if r.cargo <= 0:
		return
	_badge.visible = true
	_badge.position = r.pos+Vector3.UP*3.72
	_badge.modulate = Color("ffab71")
	if r.status!="":
		_badge.text = "Blocus"
	elif r.delay > 0.:
		_badge.text = "Escorte · %d s" % ceili(25.-r.delay)
	elif r.blocked:
		_badge.text = "Route barrée"
	else:
		_badge.modulate = Color("7effe3") if r.escort else Color("f9d391")
		_badge.text = "Convoi · %d Nq" % r.cargo if r.wait<=0 else "Halte"
