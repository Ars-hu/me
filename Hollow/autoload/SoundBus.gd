extends Node
## Diegetic events and audio playback are independent. Changing volume or
## muting an output device never changes how far the Listener can hear.
signal emitted(world: Node, at: Vector3, radius: float, priority: int, kind: StringName)
var samples := {}
var volume := .77
var reduced := false
var mode := 2
var quick_start := -1
const PATH := "user://night.cfg"

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH)==OK:
		volume = clampf(cfg.get_value("sound","volume",volume),0.,1.)
		reduced = cfg.get_value("sound","reduced",false)==true
		mode = clampi(cfg.get_value("game","mode",2),0,6)
	volume_change(volume)
	for key in ["Wood","Cellar"]:
		AudioServer.add_bus()
		var index := AudioServer.bus_count-1
		AudioServer.set_bus_name(index,key)
		var room := AudioEffectReverb.new()
		room.room_size = .85 if key=="Cellar" else .4
		room.wet = .37 if key=="Cellar" else .143
		room.damping = .28 if key=="Cellar" else .73
		AudioServer.add_bus_effect(index,room)
	var limiter := AudioEffectLimiter.new()
	limiter.ceiling_db = -2.0
	AudioServer.add_bus_effect(0,limiter)

func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("sound","volume",volume)
	cfg.set_value("sound","reduced",reduced)
	cfg.set_value("game","mode",mode)
	cfg.save(PATH)

func volume_change(value: float) -> void:
	volume = clampf(value,0.,1.)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,volume)))
	AudioServer.set_bus_mute(0,volume<=.001)

func report(world: Node, at: Vector3, radius: float, priority: int, kind: StringName) -> void:
	emitted.emit(world,at,radius,priority,kind)

func room_bus(at: Vector3) -> String:
	return "Cellar" if at.y<-.31 else "Wood"

func clip(id: String, loop: bool) -> AudioStreamWAV:
	var key := id+str(loop)
	if samples.has(key):
		return samples[key]
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 24000
	wav.data = FileAccess.get_file_as_bytes("res://assets/sound/"+id+".pcm")
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = wav.data.size()/2
	samples[key] = wav
	return wav

func play(parent: Node3D,id: String, at: Vector3, gain := -10., pitch := 1., loop := false, reach := 18.) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = clip(id,loop)
	voice.volume_db = gain
	voice.pitch_scale = pitch
	voice.unit_size = 1.8
	voice.max_distance = reach
	voice.bus = room_bus(at)
	parent.add_child(voice)
	voice.global_position = at
	if not loop:
		voice.finished.connect(voice.queue_free)
	voice.play()
	return voice

func sting(parent: Node,key: String,gain: float) -> void:
	var voice := AudioStreamPlayer.new()
	voice.stream = clip(key,false)
	voice.volume_db = gain
	parent.add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()
