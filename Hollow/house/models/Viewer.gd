extends Node3D
const Models := preload("res://house/models/Models.gd")
var CATALOG := ["pursuer","doll","car","boat","well"]+Models.ITEMS.slice(0,19)
var index := 0
var distance := 3.
var drag := false
var focus := Vector3.ZERO
var yaw := .22
var pitch := .09

func _ready() -> void:
	InputManager.set_blocked(true)
	$GraphicsRig.attach_camera($Camera3D)
	$GraphicsRig.register_light($Key,"warm")
	$GraphicsRig.register_light($Rim,"cold")
	$HUD/Bar/Next.pressed.connect(step.bind(1))
	$HUD/Bar/Prev.pressed.connect(step.bind(-1))
	step(0)

func step(dir: int) -> void:
	index = posmod(index+dir,CATALOG.size())
	var id: String = CATALOG[index]
	$Object.build(id)
	var names := {"pursuer":"Смотрительница","car":"Автомобиль","boat":"Лодка","well":"Лебёдка"}
	var title: String = names[id] if names.has(id) else Models.TITLES[Models.ITEMS.find(id)]
	$HUD/Bar/Title.text = "%02d   /   %02d    ·    %s" % [index+1,CATALOG.size(),title]
	focus = Vector3(0,{"pursuer":1.1,"car":.818,"boat":.52,"well":1.13,"motor":.148}.get(id,0.),0.)
	distance = {"pursuer":2.64,"car":5.73,"boat":4.97,"well":3.74,"doll":.804,"motor":1.074,"fuel":.775,"battery":.61,"wheel":.67,"gear":.657,"chain":.55,"crank":.55,"hammer":.489}.get(id,.344)
	yaw = .7 if id in ["car","boat"] else .17
	pitch = .32 if id in ["car","boat"] else .106
	_view()

func _view() -> void:
	var direction := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
	$Camera3D.position = focus+direction*distance
	$Camera3D.look_at(focus)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_right"):
		step(1)
	if e.is_action_pressed("ui_left"):
		step(-1)
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			drag = e.pressed
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			distance = clampf(distance*(.89 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.12),.048,9.)
			_view()
	if (drag and e is InputEventMouseMotion) or e is InputEventScreenDrag:
		yaw -= e.relative.x*.008
		pitch = clampf(pitch+e.relative.y*.008,-1.47,1.47)
		_view()
