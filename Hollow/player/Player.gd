extends CharacterBody3D

signal interacted(ray: RayCast3D)
signal drop_requested
signal footstep(at: Vector3, quiet: bool)
signal stance_changed(crouched: bool)

@export var walk_speed := 3.35
@export var crouch_speed := 1.48
@export var stand_height := 1.84
@export var crouch_height := 0.87
@export var stance_duration := 0.23
@onready var collider: CollisionShape3D = $Collider
@onready var shape: CapsuleShape3D = collider.shape
@onready var camera: Camera3D = $Eyes
@onready var beam: SpotLight3D = $Eyes/Flashlight
@onready var reach: RayCast3D = $Eyes/Reach
var crouched := false
var stand_blocked := false
var _stance := 0.0
var _distance := 0.0
var _clock := 0.0
var _query := PhysicsShapeQueryParameters3D.new()
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	var probe := CapsuleShape3D.new()
	probe.radius = shape.radius
	probe.height = stand_height-0.015
	_query.shape = probe
	_query.exclude = [get_rid()]
	_query.collision_mask = collision_mask
	reach.add_exception(self)
	InputManager.action_requested.connect(_action)
	InputManager.set_blocked(false)
	_adjust(0.0)

func _action(a: String) -> void:
	match a:
		"flashlight":
			beam.visible = not beam.visible
		"turn_around":
			rotate_y(PI)
		"interact":
			reach.force_raycast_update()
			interacted.emit(reach)
		"drop":
			drop_requested.emit()

func can_stand() -> bool:
	# Leave the floor out of the scan, keep the full standing head height.
	_query.transform = Transform3D(Basis.IDENTITY,global_position+Vector3.UP*(stand_height+0.015)*0.5)
	return get_world_3d().direct_space_state.intersect_shape(_query,1).is_empty()

func _adjust(dt: float) -> void:
	var low := InputManager.wants_crouch()
	stand_blocked = not low and _stance > 0.0 and not can_stand()
	var target := 1.0 if low or stand_blocked else 0.0
	_stance = move_toward(_stance,target,dt/maxf(stance_duration,0.01))
	var h := lerpf(stand_height,crouch_height,smoothstep(0.0,1.0,_stance))
	if not is_equal_approx(h,shape.height):
		shape.height = h
		collider.position.y = h*0.5
	camera.position.y = h-0.16
	if crouched != (_stance >= 0.9):
		crouched = _stance >= 0.9
		stance_changed.emit(crouched)

func _physics_process(dt: float) -> void:
	_adjust(dt)
	var input := InputManager.movement()
	var wish := basis*Vector3(input.x,0,input.y)*lerpf(walk_speed,crouch_speed,_stance)
	var flat := Vector2(velocity.x,velocity.z).move_toward(Vector2(wish.x,wish.z),dt*23.0)
	velocity.x = flat.x
	velocity.z = flat.y
	velocity.y = -0.5 if is_on_floor() else maxf(velocity.y-_gravity*dt,-42.0)
	var start := global_position
	move_and_slide()
	if is_on_floor():
		_distance += (global_position-start).slide(Vector3.UP).length()
		if _distance >= (1.13 if crouched else 1.58):
			_distance = 0.0
			footstep.emit(global_position,crouched)

func _process(dt: float) -> void:
	var look := InputManager.consume_look(dt)
	rotate_y(-look.x)
	camera.rotation.x = clampf(camera.rotation.x-look.y,-1.50,1.50)
	_clock += dt
	var tremor := 0.003 + 0.0015*Vector2(velocity.x,velocity.z).length()
	beam.rotation = Vector3(sin(_clock*4.4)*tremor,cos(_clock*3.1)*tremor,0.0)
