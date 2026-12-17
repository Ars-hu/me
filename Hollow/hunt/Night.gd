extends Node3D
const Listener := preload("res://hunt/Listener.tscn")
const Modes := preload("res://hunt/Modes.gd")
const Defeat := preload("res://hunt/Defeat.gd")
const Bake := preload("res://house/navigation/HouseBake.gd")
const Kit := preload("res://house/art/Kit.gd")
var world
var run
var enemy
var defeat
var active := false
var started := false
var mode := 0
var rng := RandomNumberGenerator.new()
var clock := 0.
var next_event := 0.
var glitch := 0.
var shadow: Node3D
var china := []
var voltage: AudioStreamPlayer3D
var previous_board := Vector3i.ZERO
var portrait: Node3D
var map_pending := false

func setup(house) -> void:
	world = house
	run = house.run
	run.escaped.connect(escape)
	world.player.footstep.connect(step)
	run.item_changed.connect(_item)
	rng.seed = run.graph.run_seed+972
	GraphicsConfig.set_threat(0.)
	for door in get_tree().get_nodes_in_group("doors"):
		if world.is_ancestor_of(door) and door.lock_id!="" and door.leaf!=run.exits.entry:
			door.unlocked.connect(_refresh_map)
	for id in ["dining","kitchen","fire"]:
		var room = world.floors[1].get_node(id)
		var m = room.get_node("shelf")
		var tray := Node3D.new()
		room.add_child(tray)
		tray.transform = m.transform
		var ware := Kit.new(tray)
		ware.cylinder(Vector3(.419,.748,.149),.121,.019,"ivory",Vector3(.961,0,.076))
		ware.ring(Vector3(.419,.748,.149),.121,.007,"brass",Vector3(.961,0,.076))
		ware.flush()
		china.append(tray)

func title_scene() -> void:
	# Presentation only. No listener, collision or sound events before play.
	portrait = preload("res://house/models/Pursuer.tscn").instantiate()
	portrait.position = Vector3(-6.93,0.,-7.15)
	portrait.rotation.y = -.565
	add_child(portrait)
	var skull := portrait.get_node("Skull") as Node3D
	skull.rotation.z = -.26
	var sway := portrait.create_tween().set_loops().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	sway.set_trans(Tween.TRANS_SINE)
	sway.tween_property(skull,"rotation:z",-.11,4.2)
	sway.tween_property(skull,"rotation:z",-.26,3.8)
	for data in [[Vector3(-.72,1.97,.45),"ffaf67",.35],[Vector3(.442,2.1,-.28),"9acbfc",1.24]]:
		var light := OmniLight3D.new()
		light.position = data[0]
		light.light_color = Color(data[1])
		light.light_energy = data[2]
		light.omni_range = 1.71
		portrait.add_child(light)
	run.exits.flames.show()

func start(index: int) -> void:
	if started:
		return
	if portrait:
		portrait.hide()
		portrait.queue_free()
		run.exits.flames.hide()
	started = true
	active = true
	mode = index
	next_event = rng.randf_range(24.,48.)
	voltage = SoundBus.play(self,"current",Vector3(7.13,1.58,3.2),-19.,1.,true,5.6)
	SoundBus.play(self,"pipes",Vector3(6.48,-1.23,-1.911),-12.,1.,true,13.)
	for pos in [Vector3(-5.,-4.9,3.),Vector3(5.,-4.9,-3.),Vector3(-8.14,-4.99,-7.41),Vector3(10.3,7.77,-7.59)]:
		SoundBus.play(self,"drip",pos,-10.,rng.randf_range(.8,1.25),true,11.)
	if mode==0:
		return
	world.rig.night_factor = .72 if mode==6 else 1.
	world.rig.apply("brightness")
	_rebake()
	enemy = Listener.instantiate()
	enemy.position = Vector3(7.986,.015,4.41)
	add_child(enemy)
	enemy.setup(world,mode)
	enemy.caught.connect(capture)
	_shadow()

func _refresh_map() -> void:
	if not active or mode==0 or map_pending:
		return
	map_pending = true
	_rebake.call_deferred()

func _rebake() -> void:
	map_pending = false
	world.get_node("NavigationRegion3D").navigation_mesh = Bake.bake(world,true)
	if enemy:
		enemy.ready_map = false

func _shadow() -> void:
	shadow = Node3D.new()
	add_child(shadow)
	var k := Kit.new(shadow)
	k.oval(Vector3(0,1.605,0),Vector3(.164,.231,.18),"black")
	k.cylinder(Vector3(0,.768,0),.387,1.478,"black",Vector3.ZERO,.49)
	for s in [-1,1]:
		k.bar(Vector3(.142*s,1.412,0),Vector3(.374*s,.601,.13),.082,"black",.51)
	k.flush(8.)
	shadow.hide()

func step(at: Vector3,quiet: bool) -> void:
	if not active:
		return
	var radius := 1.12 if quiet else 6.4
	world.mechanical_noise(at,radius,1,&"step")
	var wood: bool = world.level>=2 or world.current in ["fire","dining"]
	SoundBus.play(self,"wood" if wood else "stone",at+Vector3.UP*.1,(-24. if quiet else -13.),rng.randf_range(.87,1.18),false,10.)
	var cell := Vector3i(floori(at.x),world.level,floori(at.z/.72))
	if cell==previous_board:
		return
	previous_board = cell
	var chance := (float(posmod(hash([cell,run.graph.run_seed]),10000)))*.0001
	var amount: float = Modes.CREAK[mode]*(1.65 if world.level==4 else 1.)
	if wood and chance<amount:
		SoundBus.play(self,"board",at,-9. if quiet else -3.,rng.randf_range(.76,1.1))
		world.mechanical_noise(at,4.3 if quiet else 12.5,2,&"creak")

func _item(id: String) -> void:
	if id=="doll" and active:
		SoundBus.play(self,"cry",world.player.global_position+Vector3(.74,1.66,-.81),-10.,1.24)
		glitch = .64

func _plates() -> void:
	for tray in china:
		if not tray.visible:
			continue
		var p: Vector3 = tray.to_local(world.player.global_position)
		if absf(p.y+1.08)>.41 or absf(p.x-.41)>.7 or p.z<0 or p.z>.56:
			continue
		tray.hide()
		var hit: Vector3 = tray.to_global(Vector3(.419,-1.066,.377))
		var remains := Kit.new(self)
		for j in 17:
			var a := rng.randf_range(0,TAU)
			remains.oval(hit+Vector3(sin(a),0,cos(a))*rng.randf_range(.07,.43),Vector3(.044,.009,.019),"ivory",Vector3(.041,a,.06))
		remains.flush(11.)
		SoundBus.play(self,"plates",hit,-3.)
		world.mechanical_noise(hit,23.,3,&"plates")

func haunt() -> void:
	var cam: Camera3D = world.player.camera
	var basis := cam.global_basis
	var side := 1. if rng.randf()>.5 else -1.
	SoundBus.play(self,"knock" if side<0. else "whisper",cam.global_position+basis.x*side*1.57+basis.z*.26,-7.,rng.randf_range(.81,1.18))
	glitch = .48
	var lights: Array = world.fx.sources.duplicate()
	lights.sort_custom(func(a,b):return a.global_position.distance_squared_to(cam.global_position)<b.global_position.distance_squared_to(cam.global_position))
	var light: Light3D
	for l in lights:
		if l.is_visible_in_tree() and l.get_parent()!=run.exits.flames:
			light = l
			break
	if not SoundBus.reduced:
		var tween := create_tween()
		if light:
			tween.tween_property(light,"visible",false,.0)
			tween.tween_property(light,"visible",true,.0).set_delay(.19)
		shadow.global_position = world.player.global_position-basis.z.slide(Vector3.UP).normalized()*2.75+basis.x*side*1.92
		shadow.show()
		tween.parallel().tween_property(shadow,"global_position",shadow.global_position-basis.x*side*3.79,.25)
		tween.tween_callback(shadow.hide)

func _process(dt: float) -> void:
	if not active:
		return
	if voltage.playing and run.exits.has("power"):
		voltage.stop()
	_plates()
	if not enemy:
		return
	clock += dt
	glitch = maxf(0.,glitch-dt*1.49)
	var d: float = enemy.global_position.distance_to(world.player.global_position)
	GraphicsConfig.set_threat(1.-smoothstep(.75,8.,d),glitch*(.11 if SoundBus.reduced else .78))
	if clock>next_event:
		if d>4.5:
			haunt()
		next_event = clock+rng.randf_range(31.,69.)

func silence() -> void:
	for voice in world.find_children("*","AudioStreamPlayer3D",true,false):
		voice.stop()

func capture() -> void:
	if not active or run.finale:
		return
	active = false
	silence()
	enemy.finished = true
	enemy.hide()
	enemy.breath.stop()
	shadow.hide()
	defeat = Defeat.new()
	add_child(defeat)
	defeat.begin(self)

func escape(id: String) -> void:
	active = false
	silence()
	if enemy:
		enemy.finished = true
		enemy.breath.stop()
		enemy.hide()
		shadow.hide()
	GraphicsConfig.set_threat(0.)
	if id=="soul":
		SoundBus.play(self,"flame",Vector3(-8.,.56,-8.78),-7.,1.,true)
		SoundBus.play(self,"cry",Vector3(-8.,1.45,-8.78),-14.,1.44)
	if id in ["boat","car","well"]:
		world.mechanical_noise(world.player.global_position,35.,3,&"engine")

func _exit_tree() -> void:
	GraphicsConfig.set_threat(0.)
