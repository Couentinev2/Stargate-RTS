extends "res://scripts/units/expedition_gear.gd"

const ROLES := {
	"sg_lead": [Color("354854"),Color("f39c41")],
	"sg_scholar": [Color("ac9163"),Color("efca71")],
	"sg_medic": [Color("426b6e"),Color("52ddcc")],
	"sg_scout": [Color("334759"),Color("81c8ef")],
	"sg_general": [Color("23354f"),Color("edc376")],
	"archaeologist": [Color("686956"),Color("dbb36d")]
}

static func dress(mount: Callable, kind: String) -> void:
	var coat: Color=ROLES[kind][0]
	var trim: Color=ROLES[kind][1]
	var head: Node3D=mount.call("Head")
	var chest: Node3D=mount.call("spine_03")
	var collar: Node3D=mount.call("neck_01")
	var belt: Node3D=mount.call("pelvis")
	var command:=kind=="sg_general"
	if command:
		_service(mount,chest,head,coat,trim)
		return
	_boots(mount,coat,false,STRAP)
	_shell(chest,STRAP,[[-19,17,14],[-4,19,15.4],[8,19.5,15,-2],[15,19,14,-2],[19,15,12,-3],[22,11,9,-3]],false,12,.71)
	_shell(mount.call("spine_01"),coat,[[-2,17,13],[10,16.5,14],[15,17.5,13]],false,12,.74)
	_shell(belt,BLACK,[[4,18.7,14],[11,18.2,14]],false,12,.77)
	_pad(belt,Vector3(6.5,5,2),Vector3(0,7.5,14),STEEL,Vector3.ZERO,true)
	_pad(belt,Vector3(4,3,1.5),Vector3(0,7.5,14.7),BLACK)
	var field:=kind in ["sg_scholar","archaeologist"]
	var lapel:=Color("885436") if field else (Color("a4c7c0") if kind=="sg_medic" else coat.lightened(.07))
	_shell(collar,lapel,[[-6,13,12],[-1,12,11,0,0,-2.],[4,10.2,9.3,0,0,-1.],[6,9.7,8.5,0,0,-1.]],false,14)
	_shell(collar,lapel.darkened(.21),[[4,10.4,9.6,0,0,-1],[5,10.3,9.4,0,0,-1]],false,14)
	_shell(chest,coat,[[-16,18.1,14.5],[-7,19.5,15.8],[5,20.5,16,-1],[13,19.4,14.2,-2],[17,16.8,11.4,-3]],false,12,.71)
	for s: float in SIDES:
		# Pedestrian expedition kit rests on the collarbones and the thighs.
		_pad(chest,Vector3(5,23,4),Vector3(s*11.5,7,10.5),STRAP,Vector3(-14,0,0))
		_pad(chest,Vector3(5.4,5.8,20),Vector3(s*11.7,18,-2),STRAP,Vector3(6,0,0))
		_pad(chest,Vector3(5.5,3.8,4.3),Vector3(s*11.5,11,9.8),trim,Vector3(-14,0,0))
		_pad(belt,Vector3(7,10,8),Vector3(16*s,8,5),STRAP)
		var thigh:=_limb(mount,"thigh",s)
		_pad(thigh,Vector3(6,15,14),Vector3(10*s,-19,0),coat)
		_pad(thigh,Vector3(6,5,14.6),Vector3(10.8*s,-14,0),coat.lightened(.05))
		_box(thigh,Vector3(2,5,2.2),Vector3(13*s,-16,0),BLACK)
		var arm:=_limb(mount,"upperarm",s)
		var turn:=Vector3(0,0,90.*s)
		_shell(arm,coat,[[-10,6.9,7.6],[-7,8.4,8.3],[1,9.5,9.5],[8,9.6,9.2],[12,7,7.1]],false,12,.89,Vector3(s*8.5,0,0),turn)
		_shell(arm,trim,[[-2.1,8.2,8.6],[2.1,8.6,8.9]],false,12,.94,Vector3(s*16.2,0,0),turn)
		_disc(arm,Vector3(8*s,9,0),5.4,1.6,BLACK,false,Vector3.ZERO)
		_disc(arm,Vector3(8*s,9.8,0),4.65,1,trim,false,Vector3.ZERO)
		if kind=="sg_medic":
			_box(arm,Vector3(6,.7,2),Vector3(8*s,10.2,0),BONE)
			_box(arm,Vector3(2,.7,6),Vector3(8*s,10.2,0),BONE)
		else:
			_disc(arm,Vector3(8*s,10.2,0),3.8,.8,STRAP,false,Vector3.ZERO)
			for direction: float in SIDES:
				_box(arm,Vector3(5,.9,.8),Vector3(8*s,10.6,1.4*direction),BONE,Vector3(0,direction*34*s,0))
		var cuff:=_limb(mount,"lowerarm",s)
		_shell(cuff,BLACK,[[-1.9,4.3,4.9],[1.9,4.7,5.1]],false,10,.95,Vector3(s*23,.4,2.4),turn)
	_pad(chest,Vector3(29,18,4),Vector3(0,-5,14),STRAP)
	_pad(chest,Vector3(11,3.4,1.5),Vector3(2,5.4,15.4),BLACK)
	_box(chest,Vector3(8,1.3,.9),Vector3(2,5.4,16.15),trim)
	for i in 3:
		var x:=(i-1)*9.
		_pad(chest,Vector3(8.2,13,4.7),Vector3(x,-8.5,17),lapel.darkened(.14))
		_pad(chest,Vector3(8.5,5,2.4),Vector3(x,-4,19),lapel)
		_box(chest,Vector3(2.4,7,1.1),Vector3(x,-7,20),STRAP)
		_box(chest,Vector3(2.5,1.6,1.4),Vector3(x,-9.4,20),STEEL)
	match kind:
		"sg_lead":
			_command(head,chest,trim)
		"sg_scholar","archaeologist":
			_dig(head,chest,belt,kind=="sg_scholar",trim)
		"sg_medic":
			_medic(head,chest,trim)
		"sg_scout":
			_recon(head,chest,trim)


static func _earpiece(head: Node3D) -> void:
	_pad(head,Vector3(3.3,6,5),Vector3(9.3,8.4,1.),BLACK)
	_disc(head,Vector3(10.8,8.4,1),2.1,.6,STEEL,true,Vector3(0,0,90))
	_rod(head,Vector3(10,8,2),Vector3(9,5,9),.33,STRAP)
	_rod(head,Vector3(9,5,9),Vector3(6,3,12),.34,BLACK)
	_pad(head,Vector3(2.4,1.65,1.5),Vector3(5,3,12),STRAP)

static func _command(head: Node3D, chest: Node3D, trim: Color) -> void:
	# Asymmetric beret, embroidered compass and a tucked auburn braid.
	var hair:=Color("683423")
	_shell(head,hair,[[-2,2,2,-12],[3,4,4,-11],[7,5,5,-9],[12,5,6,-6]],false,10)
	for i in 3:
		_shell(head,hair.darkened(.12*i),[[-3,2,2],[0,3.7,3],[3,2.9,2.9]],false,8,.93,Vector3(sin(i)*1.2,-i*3,-12))
	var cap:=Color("9d3f27")
	_shell(head,BLACK,[[12,9,11,.75,0,1],[14,9.3,11.5,.75,0,1]],false,18)
	_shell(head,cap,[[13.6,9.3,11.4,.65,0,1],[15.2,12.8,12.2,.5,-1.5,1.2,2.6],[17.7,13.1,12,.5,-1.5,.9,2.6],[21,9.8,10,0,-.25,1,1.4],[22.8,4,4,.4,0,.6,.4]],false,18)
	_disc(head,Vector3(3.2,17.8,12.1),2.9,.6,trim,true)
	_disc(head,Vector3(3.2,17.8,12.45),2.2,.6,STRAP)
	for s: float in SIDES:
		_rod(head,Vector3(3.2,19,13),Vector3(3.2+s*1.3,16.8,13),.37,trim)
	_earpiece(head)
	_pack(chest,"sg_lead",1,Color("405561"),trim)
	_pad(chest,Vector3(9,15,7),Vector3(-16,7,-23),STRAP)
	_rod(chest,Vector3(-15,12,-23),Vector3(-15,29,-23),.66,BLACK)
	_pad(chest,Vector3(6,7,3),Vector3(-10,5,15),BLACK)
	for i in 3:
		_box(chest,Vector3(4,.7,.7),Vector3(-10,4+i*1.2,16.6),STEEL)
	for i in 2:
		for s: float in SIDES:
			_box(chest,Vector3(9,2.1,1.2),Vector3(3.6*s,7.2+i*4,-32.4),trim,Vector3(0,0,27*s))

static func _dig(head: Node3D, chest: Node3D, belt: Node3D, chief: bool, trim: Color) -> void:
	# Folded brim, survey roll, satchel and a side tube for paper rubbings.
	var felt:=Color("b58752") if chief else Color("6c6745")
	var hide:=Color("65402f")
	var r:=16.2 if chief else 13.5
	_shell(head,felt.darkened(.26),[[14.3,r-1,r+.4,1,0,.9],[15.2,r,r+1.1,1,0,.9]],false,20)
	_shell(head,felt,[[15.1,r,r+1.1,1,0,.9],[16.4,11,13,.8],[23.5,9.2,11,.5],[26.,7,8,.6],[25.6,4,5,1.]],false,18,.87)
	_shell(head,hide,[[16.4,11.2,13.3,.7],[19.2,10.5,12.6,.7]],false,18,.87)
	_pad(head,Vector3(4.5,2.3,1),Vector3(3,17.9,13.6),trim,Vector3(0,12,0),true)
	if chief:
		# Fine wire frames follow the brow without opaque lenses.
		for s: float in SIDES:
			var prev:=Vector3.ZERO
			for i in 13:
				var a:=TAU*i/12.
				var p:=Vector3(s*(3.85+2.73*sin(a)),9.45+1.97*cos(a),11.7-.65*sin(a))
				if i>0: _rod(head,prev,p,.165,BLACK)
				prev=p
			_rod(head,Vector3(6.5*s,9.8,11.1),Vector3(7.8*s,10,1.),.2,STRAP)
		_rod(head,Vector3(-1.5,10.3,12.35),Vector3(1.5,10.3,12.35),.23,BRASS,true)
	_pack(chest,"sg_scholar",1,hide,trim)
	_pad(belt,Vector3(8,18,18),Vector3(-18,2,3),hide)
	_pad(belt,Vector3(4,7,18),Vector3(-21.5,7,3),felt)
	_rod(chest,Vector3(-13,18,11),Vector3(13,-13,20),1.4,hide)
	_rod(chest,Vector3(-17,19,-23),Vector3(17,19,-23),5.4,trim)
	for s: float in SIDES:
		_rod(chest,Vector3(17*s,19,-23),Vector3(17.6*s,19,-23),4.3,BONE)
		_rod(chest,Vector3(17.6*s,19,-23),Vector3(18*s,19,-23),2.6,hide)
		_rod(chest,Vector3(7*s,19,-23),Vector3(10*s,19,-23),5.8,hide)
	_rod(chest,Vector3(14,-16,-28),Vector3(14,14,-28),4,felt)
	for y: float in [-16,11]:
		_rod(chest,Vector3(14,y,-28),Vector3(14,y+4,-28),4.2,hide)
	if chief:
		_pad(chest,Vector3(17,14,3),Vector3(0,-2,-36),hide)
		_pad(chest,Vector3(13,10,2),Vector3(0,-2,-37),BONE)
		for i in 3:
			_rod(chest,Vector3(-4,-5+i*2.6,-38.1),Vector3(3,-5+i*2.6,-38.1),.5,BRONZE)

static func _medic(head: Node3D, chest: Node3D, trim: Color) -> void:
	# Curls in a high knot, held by a teal band.
	var curls:=Color("322329")
	_shell(head,curls,[[9,8.7,7.7,-2,0,4],[14,9.7,10.1,0],[19,9.5,10.3,.3],[22.7,6.3,7.8,-1]],false,16)
	for i in 12:
		var a:=i*TAU/12.
		_shell(head,curls.lightened(.02*(i%3)),[[-4,1.4,1.4],[0,2.8,2.8],[2,2.6,2.1],[4.4,1.9,1.8,-1],[5.1,1.,.9,-1.3]],false,9,.97,Vector3(7.4*sin(a),14.1+1.8*cos(a),8.2*cos(a)))
	_shell(head,trim,[[12.,10.8,11.6,.4,0,2.2],[15.2,10.6,11.5,.4,0,2]],false,18)
	for i in 19:
		var a:=i*2.4
		var h:=float(i-9)*.64
		var radius:=sqrt(44.-h*h)
		var center:=Vector3(radius*sin(a)-1.8,21.8+h,-8.9+radius*cos(a))
		var dye:=curls.lightened(.02*(i%3))
		Kit.sphere(head,.038,center*.01,_paint(dye,false),Vector3(1,.93,1))
	_earpiece(head)
	_pad(chest,Vector3(32,38,18),Vector3(0,0,-25),Color("317779"))
	_pad(chest,Vector3(31.5,24,5),Vector3(0,2,-33),Color("1f474d"))
	_pad(chest,Vector3(29,13,17),Vector3(0,15,-25),Color("e4ded0"))
	_box(chest,Vector3(6,15,1),Vector3(0,1,-35.3),trim)
	_box(chest,Vector3(15,6,1),Vector3(0,1,-35.3),trim)
	for x: float in SIDES:
		_pad(chest,Vector3(3.8,36,1.5),Vector3(x*11,1,-35),STRAP)
		_pad(chest,Vector3(4.2,4.2,2),Vector3(x*11,-7,-36),STEEL)
	_pad(chest,Vector3(12,12,3),Vector3(0,-1,20),Color("286b70"))
	_box(chest,Vector3(3,8.6,.8),Vector3(0,-1,21.5),BONE)
	_box(chest,Vector3(8.6,3,.8),Vector3(0,-1,21.5),BONE)

static func _recon(head: Node3D, chest: Node3D, trim: Color) -> void:
	_earpiece(head)
	_pad(head,Vector3(3.4,7,5),Vector3(-9.3,8,1),STRAP)
	# The lenses sit above the eyeline, secured to the temples.
	for s: float in SIDES:
		_rod(head,Vector3(s*9,10,1),Vector3(s*7,14,10),1.05,BLACK)
		_pad(head,Vector3(9.8,5.2,3.3),Vector3(s*4.4,14.8,10.4),STRAP,Vector3(-11,s*16,0))
		_pad(head,Vector3(8,3.65,1.6),Vector3(s*4.6,14.9,11.8),Color("4b8eab"),Vector3(-11,s*16,0),true)
		_box(head,Vector3(6,.42,.75),Vector3(s*4.6,15.9,12.6),trim,Vector3(-11,s*16,0))
	_pack(chest,"sg_scout",1,SLATE,trim)
	_pad(chest,Vector3(11,27,9),Vector3(-12,7,-28),STRAP)
	_rod(chest,Vector3(-12,19,-28),Vector3(-12,39,-28),.7,BLACK)
	_rod(chest,Vector3(-12,38,-28),Vector3(-12,41,-28),.8,trim)
	for s: float in SIDES:
		_disc(chest,Vector3(4*s,8,-35),3.9,5,BLACK)
		_disc(chest,Vector3(4*s,8,-37.7),3,1,trim,true)

static func _service(mount: Callable, chest: Node3D, head: Node3D, coat: Color, trim: Color) -> void:
	# Dress coat and skirted hem. Rank is visible on both shoulders.
	for side: float in SIDES:
		var foot:=_limb(mount,"foot",side)
		var shin:=_limb(mount,"calf",side)
		_shell(foot,BLACK,[[-6.7,6.5,14.9,7],[-2,7.,15.1,7],[2,6.9,14,6],[6,6.4,10,3],[9,5.9,7]],false,12,.71)
		_shell(shin,coat,[[-37,7.9,9,-1],[-30,8.3,9,-1],[-19,9.2,10.2,-2.5],[-9,9.6,10.6,-2.2],[4,9.8,10.3,-1.3]],false,12)
		_shell(shin,coat.darkened(.25),[[-37,8,9.2,-1],[-35,8,9.2,-1]],false,12)
	var collar: Node3D=mount.call("neck_01")
	var shirt:=Color("aebdcd")
	_shell(collar,shirt,[[-7,11,10],[-2,9.7,9.3],[5.8,8.5,8.7]],false,14)
	_shell(chest,coat,[[-20,17,14],[-8,18,14],[6,19.9,15,-1],[16,19.4,13.4,-2],[20,14,10,-2]],false,14,.74)
	_shell(mount.call("spine_01"),coat,[[-8,18,14],[5,17.5,13],[16,17.6,14]],false,14,.71)
	_shell(mount.call("pelvis"),coat,[[-9,24,18],[-7,24,18],[5,20,15],[12,18,14.5]],false,14,.71)
	_pad(chest,Vector3(11,15,3),Vector3(0,13.8,12),shirt,Vector3(-17,0,0))
	_pad(chest,Vector3(4,15,2),Vector3(0,13.8,13.9),BLACK,Vector3(-17,0,0))
	for i in 4: _disc(chest,Vector3(0,4-i*6,15.1),1,.9,trim,true)
	for s: float in SIDES:
		_pad(chest,Vector3(7.8,20,3.1),Vector3(7.7*s,11.6,12.3),coat.lightened(.1),Vector3(-16,0,-s*28))
		_pad(chest,Vector3(12,2,8),Vector3(15*s,18.8,-2),coat.darkened(.25),Vector3(0,0,-s*12))
		for i in 3:
			_disc(chest,Vector3((12+i*3)*s,20.6-i*.57,-2),1.24,.7,trim,true,Vector3(0,0,-s*12))
		var arm:=_limb(mount,"upperarm",s)
		_shell(arm,coat,[[-13,7.5,7.2],[0,9,9.2],[8,9.6,9.1],[12,7,7.1]],false,12,.92,Vector3(s*8.5,0,0),Vector3(0,0,90.*s))
		var cuff:=_limb(mount,"lowerarm",s)
		for d in 2:
			_shell(cuff,trim,[[-.5,5.25,5.4],[.5,5.25,5.4]],true,10,.97,Vector3(s*(22-d*2),.4,2.4),Vector3(0,0,90))
		_disc(head,Vector3(s*8.,6.4,3),.55,.8,trim,true)
	for i in 6:
		_box(chest,Vector3(2.7,1.36,.85),Vector3(8.+(i%3)*2.7,5.6+floorf(float(i)/3)*1.43,13.65),[GARNET,trim,CERULEAN,BONE,BRASS,SLATE][i])
	_shell(head,coat,[[13,10.4,12.1,.3],[16.5,10.7,12.4,.3],[21,13,14.6,.2,0,2],[23.9,13.3,14.9,.2,0,2],[25.,9.,10.,.1,0,1]],false,18)
	_shell(head,BLACK,[[12.8,10.6,12.4,.3],[16.,11,12.9,.3]],false,18)
	_shell(head,trim,[[14.,10.8,12.8,.3],[15.,10.9,12.95,.3]],true,18)
	_shell(head,BLACK,[[13.4,10,6.1,11.2,0,.6],[14.,10.1,6.2,11.2,0,.6]],false,16,.75)
	_disc(head,Vector3(0,19,13.7),2.9,.8,trim,true)
	_disc(head,Vector3(0,19,14.3),1.8,.5,coat)
	_box(head,Vector3(11,1.1,.8),Vector3(0,19,14.4),trim,Vector3.ZERO,true)


static func instrument(hand: Node3D, kind: String) -> void:
	if kind=="sg_medic":
		_pad(hand,Vector3(4.8,4.2,14.),Vector3(0,1.8,4),STRAP)
		_pad(hand,Vector3(4.1,1.3,7),Vector3(0,3.6,6),ROLES[kind][1])
		_box(hand,Vector3(3,1.1,3),Vector3(0,2,11),BONE)
		return
	# Broad soft brush with a brass ferrule, gripped near the middle.
	_rod(hand,Vector3(0,-7,-2),Vector3(0,6,14),1.65,Color("a87343"))
	_pad(hand,Vector3(6,3,5),Vector3(0,6,14),BRASS,Vector3(-38,0,0),true)
	_pad(hand,Vector3(7.5,3,6.7),Vector3(0,9,18),BONE,Vector3(-38,0,0))
