extends Area3D
var id: String
var guard
var session

func setup(run,key: String,point: Vector3,size: Vector3,cover = null) -> void:
	id = key
	session = run
	name = "Use_"+key
	guard = cover
	position = point
	monitoring = false
	collision_mask = 0
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	add_child(c)
	_physics_process(0.)
	set_physics_process(guard!=null)

func _physics_process(_dt: float) -> void:
	collision_layer = 16 if guard==null or guard.progress>.83 else 0

func hint() -> String:
	return session.exits.prompt(id)

func use(_player: Node3D,_low: bool) -> bool:
	session.exits.activate(id)
	return true
