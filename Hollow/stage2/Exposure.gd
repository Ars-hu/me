extends "res://stage1/Calibration.gd"

@onready var rig := $GraphicsRig
var lib := SurfaceLibrary
var floor_id := -2

func _ready() -> void:
	super()
	rig.attach_camera($Player/Eyes)
	rig.register_light($Player/Eyes/Flashlight,"torch")
	rig.probe(Vector3(0,1.8,3.8),Vector3(4.5,4.1,6.6))
	rig.probe(Vector3(0,1.8,-3.8),Vector3(4.5,4.1,6.6))
	$Player/Eyes.fov = 66.0
	$Player/Eyes.rotation.x = -0.105
	$Player.rotation.y = -0.07
	$Player/Eyes/Flashlight.rotation.x = 0.02
	for group in get_children():
		if group is MultiMeshInstance3D:
			group.gi_mode = GeometryInstance3D.GI_MODE_STATIC
			group.name = "Batch_"+str(group.get_index())
	GraphicsConfig.changed.connect(_neon)
	_neon("all")
	if has_node("GraphicsPanel"):
		$GraphicsPanel.setup($Controls,self)

func _neon(key: String) -> void:
	if not key in ["all","style","neon"]:
		return
	var cyber: bool = GraphicsConfig.settings.style == 4
	materials.trace.set_shader_parameter("lamp",Color("00eaff") if cyber else Color.BLACK)
	materials.strip.set_shader_parameter("lamp",Color("ff0065") if cyber else Color.BLACK)

func _materials() -> void:
	materials = {
		"wall":lib.surface("b2_wall",3.1,0.4),
		"brick":lib.surface("b1_wall",2.4,0.57),
		"lime":lib.surface("b1_floor",2.0,0.29),
		"ground":lib.surface("b2_floor",2.52,0.88),
		"iron":lib.surface("steel",1.33,0.28),
		"sign":lib.surface("b1_floor",1.6,0.0,false,Color("696b60")),
		"trace":lib.surface("steel",.74,0.0),
		"strip":lib.surface("steel",.73,0.0),
		"rust":lib.surface("rust",1.75,0.32),
		"brass":lib.surface("brass",1.1),
		"blue":lib.surface("verdigris",1.8,0.24),
		"light":lib.surface("porcelain",0.85),
		"cold":lib.surface("porcelain",0.75)
	}

func preview_floor(level: int) -> void:
	var palette := lib.floor_set(level)
	floor_id = level
	for group in get_children():
		if group is MultiMeshInstance3D:
			match group.get_meta("surface",""):
				"wall": group.material_override = palette.wall if level!=-2 else null
				"ground": group.material_override = palette.floor if level!=-2 else null

func _shell() -> void:
	_solid(Vector3(0,-0.1,0),Vector3(5,0.2,15))
	_block(Vector3(0,-0.081,0),Vector3(4.6,0.16,14.4),"ground")
	for side in [-1,1]:
		_solid(Vector3(side*2.08,2,0),Vector3(0.3,4,15))
		_solid(Vector3(0,2,side*7.0),Vector3(5,5,0.3))
		_block(Vector3(0,2,side*7.1),Vector3(5,4.6,0.2),"brick")
		_block(Vector3(side*2.31,1,0),Vector3(0.21,2.1,14.4),"wall")
		_block(Vector3(side*2.17,0.14,0),Vector3(0.15,0.28,14.4),"lime")
		_block(Vector3(side*2.16,0.28,0),Vector3(0.19,0.055,14.4),"iron")
		for i in 3:
			var r := [0.076,0.042,0.11][i] as float
			var h := 0.45+i*.252 if side<0 else 1.15+i*.255
			var x: float = side*2.012
			_pipe(Vector3(x,h,0),r,14.0,"rust" if i!=1 else "iron")
			for z in [-6,-3,-1,1.8,4.15,6]:
				_pipe(Vector3(x,h,z),r+.028,.08,"iron")
				_pipe(Vector3(x,h,z+.041),r+.021,.009,"brass")
				for k in 6:
					var v := Vector3(sin(k*PI/3),cos(k*PI/3),0)
					_pipe(Vector3(x,h,z+.05)+v*(r+.015),.007,.03,"rust")
		for z in [-6,-3,-.24,2.9,6.1]:
			for i in 8:
				_block(Vector3(side*2.16,.121+i*.243,z),Vector3(.25,.235,.38),"lime")
			_block(Vector3(side*2.13,RISE,z),Vector3(.345,.11,.48),"lime")
			_block(Vector3(side*2.13,RISE+.06,z),Vector3(.38,.035,.52),"iron")
		for i in 5:
			var x: float = side*(.5+i*.067)
			var y := 3.986-i*.055
			_pipe(Vector3(x,y,0),.023+.015*(i%2),14.1,"rust" if i==3 else "iron")
	for i in 40:
		var a := PI*(i+0.5)/40
		var dir := Vector3(cos(a),sin(a),0)
		_block(dir*WIDTH+Vector3.UP*RISE,Vector3(.13,.185,14.3),"wall",a)
		for z in [-6,-3,-.24,2.9,6.1]:
			_block(dir*2.13+Vector3(0,RISE,z),Vector3(.27,.162,.38),"lime",a)
			_block(dir*2.02+Vector3(0,RISE,z+.19),Vector3(.077,.162,.056),"iron",a)
	# Two inset strips collect the highlights from the maintenance lamps.
	for s in [-1,1]:
		_block(Vector3(s*1.67,.003,0),Vector3(.17,.01,14.3),"iron")
		_block(Vector3(s*1.78,.008,0),Vector3(.012,.012,14.2),"strip" if s<0 else "trace")
		for i in 146:
			_block(Vector3(s*1.67,.011,-7.0+i*.097),Vector3(.165,.009,.025),"rust")

func _bulkhead() -> void:
	for s in [-1,1]:
		_solid(Vector3(s*1.425,1.95,0),Vector3(1.95,3.9,1.6))
		_block(Vector3(s*1.75,1.93,0),Vector3(.96,3.86,1.6),"wall")
		_block(Vector3(s*.86,.52,0),Vector3(.82,1.04,1.6),"blue")
		for face in [-1,1]:
			_block(Vector3(s*1.29,1.95,.813*face),Vector3(.18,3.9,.15),"iron")
			_block(Vector3(s*1.29,1.95,.899*face),Vector3(.09,3.9,.025),"rust")
			_block(Vector3(s*.5,.54,.815*face),Vector3(.10,1.08,.12),"rust")
			for j in 8:
				_pipe(Vector3(.5*s,.073+j*.134,.882*face),.016,.025,"brass")
			_block(Vector3(s*1.29,1.98,.916*face),Vector3(.019,1.39,.015),"trace")
			for j in 3:
				_block(Vector3(s*.938,.72+j*.083,.828*face),Vector3(.27,.025,.013),"strip")
			for j in 5:
				_block(Vector3(s*(.55+j*.14),1.95,.775*face),Vector3(.037,1.82,.047),"iron")
			for j in 13:
				_block(Vector3(s*.852,1.14+j*.137,.792*face),Vector3(.714,.014,.028),"rust")
			for j in 12:
				_pipe(Vector3(1.29*s,.18+j*.28,.918*face),.021,.046,"brass")
	_solid(Vector3(0,2.5,0),Vector3(.91,3,1.6))
	_block(Vector3(0,2.5,0),Vector3(.93,3,1.6),"blue")
	_block(Vector3(0,3.52,0),Vector3(2.6,1.44,1.61),"wall")
	for face in [-1,1]:
		for y in [1.052,2.81]:
			_block(Vector3(0,y,.855*face),Vector3(2.69,.105,.115),"iron")
			for i in 18:
				_pipe(Vector3((i-8.5)*.142,y,.92*face),.016,.031,"rust")
		for s in [-1,1]:
			_block(Vector3(s*.458,1.94,.826*face),Vector3(.06,1.65,.054),"rust")
		_block(Vector3(0,1.806,.83*face),Vector3(.76,.918,.073),"sign")
		for y in [1.39,2.22]:
			_block(Vector3(0,y,.87*face),Vector3(.68,.012,.007),"brass")
			for x in [-.31,.31]:
				_pipe(Vector3(x,y+.017,.882*face),.012,.025,"brass")
		for j in 4:
			_block(Vector3(0,2.408+j*.093,.83*face),Vector3(.7,.05,.083),"rust",.012*j)
		_sign("01" if face>0 else "02",1.91,111,face)
		_sign("С Е К Т О Р",1.575,25,face)
	# The camera, signs and colliders stay outside the replaceable visual.
	var anchor := Node3D.new()
	add_child(anchor)
	anchor.position = Vector3(1.3,1.30,1.005)
	var handwheel := Node3D.new()
	for i in 2:
		var wheel := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = .224 if i==0 else .038
		ring.outer_radius = .26 if i==0 else .074
		wheel.rotation.x = PI/2
		wheel.mesh = ring
		ring.material = materials.rust
		handwheel.add_child(wheel)
	for i in 6:
		var spoke := MeshInstance3D.new()
		var rod := CylinderMesh.new()
		rod.top_radius = .014
		rod.bottom_radius = .012
		rod.height = .24
		spoke.mesh = rod
		spoke.rotation.z = PI*i/3
		spoke.position = spoke.basis.y*.12
		rod.material = materials.rust
		handwheel.add_child(spoke)
	_pipe(anchor.position-Vector3(0,0,.065),.046,.23,"brass")
	lib.mount(anchor,"valve",handwheel)

func _lights() -> void:
	for z in [2.26,-3.84,6.45]:
		var x := -1.78 if z == 2.26 else 1.76
		var p := Vector3(x,1.61,z)
		_block(p+Vector3(signf(x)*.20,.23,0),Vector3(.47,.05,.08),"iron")
		_pipe(p,.067,.36,"light" if x<0 else "cold",false)
		for dy in [-.19,.19]:
			_pipe(p+Vector3.UP*dy,.114,.064,"iron",false)
		for i in 8:
			_pipe(p+Vector3(sin(i*TAU/8),0,cos(i*TAU/8))*.101,.006,.36,"iron",false)
		var lamp := OmniLight3D.new()
		lamp.position = p-Vector3(signf(x)*.28,0,0)
		lamp.light_energy = 2.32
		lamp.omni_range = 4.65
		lamp.shadow_enabled = true
		lamp.light_size = .076
		add_child(lamp)
		rig.register_light(lamp,"warm" if x<0 else "cold",materials.light if x<0 else materials.cold)
	for s in [-1,1]:
		var shaft := SpotLight3D.new()
		add_child(shaft)
		shaft.position = Vector3(s*.87,2.57,-1.34)
		shaft.look_at(Vector3(-s*.75,.1,3.55))
		shaft.spot_range = 9.
		shaft.spot_angle = 20.
		shaft.light_energy = 8.6
		shaft.shadow_enabled = true
		shaft.light_size = .04
		rig.register_light(shaft,"shaft")
		_pipe(Vector3(s*.845,2.27,-1.57),.032,1.08,"cold",false)
	var cold := OmniLight3D.new()
	cold.position = Vector3(.1,.75,-1.77)
	cold.light_energy = 1.94
	cold.shadow_enabled = true
	cold.omni_range = 5.2
	add_child(cold)
	rig.register_light(cold,"cold")
