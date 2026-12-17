extends Node3D
const Data := preload("res://house/floors/Plans.gd")
@onready var player := $Player
@onready var rig := $GraphicsRig
var floors := {}
var last_level := 0
var prompt := Label.new()
var alert := Label.new()
var fade := 0.
var level := 1
var run
var hunt
@export var seed_override := -1
var current := ""
const Baker := preload("res://house/navigation/HouseBake.gd")
const Effects := preload("res://house/art/Effects.gd")
const Interior := preload("res://house/floors/Rooms.gd")
var fx := Effects.new()
var probes := {}
signal noise(at: Vector3,radius: float,priority: int)

func _ready() -> void:
	add_to_group("house_audio")
	for node in $Floors.get_children():
		floors[node.level] = node
		node.construct(self)
	build_art()
	rig.attach_camera($Player/Eyes)
	rig.register_light($Player/Eyes/Flashlight,"torch")
	player.interacted.connect(_use)
	player.camera.fov = 69.
	player.camera.rotation.x = -.089
	$GraphicsPanel.setup($Controls,self)
	for label in [prompt,alert]:
		$Controls.add_child(label)
		label.set_anchors_preset(Control.PRESET_CENTER)
		label.offset_left = -360
		label.offset_top = 54 if label==prompt else -212
		label.size = Vector2(720,42)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",19 if label==prompt else 25)
		label.add_theme_color_override("font_color",Color("edd6b3"))
		label.add_theme_constant_override("outline_size",6)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update()
	if get_parent().name!="Baker":
		var number := seed_override
		for option in OS.get_cmdline_user_args():
			if option.begins_with("--run-seed="):
				number = option.get_slice("=",1).to_int()
		run = preload("res://run/Run.gd").new()
		add_child(run)
		run.setup(self,number if number>=0 else randi())
		hunt = preload("res://hunt/Night.gd").new()
		add_child(hunt)
		hunt.setup(self)
		$GraphicsPanel.night_options()

func build_art() -> void:
	add_child(fx)
	fx.rig = rig
	for l in floors:
		var storey = floors[l]
		for id in storey.rooms:
			var room := Node3D.new()
			room.name = id
			storey.add_child(room)
			var art := Interior.new(room)
			art.furnish(id,storey,fx)
	for point in get_tree().get_nodes_in_group("smoke_ports"):
		fx.spray(point,Vector3.ZERO,"smoke")
	for data in [[1,-8.,-7.25,8.,5.46],[1,-.13,-7.21,7.89,5.46],[2,.14,-7.3,10.,5.26],[3,8.94,-7.,6.,5.25],[-1,-.5,-4.,8.81,10.],[-2,-6.84,-7.3,10.,5.3]]:
		var probe = rig.probe(Vector3(data[1],Data.Y[data[0]]+1.4,data[2]),Vector3(data[3],2.8,data[4]))
		probes[probe] = data[0]
	GraphicsConfig.changed.connect(_probes)
	if get_parent().name=="Baker":
		return
	if ResourceLoader.exists(Baker.PATH):
		$NavigationRegion3D.navigation_mesh = load(Baker.PATH)
	else:
		$NavigationRegion3D.navigation_mesh = Baker.bake(self)

func _probes(_key: String) -> void:
	for probe in probes:
		probe.visible = GraphicsConfig.settings.probes and probes[probe]==level

func mechanical_noise(at: Vector3,radius: float,priority: int,kind: StringName = &"tool") -> void:
	noise.emit(at,radius,priority)
	SoundBus.report(self,at,radius,priority,kind)

func _use(ray: RayCast3D) -> void:
	var target = ray.get_collider()
	if run and run.interact(target):
		return
	if target and target.has_method("use"):
		if not target.use(player,player.crouched):
			message(target.hint())

func message(text: String) -> void:
	alert.text = text
	fade = 2.2

func _update() -> void:
	level = Data.level_at(player.position.y)
	var floor_node = floors[level]
	var now := ""
	for id in floor_node.rooms:
		if floor_node.rooms[id].has_point(Vector2(player.position.x,player.position.z)):
			now = id
			break
	if now!=current and now!="":
		current = now
		message(("%+d   /   " % level)+Data.room_name(current))
	if level!=last_level:
		last_level = level
		_probes("")
		for f in floors:
			floors[f].visible = abs(Data.LEVELS.find(f)-Data.LEVELS.find(level))<=1

func _process(dt: float) -> void:
	_update()
	fade = maxf(0.,fade-dt)
	alert.modulate.a = minf(1.,fade*1.6)
	var target = player.reach.get_collider()
	prompt.text = ""
	if run:
		var action: String = run.prompt(target)
		if action!="":
			prompt.text = "["+InputManager.glyph("interact")+"]  "+action
