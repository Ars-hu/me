extends Node

signal changed(key: String)
const STYLES := ["Тёмная","Реалистичная","Яркая","Мультяшная","Киберпанк"]
const HARDWARE := ["Слабый телефон","Мощный телефон","Steam Deck · 45–60 FPS","ПК Ультра"]
const FPS := [30,40,45,60,90,120,0]
const DEFAULT := {
	"style":0,"brightness":100,"lighting":4,"shadows":4,"fog":true,"density":100,
	"ssao":2,"ssil":2,"glow":true,"bloom":85,"grain":18,"vhs":false,"distortion":25,
	"vignette":54,"outline":0.0,"sharp":20,"scale":100,"upscale":0,"aa":1,
	"fps":6,"vsync":true,"neon":100,"gi":true,"ssr":true,"probes":true
}
const LIMIT := {
	"style":[0,4],"brightness":[50,250],"lighting":[0,4],"shadows":[0,4],"density":[0,250],
	"ssao":[0,2],"ssil":[0,2],"bloom":[0,200],"grain":[0,100],"distortion":[0,100],
	"vignette":[0,100],"outline":[0,4],"sharp":[0,100],"scale":[50,100],
	"upscale":[0,2],"aa":[0,4],"fps":[0,6],"neon":[0,200]
}
const PROFILES := [
	{"lighting":1,"shadows":1,"fog":false,"ssao":0,"ssil":0,"glow":false,"scale":65,"aa":0,"fps":0,"gi":false,"ssr":false,"probes":false},
	{"lighting":2,"shadows":2,"fog":true,"ssao":0,"ssil":0,"glow":true,"scale":86,"aa":1,"fps":3,"gi":false,"ssr":false,"probes":true},
	{"lighting":3,"shadows":2,"fog":true,"ssao":1,"ssil":1,"glow":true,"scale":76,"upscale":2,"aa":0,"fps":2,"gi":true,"ssr":false,"probes":true},
	{"lighting":4,"shadows":4,"fog":true,"ssao":2,"ssil":2,"glow":true,"scale":100,"aa":3,"fps":6,"gi":true,"ssr":true,"probes":true}
]
var path := "user://graphics_config.json"
var settings := DEFAULT.duplicate()
var forward := true
var hardware := 3
var dirty := false
var cooldown := 0.0
var danger := 0.0
var flash := 0.0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var method := str(ProjectSettings.get_setting_with_override("rendering/renderer/rendering_method"))
	if RenderingServer.has_method("get_current_rendering_method"):
		method = RenderingServer.call("get_current_rendering_method")
	forward = method=="forward_plus" and not OS.has_feature("android") and not "--mobile-preview" in OS.get_cmdline_user_args()
	load_config()

func detect() -> int:
	if not forward:
		return 1 if OS.get_memory_info().get("physical",0) >= 6000000000 else 0
	return 2 if InputManager.deck_host else 3

func load_config() -> void:
	hardware = detect()
	settings = DEFAULT.duplicate()
	settings.merge(PROFILES[hardware],true)
	if FileAccess.file_exists(path):
		var doc := JSON.new()
		if doc.parse(FileAccess.get_file_as_string(path)) == OK and doc.data is Dictionary:
			var data: Dictionary = doc.data
			for key in DEFAULT:
				if data.has(key):
					settings[key] = _validate(key,data[key])
			var saved = data.get("hardware")
			if (saved is float or saved is int) and saved in [0,1,2,3]:
				hardware = int(saved)
	_normalize("")
	dirty = false
	apply("all")

func _validate(key: String, value):
	if DEFAULT[key] is bool:
		return value if value is bool else DEFAULT[key]
	if not (value is float or value is int) or not is_finite(value):
		return DEFAULT[key]
	var n := clampf(value,LIMIT[key][0],LIMIT[key][1])
	return int(n) if DEFAULT[key] is int else n

func _normalize(key: String) -> void:
	if not forward:
		settings.gi = false
		settings.ssr = false
		settings.ssao = 0
		settings.ssil = 0
		settings.upscale = 0
		if settings.aa == 4:
			settings.aa = 1
	# FSR2 already accumulates samples over time. Do not mix it with MSAA or TAA.
	if settings.upscale == 2 and settings.aa != 0:
		if key == "aa":
			settings.upscale = 0
		else:
			settings.aa = 0

func edit(key: String, value) -> void:
	if not DEFAULT.has(key):
		return
	settings[key] = _validate(key,value)
	_normalize(key)
	_mark(key)

func preset(index: int, reset := false) -> void:
	hardware = clampi(index,0,3)
	if reset:
		settings = DEFAULT.duplicate()
	settings.merge(PROFILES[hardware],true)
	_normalize("")
	_mark("all")

func _mark(key: String) -> void:
	dirty = true
	cooldown = 0.32
	apply(key)

func apply(key: String) -> void:
	var s := settings
	var vp := get_viewport()
	if key in ["all","scale","upscale","aa"]:
		vp.use_taa = false
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		vp.scaling_3d_mode = s.upscale
		vp.scaling_3d_scale = s.scale*0.01
		match s.aa:
			1: vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			2: vp.msaa_3d = Viewport.MSAA_2X
			3: vp.msaa_3d = Viewport.MSAA_4X
			4: vp.use_taa = true
	if key in ["all","fps","vsync"]:
		Engine.max_fps = FPS[s.fps]
		if DisplayServer.get_name() != "headless":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if s.vsync else DisplayServer.VSYNC_DISABLED)
	if key in ["all","shadows"]:
		var filter: int = [0,1,2,3,5][s.shadows]
		RenderingServer.positional_soft_shadow_filter_set_quality(filter)
		RenderingServer.directional_soft_shadow_filter_set_quality(filter)
		vp.positional_shadow_atlas_size = [512,1024,2048,4096,4096][s.shadows]
	if forward and key in ["all","ssao","ssil","lighting"]:
		RenderingServer.environment_set_ssao_quality(3 if s.ssao==2 else 1,s.ssao<2,0.5,2,24.0,44.0)
		RenderingServer.environment_set_ssil_quality(3 if s.ssil==2 else 1,s.ssil<2,0.5,2,24.0,44.0)
		RenderingServer.environment_set_volumetric_fog_volume_size([48,64,80,96,144][s.lighting],[32,40,48,64,96][s.lighting])
	SurfaceLibrary.configure(s.style,s.lighting,s.neon*0.01)
	changed.emit(key)

func set_threat(proximity: float, impact := 0.0) -> void:
	danger = clampf(proximity,0,1)
	flash = clampf(impact,0,1)

func _process(dt: float) -> void:
	if dirty:
		cooldown -= dt
		if cooldown<=0:
			save_config()

func _notification(what: int) -> void:
	if dirty and what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_CLOSE_REQUEST,NOTIFICATION_EXIT_TREE]:
		save_config()

func save_config() -> void:
	var data := settings.duplicate()
	data.hardware = hardware
	data.version = 2
	var f := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data,"  "))
		f.flush()
		var ok := f.get_error()==OK
		f.close()
		if ok and DirAccess.rename_absolute(path+".tmp",path)==OK:
			dirty = false
			return
	push_error("Ошибка записи "+path)
	cooldown = 5.0
