extends Area3D
## A pickup has a single identity throughout a run. Shelved, held, thrown
## and fitted models are mutually exclusive. Only the first two world
## states (shelved and dropped) can be selected by the interaction ray.
const Asset := preload("res://house/models/Asset.gd")
const Models := preload("res://house/models/Models.gd")
const SIZE := {"motor":.56,"fuel":.46,"doll":.57,"hammer":.34,"wheel":.4,
	"gear":.44,"battery":.34,"crank":.3,"chain":.3,"cutter":.25}
enum State { STORED, HELD, FALLING, DROPPED, FITTED }
var mode := State.STORED
var id: String
var slot: Dictionary
var session
var art := Asset.new()
var velocity := Vector3.ZERO
var age := 0.
var height := .1
var flash: MultiMeshInstance3D
var radius := .08
var can_take := false
var elapsed := 0.

static func title(key: String) -> String:
	return Models.TITLES[Models.ITEMS.find(key)] if key in Models.ITEMS else key

func setup(owner_run,location: Dictionary,key: String) -> void:
	session = owner_run
	slot = location
	id = key
	name = id.capitalize()
	monitoring = false
	collision_mask = 0
	collision_layer = 0
	var c := CollisionShape3D.new()
	c.shape = SphereShape3D.new()
	c.shape.radius = .163
	add_child(c)
	art.asset_id = id
	add_child(art)
	# A glint stays within the scene's depth buffer, including behind walls.
	flash = MultiMeshInstance3D.new()
	var bead := SphereMesh.new()
	bead.radius = .008
	bead.height = .016
	bead.radial_segments = 8
	bead.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(2.4,1.79,.96)
	bead.material = mat
	var glint := MultiMesh.new()
	glint.transform_format = MultiMesh.TRANSFORM_3D
	glint.mesh = bead
	glint.instance_count = 1
	glint.set_instance_transform(0,Transform3D.IDENTITY)
	flash.multimesh = glint
	flash.position = Vector3(.026,.078,.031)
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flash)
	restore()

func _dock(node: Node3D) -> void:
	if get_parent()!=node:
		reparent(node,false)
	transform = Transform3D.IDENTITY
	art.transform = Transform3D.IDENTITY
	for mesh in art.find_children("*","GeometryInstance3D",true,false):
		mesh.layers = 1
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func restore() -> void:
	mode = State.STORED
	_dock(slot.anchor)
	var size: float = SIZE.get(id,.18)
	var cap := .186 if slot.kind in ["trunk","drawer","safe","mirror","cupboard"] else .275
	art.scale = Vector3.ONE*minf(1.,cap/size)
	if slot.kind in ["drawer","trunk","crate","attic_cache"]:
		art.rotation.x = -PI*.5
	if slot.kind=="trunk":
		art.scale *= .58
	if slot.kind=="crate":
		position.y += .035
	if slot.kind=="shelf":
		position.z += .112
	if slot.kind=="workbench":
		position.z += .064
	update_access()

func update_access() -> void:
	var allow := mode in [State.STORED,State.DROPPED]
	if mode==State.STORED:
		for guard in slot.guards:
			if guard.progress<.8:
				allow = false
	can_take = allow
	visible = allow or mode!=State.STORED
	flash.visible = allow
	collision_layer = 8 if allow else 0

func hold(hand: Node3D) -> void:
	mode = State.HELD
	_dock(hand)
	var size: float = SIZE.get(id,.18)
	art.scale = Vector3.ONE*minf(1.14,.229/size)
	art.rotation = Vector3(-.2,-.37,.11)
	if id in ["hammer","cutter","lockpick"]:
		art.rotation.z = .38
	update_access()

func fit(node: Node3D,p: Vector3,r: Vector3,amount: float) -> void:
	mode = State.FITTED
	_dock(node)
	position = p
	art.rotation = r
	art.scale = Vector3.ONE*amount
	update_access()

func toss(camera: Camera3D) -> void:
	mode = State.FALLING
	_dock(session)
	global_position = camera.global_position
	var size: float = SIZE.get(id,.18)
	art.scale = Vector3.ONE*minf(1.,.276/size)
	velocity = -camera.global_basis.z*4.32+Vector3.UP*.94
	age = 0.
	radius = clampf(size*.33,.048,.101)
	update_access()

func _physics_process(dt: float) -> void:
	if mode==State.STORED and not slot.guards.is_empty():
		update_access()
	if can_take:
		elapsed += dt
		flash.scale = Vector3.ONE*(.53+1.31*pow(maxf(sin(elapsed*3.),0.),5.))
	if mode!=State.FALLING:
		return
	age += dt
	velocity.y -= 9.81*dt
	art.rotate_x(dt*5.)
	var delta := velocity*dt
	var query := PhysicsRayQueryParameters3D.create(global_position,global_position+delta+velocity.normalized()*radius,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_position += delta
	else:
		var normal: Vector3 = hit.normal
		global_position = hit.position+normal*radius
		if normal.y>.52:
			mode = State.DROPPED
			art.rotation = Vector3(-PI*.5,age*2.,0)
			update_access()
			session.impact(global_position)
		else:
			velocity = velocity.bounce(normal)*.37
	if age>4. and mode==State.FALLING:
		restore()
		session.world.message("Вещь вернулась в свой тайник")
