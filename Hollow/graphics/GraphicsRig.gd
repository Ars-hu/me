extends Node
## Place one rig in a level. Register lights after constructing the geometry.
const EDGE := "res://graphics/shaders/Edges.gdshader"
const LOOKS := [
	# ambient, ambient energy, fog, density, key, fill, flashlight, cone, exposure
	["829da5",0.090,"789097",0.060,"ffa05b","84c4dd","ffeece",24.0,0.89],
	["9eb8d4",0.16,"9fb2bb",0.026,"ffc280","b8d7ff","fff3de",31.0,1.08],
	["ffe0bd",0.48,"eadaca",0.012,"ffce84","ffe9cd","fff3e5",38.0,1.34],
	["c2caf0",0.36,"b0c5d5",0.016,"ffb65f","8abfff","fff4d8",35.0,1.22],
	["8864db",0.23,"786ec6",0.049,"ff176d","07f4ff","b5faff",30.0,1.05]
]
@onready var env: Environment = $WorldEnvironment.environment
@onready var post: ShaderMaterial = $Post/Screen.material
var G := GraphicsConfig
var edge: MeshInstance3D
var lights := []
var camera: Camera3D
var clock := 0.0
var night_factor := 1.
var probes: Array[ReflectionProbe] = []

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	$WorldEnvironment.environment = env.duplicate()
	env = $WorldEnvironment.environment
	$Post/Screen.material = post.duplicate()
	post = $Post/Screen.material
	G.changed.connect(apply)
	apply("all")

func attach_camera(eyes: Camera3D) -> void:
	camera = eyes
	camera.environment = null
	if G.forward and DisplayServer.get_name() != "headless":
		edge = MeshInstance3D.new()
		edge.mesh = QuadMesh.new()
		edge.mesh.size = Vector2(2,2)
		edge.extra_cull_margin = 100.0
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		edge.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		edge.material_override = ShaderMaterial.new()
		edge.material_override.shader = load(EDGE)
		edge.material_override.render_priority = 126
		camera.add_child(edge)
	apply("all")

func register_light(node: Light3D, role: String, emitter: ShaderMaterial = null) -> void:
	var record := {"light":node,"role":role,"energy":node.light_energy,"size":node.light_size,
		"cookie":node.light_projector,"shadow":node.shadow_enabled,"emitter":emitter}
	lights.append(record)
	_light(record)

func probe(center: Vector3, extent: Vector3) -> ReflectionProbe:
	var p := ReflectionProbe.new()
	p.position = center
	p.size = extent
	p.interior = true
	p.box_projection = true
	p.intensity = 0.86
	p.enable_shadows = false
	p.visible = G.settings.probes
	p.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(p)
	probes.append(p)
	return p

func _light(entry: Dictionary) -> void:
	var s := G.settings
	var index: int = s.style
	var look: Array = LOOKS[index]
	var light: Light3D = entry.light
	if not is_instance_valid(light):
		return
	var torch: bool = entry.role == "torch"
	light.light_color = Color(look[6 if torch else (4 if entry.role == "warm" else 5)])
	if index!=4:
		light.light_color *= light.get_meta("gel",Color.WHITE)
	var energy: float = entry.energy
	if torch:
		light.spot_angle = look[7]
		energy *= [1.32,1.16,1.22,1.0,1.12][index]
	else:
		energy *= [0.79,1.04,1.38,1.22,1.4*s.neon*0.01][index]
	if entry.emitter:
		entry.emitter.set_shader_parameter("lamp",light.light_color)
	light.light_energy = energy
	light.set_meta("base",energy)
	light.light_volumetric_fog_energy = 0.35 if torch else (5.8 if entry.role == "shaft" else 1.43)
	light.light_size = entry.size * [0.,.20,.4,.55,.72][s.shadows]
	light.shadow_enabled = entry.shadow and s.shadows>0 and (torch or s.shadows>=2)
	if entry.cookie:
		light.light_projector = entry.cookie if light.shadow_enabled else null
	light.light_indirect_energy = 0.0 if torch else 0.66

func apply(key: String) -> void:
	var s := G.settings
	var i: int = s.style
	var look: Array = LOOKS[i]
	var full := G.forward
	if key in ["all","style","lighting","shadows","neon"]:
		for item in lights:
			_light(item)
	if key in ["all","style","probes","lighting","neon"]:
		for p in probes:
			p.hide()
			p.visible = s.probes
	if key in ["all","style","brightness","lighting","density","fog","ssao","ssil","ssr","gi","glow","bloom","neon"]:
		env.ambient_light_color = Color(look[0])
		env.ambient_light_energy = look[1]*(1.0 if s.lighting>0 else 1.32)
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC if i==0 else Environment.TONE_MAPPER_ACES
		env.tonemap_exposure = look[8]*pow(float(s.brightness)*.01,.70)*night_factor
		env.ssao_enabled = full and s.ssao>0
		env.ssil_enabled = full and s.ssil>0
		env.ssr_enabled = full and s.ssr and s.lighting>0
		env.sdfgi_enabled = full and s.gi and s.lighting>0
		env.sdfgi_cascades = 4 if s.lighting<4 else 6
		env.sdfgi_min_cell_size = 0.22 if s.lighting<4 else 0.14
		env.glow_enabled = s.glow
		env.glow_intensity = s.bloom*.01*(1.55 if i==4 else 0.82)
		env.glow_bloom = 0.035 if i==4 else 0.008
		env.volumetric_fog_enabled = full and s.fog and s.lighting>0
		env.volumetric_fog_density = look[3]*s.density*.01
		env.volumetric_fog_albedo = Color(look[2])
		env.fog_enabled = s.fog and not env.volumetric_fog_enabled
		env.fog_light_color = Color(look[2])
		env.fog_light_energy = 0.17 if i!=2 else 0.38
		env.fog_density = look[3]*s.density*.007
	for k in ["brightness","grain","vignette","sharp","neon"]:
		post.set_shader_parameter(k,s[k]*.01)
	post.set_shader_parameter("style",i)
	post.set_shader_parameter("vhs",s.distortion*.01 if s.vhs else 0.)
	var width: float = s.outline if i!=3 or s.outline>0 else 1.35
	post.set_shader_parameter("outline",width)
	if edge:
		edge.visible = width>0
		edge.material_override.set_shader_parameter("thickness",width)

func _process(dt: float) -> void:
	clock += dt
	post.set_shader_parameter("threat",G.danger)
	post.set_shader_parameter("shock",G.flash)
	for item in lights:
		if item.role == "torch" and is_instance_valid(item.light):
			var rate := (sin(clock*6.8)+sin(clock*13.7)*.44)*.029 if G.settings.style==0 else 0.
			item.light.light_energy = item.energy*([1.32,1.16,1.22,1.0,1.12][G.settings.style]+rate)
