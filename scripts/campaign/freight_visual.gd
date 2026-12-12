extends Node3D
## Lighter than a unit. All mesh parts share the motion of the levitating hull.
const Detail := preload("res://scripts/world/static_detail.gd")
var _hull := Node3D.new()
var _label := Label3D.new()

func setup(z: PlanetZone) -> void:
	name = "BargeDeNaquadah"
	z.decor.add_child(self)
	add_child(_hull)
	var indigo := Kit.mat("barge_indigo",Color("#27304c"),.36,.58)
	var brass := Kit.mat("barge_brass",Color("#b57733"),.46,.68)
	var gilt := Kit.mat("barge_gold",Color("#ffca6e"),.34,.52)
	var heat := Kit.unshaded("barge_heat",Color("#ff8533"),2.35)
	var blue := Kit.unshaded("barge_ion",Color("#3cdaff"),2.3)
	var ore := Kit.mat("barge_ore",Color("#4eefd9"),.24,.44,Color("#09bdb2"),1.35)
	var jade := Kit.mat("barge_darkore",Color("#0b817f"),.26,.29,Color("#04b4b6"),.48)
	# Prow faces local -Z. Dark enamel and gold flanges leave the open ore hold visible from above.
	Kit.pyramid(_hull,3.12,.55,4.65,Vector3(0,1.,0),brass,.82)
	Kit.pyramid(_hull,3.16,.18,4.68,Vector3(0,1.26,0),gilt,.96)
	Kit.box(_hull,Vector3(2.86,.33,4.23),Vector3(0,1.47,0),indigo)
	for s: float in [-1.,1.]:
		Kit.box(_hull,Vector3(.49,.53,4.52),Vector3(1.65*s,1.14,0),indigo)
		Kit.box(_hull,Vector3(.4,.085,4.48),Vector3(1.71*s,1.15,0),heat)
		Kit.box(_hull,Vector3(.51,.16,4.55),Vector3(1.65*s,1.49,0),gilt)
		Kit.box(_hull,Vector3(.33,.13,3.85),Vector3(1.65*s,.82,0),blue)
		Kit.box(_hull,Vector3(.38,.41,1.24),Vector3(1.65*s,1.62,-2.49),brass,Vector3(41,0,0))
		Kit.cyl(_hull,.27,1.45,Vector3(1.65*s,2.,2.16),gilt,4,.12,Vector3(26,45,0))
		for i in 5:
			Kit.box(_hull,Vector3(.36,.13,.23),Vector3(1.65*s,1.56,-1.65+i*.45),brass,Vector3(0,s*15.,0))
		Kit.cyl(_hull,.47,.36,Vector3(0,.66,s*1.15),indigo,12,1.5)
		Kit.cyl(_hull,.47,.13,Vector3(0,.49,s*1.15),blue)
	# Two reinforced baskets holding dark and luminous naquadah crystals.
	for j in 2:
		var p := Vector3(0,1.66,-.56 + 1.7*j)
		Kit.box(_hull,Vector3(2.39,.75,1.48),p,brass)
		Kit.box(_hull,Vector3(2.46,.45,1.57),p,indigo)
		Kit.box(_hull,Vector3(2.51,.115,1.62),p+Vector3.UP*.38,gilt)
		Kit.box(_hull,Vector3(2.19,.1,1.31),p+Vector3.UP*.41,indigo)
		for s: float in [-1.,1.]:
			Kit.box(_hull,Vector3(.15,.57,1.62),p+Vector3(.85*s,0,0),gilt)
		for i in 7:
			var a := float(i)*2.4
			var h := 1.47 if i==0 else .68+.48*absf(sin(4.1*i+j))
			var q := p+Vector3(.77*sin(a),.33+.28*h,.43*cos(a))
			Kit.cyl(_hull,.36,h,q,ore if (i+j)%3!=0 else jade,5,.15,Vector3(28.*cos(a),45.*i,-31.*sin(a)))
	Kit.torus(_hull,.47,.59,Vector3(0,2.05,-2.06),gilt,Vector3(72,0,0),24)
	Kit.sphere(_hull,.32,Vector3(0,2.05,-2.06),heat)
	Detail.batch(_hull)
	Kit.omni(_hull,Vector3.UP*.45,Color("#2eb4ff"),1.36,3.2)
	_label.font = UiTheme.font_semi()
	_label.font_size = 18
	_label.outline_size = 7
	_label.outline_modulate = Color("#081326")
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.fixed_size = true
	_label.pixel_size = .001
	_label.position = Vector3.UP*4.1
	_label.visibility_range_end = 165.
	add_child(_label)
	hide()

func refresh(point: Vector3, angle: float, count: int, fraction: float, dt: float) -> void:
	position = point
	_hull.position.y = .15*sin(3.*GameState.time)
	_hull.rotation.y = lerp_angle(_hull.rotation.y,angle,clampf(dt*5.,0.,1.)) if visible else angle
	var label := "CONVOI  •  %d JAFFAS" % count if count > 1 else "CONVOI  •  1 JAFFA"
	if count==0:
		label = "SAISIR  +75" if fraction<=0. else "SAISIE  %d %%" % floori(fraction*100.)
	_label.modulate = Color("#ffd98a") if count else Color("#75ffec")
	if _label.text != label: _label.text = label
	show()
