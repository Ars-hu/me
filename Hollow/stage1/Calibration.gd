extends Node3D
# A self-contained light and traversal test. No gameplay or house dependencies.
const WIDTH := 2.25
const RISE := 1.94
var materials := {}
var batches := {}
var rng := RandomNumberGenerator.new()
var readout := Label.new()
var fade := 0.0

func _ready() -> void:
	rng.seed = 821
	_materials()
	_shell()
	_bulkhead()
	_lights()
	for key in batches:
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.use_colors = true
		var mesh: PrimitiveMesh
		if key.begins_with("pipe"):
			var cylinder := CylinderMesh.new()
			cylinder.radial_segments = 24
			cylinder.height = 1.0
			cylinder.top_radius = 1.0
			cylinder.bottom_radius = 1.0
			mesh = cylinder
		else:
			mesh = BoxMesh.new()
		mesh.material = materials[key.get_slice("/",1)]
		instances.mesh = mesh
		instances.instance_count = batches[key].size()
		for i in instances.instance_count:
			instances.set_instance_transform(i,batches[key][i])
			var value := rng.randf_range(0.7,1.0)
			instances.set_instance_color(i,Color(value,value,value))
		var group := MultiMeshInstance3D.new()
		group.multimesh = instances
		group.set_meta("surface",key.get_slice("/",1))
		if key in ["pipe/light","pipe/cold","block/cold"]:
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(group)
	$Controls.add_child(readout)
	readout.set_anchors_preset(Control.PRESET_CENTER)
	readout.offset_left = -300
	readout.offset_top = 54
	readout.size = Vector2(600,44)
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	readout.add_theme_color_override("font_color",Color("dfc499"))
	readout.add_theme_constant_override("outline_size",6)
	readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Player.interacted.connect(func(_ray): _note("Взаимодействие"))
	$Player.drop_requested.connect(func(): _note("Бросить"))
	$Player.stance_changed.connect(func(low): _note("Присед" if low else "В полный рост"))

func _process(dt: float) -> void:
	if $Player.stand_blocked:
		_note("Низкий свод")
	fade = maxf(0,fade-dt)
	readout.modulate.a = minf(1,fade*3)

func _note(msg: String) -> void:
	readout.text = msg
	fade = 0.85

func _materials() -> void:
	_material("wall",Color("3e3631"),Color("948175"),0.85)
	_material("brick",Color("493329"),Color("966b52"),0.69)
	_material("lime",Color("484848"),Color("a29887"),0.58)
	_material("iron",Color("1a2226"),Color("555651"),0.42,0.68)
	_material("rust",Color("402819"),Color("ad6440"),0.56,0.48)
	_material("brass",Color("685032"),Color("e1ac55"),0.31,0.57)
	_material("wet",Color("192127"),Color("59605c"),0.24,0.16)
	_material("blue",Color("19262b"),Color("46636b"),0.47,0.31)
	_material("light",Color("ffd099"),Color.WHITE,0.8)
	materials.light.emission_enabled = true
	materials.light.emission = Color("ffaf61")
	materials.light.emission_energy_multiplier = 4.0

func _material(key: String, dark: Color, bright: Color, rough: float, metal := 0.0) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi_range(0,100000)
	noise.frequency = 0.111
	noise.fractal_octaves = 5
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([dark,bright])
	gradient.offsets = PackedFloat32Array([0.02,0.99])
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.color_ramp = gradient
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.vertex_color_use_as_albedo = true
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.7,0.31,0.7)
	m.metallic = metal
	m.roughness = rough
	materials[key] = m

func _add(key: String, pos: Vector3, dims: Vector3, roll := 0.0, pitch := 0.0) -> void:
	if not batches.has(key):
		batches[key] = []
	var frame := Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,pitch)
	batches[key].append(Transform3D(frame*Basis.from_scale(dims),pos))

func _block(pos: Vector3, dims: Vector3, mat: String, roll := 0.0) -> void:
	_add("block/"+mat,pos,dims,roll)

func _pipe(pos: Vector3, r: float, length: float, mat: String, along := true) -> void:
	_add("pipe/"+mat,pos,Vector3(r,length,r),0,PI/2 if along else 0.0)

func _solid(pos: Vector3, dims: Vector3) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dims
	col.shape = shape
	body.add_child(col)
	body.position = pos
	add_child(body)

func _shell() -> void:
	_solid(Vector3(0,-0.1,0),Vector3(5,0.2,15))
	for side in [-1.0,1.0]:
		_solid(Vector3(side*2.08,2,0),Vector3(0.3,4,15))
		_solid(Vector3(0,2,side*7.0),Vector3(5,5,0.3))
		_block(Vector3(0,2,side*7.1),Vector3(5,4.6,0.2),"wall")
		_block(Vector3(side*2.36,1.0,0),Vector3(0.21,2.1,14.4),"wall")
		for y in 10:
			for z in 31:
				_block(Vector3(side*2.265,0.1+y*0.2,-7+z*0.48+0.24*(y%2)),Vector3(rng.randf_range(0.122,0.174),0.189,0.468),"brick" if y>2 else "wet")
		for j in 3:
			var r := 0.065+j*0.02
			var y := 0.51+j*0.26 if side<0 else 1.34+j*0.24
			_pipe(Vector3(side*2.04,y,0),r,14.2,"rust" if j!=1 else "iron")
			for z in [-5.0,-2.0,1.5,4.0,6.0]:
				_pipe(Vector3(side*2.04,y,z),r+0.018,0.06,"iron")
				_pipe(Vector3(side*2.04,y,z+0.075),r+0.011,0.02,"brass")
	for z in 29:
		for x in 7:
			_block(Vector3((x-3)*0.63,-0.056,-7+z*0.5),Vector3(0.619,0.11,0.486),"wet" if x in [1,5] else "lime")
	for i in 32:
		var a := PI*(i+0.5)/32
		var dir := Vector3(cos(a),sin(a),0)
		_block(dir*WIDTH+Vector3.UP*RISE,Vector3(0.13,0.23,14.3),"wall",a)
		for z in [-6,-3,0,3,6]:
			_block(dir*2.13+Vector3(0,RISE,z),Vector3(0.27,0.205,0.38),"lime",a)
	for z in [-6,-3,0,3,6]:
		for side in [-1,1]:
			_block(Vector3(side*2.13,RISE/2,z),Vector3(0.26,RISE,0.38),"lime")
			_block(Vector3(side*2.11,RISE,z),Vector3(0.35,0.13,0.48),"iron")

func _bulkhead() -> void:
	for s in [-1,1]:
		var pos := Vector3(1.425*s,1.95,0)
		_solid(pos,Vector3(1.95,3.9,1.6))
		_block(pos,Vector3(1.95,3.9,1.6),"blue")
		for i in 9:
			_block(Vector3(s*(0.6+i*0.18),1.8,0.816),Vector3(0.025,3.6,0.055),"iron")
		for face in [-1,1]:
			_block(Vector3(0.515*s,0.58,face*0.86),Vector3(0.13,1.16,0.12),"rust")
			for j in 6:
				_pipe(Vector3(0.515*s,0.1+j*0.19,face*0.93),0.023,0.035,"brass")
	_solid(Vector3(0,2.5,0),Vector3(0.91,3,1.6))
	_block(Vector3(0,2.5,0),Vector3(0.91,3,1.6),"iron")
	for face in [-1,1]:
		for y in [1.08,2.44,2.62]:
			_block(Vector3(0,y,face*0.855),Vector3(4.4,0.14,0.11),"iron")
			for i in 22:
				_pipe(Vector3((i-10.5)*0.19,y,face*0.92),0.019,0.03,"rust")
		_block(Vector3(0,1.78,face*0.88),Vector3(1.22,0.87,0.09),"blue")
		for y in [1.4,2.16]:
			_block(Vector3(0,y,face*0.932),Vector3(1.13,0.012,0.008),"brass")
		for i in 9:
			_block(Vector3(0,2.8+0.105*i,face*0.856),Vector3(1.15,0.046,0.135),"rust")
		_sign("0 1" if face>0 else "0 2",1.91,125,face)
		_sign("Л А З    /    1 , 0   М",1.57,27,face)

func _sign(msg: String, y: float, fs: int, face: int) -> void:
	var label := Label3D.new()
	label.text = msg
	label.font_size = fs
	label.pixel_size = 0.00385
	label.outline_size = 0
	label.modulate = Color("e4c997")
	label.shaded = true
	label.position = Vector3(0,y,face*0.94)
	label.rotation.y = 0 if face>0 else PI
	add_child(label)

func _lights() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0d141b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8296ad")
	env.ambient_light_energy = 0.085
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	$Player/Eyes.environment = env
	for z in [2.26,-3.84,6.45]:
		var x := -1.78 if z == 2.26 else 1.76
		var p := Vector3(x,1.58,z)
		_block(p+Vector3(signf(x)*0.20,0.23,0),Vector3(0.47,0.05,0.08),"iron")
		_pipe(p,0.089,0.36,"light",false)
		for dy in [-0.19,0.19]:
			_pipe(p+Vector3.UP*dy,0.144,0.064,"iron",false)
		for i in 8:
			_pipe(p+Vector3(sin(i*TAU/8),0,cos(i*TAU/8))*0.115,0.009,0.36,"iron",false)
		var lamp := OmniLight3D.new()
		lamp.position = p-Vector3(signf(x)*0.32,0.0,0.0)
		lamp.light_color = Color("ffae63") if x<0 else Color("69bada")
		lamp.light_energy = 1.65
		lamp.omni_range = 4.35
		lamp.shadow_enabled = true
		lamp.light_size = 0.13
		add_child(lamp)
	var cold := OmniLight3D.new()
	cold.position = Vector3(0,0.56,-1.7)
	cold.light_color = Color("6dc1e8")
	cold.light_energy = 1.4
	cold.shadow_enabled = true
	cold.omni_range = 3.8
	add_child(cold)
