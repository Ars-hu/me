extends Node
## Short, deterministic mono cues. No imported samples required.
var bank := {}

func sample_clip(key: String) -> AudioStreamWAV:
	if bank.has(key):
		return bank[key]
	var hz := 22050
	var duration: float = {"drop":.48,"take":.22,"click":.32,"work":.75,"gate":2.42,
		"car":7.,"boat":7.,"exit":7.,"well":7.,"soul":7.}.get(key,.36)
	var data := PackedByteArray()
	var n := int(duration*hz)
	data.resize(n*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var phase := 0.
	var air := 0.
	for i in n:
		var t := float(i)/hz
		var white := rng.randf_range(-1.,1.)
		air = lerpf(air,white,.056)
		var pulse := fmod(t,.37)
		var s := .0
		match key:
			"drop","click","take","work":
				var p := fmod(t,.211) if key=="work" else t
				var f := 86. if key in ["drop","work"] else 430.
				s = (.34*white+.51*sin(TAU*f*p))*exp(-33*p)+.19*sin(TAU*f*3.13*p)*exp(-11*p)
				if p>.09:
					s += white*.22*exp(-65*(p-.09))
			"car","boat":
				var speed := smoothstep(.7,4.4,t)
				phase += TAU*((35.+speed*49.) if key=="car" else (51.+speed*73.))/hz
				s = .24*sin(phase)+sin(phase*2.)*.10+.147*sin(phase*5.)+.72*air
				if key=="boat":
					s += white*.074*(1.+sin(7.*t))
				if t<.69:
					s *= sin(27.*t)
			"gate","well":
				s = (.44*white+.38*sin(t*405.))*exp(-26*pulse)+.29*air+.13*sin(t*162.+sin(t*22.))
			"soul":
				for j in 4:
					var v := t-.82*j
					if v>0.:
						var f: float = [329.63,493.88,659.26,587.33][j]
						s += (.21*sin(TAU*v*f)+.072*sin(TAU*v*f*2.016))*exp(-.91*v)
				s += air*.28
			"exit":
				s = air*(.41+.38*sin(t*1.72))+.124*sin(148.*t)+.19*white*exp(-28*fmod(t,.57))
		var envelope := minf(1.,t*800.)*minf(1.,(duration-t)*maxf(1.,10./duration))
		data.encode_s16(i*2,int(clampf(s*envelope,-.97,.97)*31300.))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = hz
	clip.data = data
	bank[key] = clip
	return clip

func play_at(key: String,p: Vector3) -> void:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = sample_clip(key)
	voice.unit_size = 2.
	voice.max_distance = 23.
	add_child(voice)
	voice.global_position = p
	voice.bus = SoundBus.room_bus(p)
	voice.finished.connect(voice.queue_free)
	voice.play()

func score(route: String) -> void:
	var voice := AudioStreamPlayer.new()
	voice.stream = sample_clip(route)
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func silence() -> void:
	for voice in get_children():
		voice.stop()
		voice.stream = null
		voice.queue_free()

func _exit_tree() -> void:
	silence()
	bank.clear()
