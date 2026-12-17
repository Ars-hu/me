extends Node
const Motes := preload("res://house/art/Motes.gdshader")
var art := {}
var rig
var flickering := []
var time := 0.
var graphics := GraphicsConfig
var sources := []

func lamp(parent: Node3D,pos: Vector3,power: float,distance: float,role: String,grade := Color.WHITE,shadows := true,flutter := "") -> Light3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_energy = power
	light.omni_range = distance
	light.omni_attenuation = 1.15
	light.light_size = .086
	light.light_color = grade
	light.set_meta("gel",grade)
	light.shadow_enabled = shadows
	light.distance_fade_enabled = true
	light.distance_fade_begin = 9.
	light.distance_fade_length = 4.
	light.distance_fade_shadow = 8.
	parent.add_child(light)
	rig.register_light(light,role)
	if flutter!="":
		flickering.append([light,flutter,light.light_energy])
	sources.append(light)
	return light

func shaft(parent: Node3D,p: Vector3,target: Vector3,range_m: float,angle: float) -> void:
	var l := SpotLight3D.new()
	parent.add_child(l)
	l.position = p
	l.look_at(parent.to_global(target))
	l.spot_range = range_m
	l.spot_attenuation = .75
	l.spot_angle = angle
	l.light_energy = 11.
	l.shadow_enabled = true
	rig.register_light(l,"shaft")
	sources.append(l)

func _process(dt: float) -> void:
	time += dt
	for f in flickering:
		var l: Light3D = f[0]
		if not l.is_visible_in_tree():
			continue
		var amount := 1.+.139*sin(21*time)+.081*sin(34*time)+.06*cos(8*time)
		if f[1]=="electric":
			amount = .083 if sin(time*1.12+l.position.x)> .94 and cos(time*37)>.14 else 1.
		l.light_energy = l.get_meta("base",f[2])*amount

func spray(parent: Node3D,p: Vector3,type: String) -> GPUParticles3D:
	var gpu := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	var mat := ShaderMaterial.new()
	mat.shader = Motes
	var mesh := QuadMesh.new()
	mesh.material = mat
	var colors := Gradient.new()
	var c := Color("ceb999")
	var fade := Color("833631")
	var gravity := Vector3(0,.29,0)
	var direction := Vector3.UP
	var bounds := Vector3(.33,.04,.16)
	var sz := Vector2(.015,.015)
	var n := 52
	var speed := .61
	var life := 1.65
	var gain := 1.
	match type:
		"fire":
			c = Color("fffaa6")
			fade = Color("d82902")
			mat.set_shader_parameter("flame",true)
			life = .84
			speed = .92
			gain = 4.7
			sz = Vector2(.241,.55)
		"sparks","electric":
			c = Color("a6e2fc") if type=="electric" else Color("ffac4a")
			fade = Color.WHITE if type=="electric" else Color("fa5604")
			n = 28
			sz = Vector2(.021,.055)
			if type=="electric":
				bounds = Vector3.ONE*.065
				direction = Vector3(-1,.35,0)
				life = .466
				gpu.explosiveness = .9
				gravity = Vector3.DOWN*4.8
			speed = 1.44
			gain = 6.
		"dust":
			c = Color(.84,.72,.68,.44)
			fade = Color(.64,.75,.81,.2)
			bounds = Vector3(1.67,.88,1.21)
			gravity = Vector3(.017,-.018,.021)
			speed = .116
			life = 5.
			sz = Vector2.ONE*.013
			n = 145
		"steam","smoke":
			c = Color(.72,.76,.81,.185) if type=="steam" else Color(.151,.128,.12,.38)
			fade = Color(.23,.25,.29,.04)
			bounds = Vector3(.056,.026,.057)
			sz = Vector2(.506,.518)
			direction = Vector3(.77,.37,.31)
			speed = 1.06
			life = 2.
		"leak":
			c = Color(.48,.65,.76,.68)
			fade = Color(.26,.39,.45,.42)
			sz = Vector2(.009,.106)
			direction = Vector3.DOWN
			bounds = Vector3(.235,.044,.176)
			gravity = Vector3.DOWN*8.6
			life = .796
			n = 8
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = bounds
	pm.direction = direction
	pm.spread = 17.
	pm.gravity = gravity
	pm.initial_velocity_min = speed*.36
	pm.initial_velocity_max = speed
	pm.scale_min = .44
	pm.scale_max = 1.24
	colors.offsets = PackedFloat32Array([0.,.15,.66,1.])
	colors.colors = PackedColorArray([Color(c,0.),c,fade,Color(fade,0.)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = colors
	pm.color_ramp = ramp
	mat.set_shader_parameter("gain",gain)
	mesh.size = sz
	gpu.name = type.capitalize()
	gpu.process_mode = Node.PROCESS_MODE_ALWAYS
	gpu.position = p
	gpu.amount = n if graphics.forward else maxi(4,n/2)
	gpu.visibility_aabb = AABB(-Vector3.ONE*4.,Vector3.ONE*8.)
	gpu.visibility_range_end = 12.
	gpu.lifetime = life
	gpu.preprocess = life*.41
	gpu.process_material = pm
	gpu.draw_pass_1 = mesh
	gpu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gpu.emitting = type!="smoke"
	parent.add_child(gpu,true)
	return gpu

func _stain(kind: String) -> Texture2D:
	if art.has(kind):
		return art[kind]
	var img := Image.create(256,256,false,Image.FORMAT_RGBA8)
	var f := FastNoiseLite.new()
	f.seed = hash(kind)%65535
	f.frequency = .061
	var ink := Color({"wet":"192627","rust":"5d2f19","web":"e1dace","crack":"191411","soot":"14110c","oil":"12151c"}[kind])
	for y in 256:
		for x in 256:
			var p := Vector2(x,y)/127.5-Vector2.ONE
			var n := f.get_noise_2d(x,y)
			var r := p.length()
			var alpha := (1.-smoothstep(.44,.96,r+n*.35))*(.48+n*.27)
			match kind:
				"web":
					var v := p+Vector2.ONE
					var a := v.angle()
					var dist := v.length()
					var line: bool = abs(sin(a*15.0))<.065 or abs(sin(dist*23.+sin(a*15.)*.64))<.111
					alpha = (.53 if line else .0)*(1.-smoothstep(.79,1.91,dist))
				"rust":
					alpha *= smoothstep(-.17,.43,f.get_noise_2d(x*2.,y*.09))
				"crack":
					alpha = .87 if absf(p.x-.15*n-.31*sin(p.y*4))<.013 and abs(p.y)<.979 else .0
				"oil","wet":
					alpha = (1.-smoothstep(.64,.81,r+n*.55))*.81
			img.set_pixel(x,y,Color(ink,clampf(alpha,0,1)))
	img.generate_mipmaps()
	art[kind] = ImageTexture.create_from_image(img)
	return art[kind]

func stain(parent: Node3D,p: Vector3,dims: Vector2,kind: String,wall := false,yaw := 0.) -> void:
	var decal := Decal.new()
	decal.name = kind.capitalize()
	decal.position = p
	decal.rotation = Vector3(PI/2 if wall else 0.,yaw,0)
	decal.texture_albedo = _stain(kind)
	decal.size = Vector3(dims.x,.42,dims.y)
	decal.distance_fade_enabled = true
	decal.distance_fade_begin = 8.
	decal.distance_fade_length = 4.
	if kind in ["oil","wet"]:
		if not art.has("gloss"):
			var img := Image.create(4,4,false,Image.FORMAT_RGB8)
			img.fill(Color(.78,.106,.114))
			art.gloss = ImageTexture.create_from_image(img)
		decal.texture_orm = art.gloss
	parent.add_child(decal,true)

func hearth(parent: Node3D,at: Vector3) -> void:
	for i in 3:
		var surface := QuadMesh.new()
		surface.size = Vector2(1.46,1.03)
		var m := ShaderMaterial.new()
		m.shader = preload("res://house/art/Hearth.gdshader")
		m.set_shader_parameter("phase",float(i)*7.52)
		surface.material = m
		var flame := MeshInstance3D.new()
		flame.name = "Tongue"
		flame.position = at+Vector3(0,.438,i*.107)
		flame.rotation.y = (i-1)*.369
		flame.mesh = surface
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.visibility_range_end = 12.
		parent.add_child(flame,true)
