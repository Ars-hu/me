extends Node3D
const Modes := preload("res://hunt/Modes.gd")
var hunt
var camera: Camera3D
var actor
var closeup
var skull
var key := OmniLight3D.new()
var clock := 0.
var start_basis: Quaternion
var end_basis: Quaternion
var home := Vector3(65,0,50)
var layer := CanvasLayer.new()
var wash := ColorRect.new()
var page := VBoxContainer.new()
var replay := Button.new()
var done := false
var pending := false

func begin(night) -> void:
	hunt = night
	actor = hunt.world.player
	InputManager.set_blocked(true)
	actor.set_process(false)
	actor.set_physics_process(false)
	actor.beam.hide()
	hunt.run.hand.hide()
	hunt.world.get_node("Controls").hide()
	camera = actor.camera
	camera.top_level = true
	start_basis = camera.global_basis.get_rotation_quaternion()
	var delta: Vector3 = hunt.enemy.global_position-actor.global_position
	if delta.length_squared()<.001:
		delta = actor.global_basis.z
	delta.y = .155
	end_basis = Basis.looking_at(delta.normalized(),Vector3.UP).get_rotation_quaternion()
	closeup = preload("res://house/models/Pursuer.tscn").instantiate()
	closeup.position = home
	add_child(closeup)
	skull = closeup.get_node("Skull")
	key.position = home+Vector3(-.25,1.98,.61)
	key.omni_range = 1.94
	key.light_color = Color("ffa871")
	add_child(key)
	var rim := OmniLight3D.new()
	rim.position = home+Vector3(.32,1.88,.18)
	rim.light_color = Color("9acbfc")
	rim.light_energy = .66
	rim.omni_range = 1.3
	add_child(rim)
	_overlay()
	InputManager.vibrate(.84,1.,.72)
	SoundBus.sting(self,"blow",-3.)
	SoundBus.sting(self,"metal",-10.)
	SoundBus.sting(self,"cry",-5.)
	get_viewport().size_changed.connect(_layout)

func _overlay() -> void:
	layer.layer = 77
	add_child(layer)
	layer.add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wash.color = Color.TRANSPARENT
	layer.add_child(page)
	page.theme = hunt.world.get_node("Controls").overlay.theme
	page.add_theme_constant_override("separation",19)
	for row in [["С М О Т Р И Т Е Л Ь Н И Ц А     /     "+Modes.NAMES[hunt.mode].to_upper(),17,"e3ac83"],
		["Она услышала",53,"ebded1"],["Бросьте предмет в другую сторону и уйдите в приседе.",20,"c5c6bf"]]:
		var label := Label.new()
		label.text = row[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",row[1])
		label.add_theme_color_override("font_color",Color(row[2]))
		page.add_child(label)
	var menu := Button.new()
	for b in [replay,menu]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size = Vector2(327,53)
		page.add_child(b)
	replay.text = "Ещё одна ночь"
	menu.text = "В главное меню"
	replay.pressed.connect(restart.bind(true))
	menu.pressed.connect(restart.bind(false))
	page.hide()

func _layout() -> void:
	page.reset_size()
	var safe: Rect2 = hunt.world.get_node("Controls").touch.safe_rect()
	var factor := minf(1.,minf((safe.size.x-32.)/page.size.x,(safe.size.y-32.)/page.size.y))
	page.scale = Vector2.ONE*factor
	page.position = safe.get_center()-page.size*factor*.5

func _process(dt: float) -> void:
	if done:
		return
	clock += dt
	var t := clock
	var quiet := SoundBus.reduced
	var shake := .07 if quiet else 1.
	if t<.138:
		camera.global_basis = Basis(start_basis.slerp(end_basis,smoothstep(0.,.138,t)))
	else:
		var punch := 1.-smoothstep(.13,.41,t)
		var pulse := .011*shake*(1.-smoothstep(.84,1.88,t))
		skull.rotation.z = -.216+.143*sin(t*8.)+.06*shake*cos(t*36.)
		skull.rotation.x = .18*sin(9.*t)
		camera.fov = 66.+punch*21.
		camera.global_position = home+Vector3(pulse*sin(t*119.),1.855+pulse*cos(t*96.),.687+punch*.328+.037*cos(13.*t))
		camera.look_at(home+Vector3(pulse*cos(t*63.),1.805+.028*sin(14.*t),.35))
		camera.rotate_object_local(Vector3.BACK,shake*.042*sin(69.*t))
	var flash := 0.
	if not quiet:
		for at in [.153,.54,1.058]:
			flash += exp(-absf(t-at)*36.)
	key.light_energy = .24+.054*sin(t*8.)+flash*1.25
	GraphicsConfig.set_threat(1.,(.13 if quiet else .74+.26*sin(t*38.))*(1.-smoothstep(1.34,2.,t)))
	var blackout := smoothstep(1.51,2.1,t)
	wash.color = Color(.96,.69,.52,.34*flash).lerp(Color("080909"),blackout)
	if t>2.18:
		done = true
		page.show()
		_layout()
		replay.grab_focus()
		GraphicsConfig.set_threat(0.)

func restart(play: bool) -> void:
	if pending:
		return
	pending = true
	SoundBus.quick_start = hunt.mode if play else -1
	get_tree().change_scene_to_file("res://house/HouseRoot.tscn")
