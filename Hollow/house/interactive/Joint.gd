extends AnimatableBody3D
## Manual moving parts. A hit is routed by the player's RayCast3D.
signal moved(opening: bool,quiet: bool)
var opened := false
var travel := Vector3.ZERO
var swing := Vector3(0,-1.7,0)
var base := Transform3D.IDENTITY
var progress := 0.0
var duration := .68
var quiet := false
var lock_id := ""
var title := "Дверь"
var pending := false
var direction := 1.0
var is_door := false
var active := false
var voice: AudioStreamPlayer3D
static var voices := {}

func _ready() -> void:
	base = transform
	add_to_group("manual")
	set_physics_process(false)

func collider(p: Vector3,d: Vector3) -> void:
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = d
	c.position = p
	add_child(c)

func hint() -> String:
	if lock_id!="":
		return title+" · "+("заколочено" if lock_id=="hammer" else "заперто")
	return ("Закрыть" if opened else "Открыть")+" · "+title

func use(actor: Node3D, crouched: bool) -> bool:
	if pending or not lock_id.is_empty():
		return false
	if progress==0 and is_door:
		direction = 1.0 if to_local(actor.global_position).z>=0 else -1.0
	_start(not opened,crouched,false)
	return true

func breach(actor: Node3D) -> void:
	if pending or lock_id!="" or opened:
		return
	pending = true
	await get_tree().create_timer(1.22,false,true).timeout
	pending = false
	if is_instance_valid(actor) and lock_id=="" and not opened:
		if is_door:
			direction = 1.0 if to_local(actor.global_position).z>=0 else -1.0
		_start(true,false,true)

func _start(target: bool, low: bool, force: bool) -> void:
	opened = target
	quiet = low
	active = true
	duration = .31 if force else ((1.43 if low else .76) if is_door else (.87 if low else .49))
	set_physics_process(true)
	moved.emit(opened,low)
	_play(force)
	get_tree().call_group("house_audio","mechanical_noise",global_position,21.0 if force else (2.2 if low else (10. if is_door else 6.)),3 if force else 1,&"breach" if force else (&"door" if is_door else &"drawer"))

func _physics_process(dt: float) -> void:
	var value := move_toward(progress,1. if opened else 0.,dt/duration)
	var u := smoothstep(0.,1.,value)
	var next := base*Transform3D(Basis.from_euler(swing*direction*u),travel*u)
	# Don't push an actor through a jamb. The leaf resumes once the arc is clear.
	if is_door:
		var q := PhysicsShapeQueryParameters3D.new()
		var c: CollisionShape3D = $Panel
		q.shape = c.shape
		q.collision_mask = 2|4
		q.transform = get_parent_node_3d().global_transform*next*c.transform
		if not get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():
			return
	progress = value
	transform = next
	if progress==0. or progress==1.:
		active = false
		set_physics_process(false)

func _play(force: bool) -> void:
	if not voice:
		voice = AudioStreamPlayer3D.new()
		voice.max_distance = 23
		voice.unit_size = 2.
		add_child(voice)
	if not voices.has(force):
		var wav := AudioStreamWAV.new()
		wav.mix_rate = 22050
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		var bytes := PackedByteArray()
		var n := 15900
		bytes.resize(n*2)
		var phase := 0.
		var noise := RandomNumberGenerator.new()
		noise.seed = 702
		for i in n:
			var t := i/float(n)
			phase += TAU*(231+122*sin(t*4.8)+7*sin(t*61.0))/22050.
			var dry := noise.randf_range(-1.,1.)
			var wave := (.24*sin(phase)+.15*sin(phase*2.013)+.052*dry)*sin(PI*t)*(.68+.32*cos(t*192.))
			if force:
				wave = (.65*sin(t*260.)+.29*dry)*exp(-9*t)
			else:
				wave += (.48*sin(t*289.)+.15*dry)*exp(-t*54)
			bytes.encode_s16(i*2,int(wave*29000))
		wav.data = bytes
		voices[force] = wav
	voice.bus = SoundBus.room_bus(global_position)
	voice.volume_db = -20. if quiet else (3. if force else -4.)
	voice.pitch_scale = .57 if quiet else (1. if is_door else 1.41)
	voice.play()
