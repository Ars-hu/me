extends Node
## Place the same probe in each candidate slot. Look for an unobstructed
## interaction ray from a floor-supported, collision-free player capsule.
const Item := preload("res://run/Pickup.gd")
var house
var run
var space: PhysicsDirectSpaceState3D
var failures := 0
var checks := 0

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func inspect(target: Node3D,point: Vector3,level: float,front: Vector3,label: String) -> void:
	checks += 1
	var probe := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = .29
	probe.shape = shape
	probe.collision_mask = 1
	for h in [1.84,.87]:
		shape.height = h
		for radius in [1.18,.79,1.56,.459,1.898]:
			for j in 16:
				var pos: Vector3 = point+front.rotated(Vector3.UP,j*PI/8.)*radius
				pos.y = level
				var eye: Vector3 = pos+Vector3.UP*(h-.16)
				if eye.distance_to(point)>2.25:
					continue
				probe.transform = Transform3D(Basis.IDENTITY,pos+Vector3.UP*(h*.5+.013))
				if not space.intersect_shape(probe,1).is_empty():
					continue
				var floor_check := PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.1,pos-Vector3.UP*.1,1)
				if space.intersect_ray(floor_check).is_empty():
					continue
				var ray := PhysicsRayQueryParameters3D.create(eye,point,1|8|16)
				ray.collide_with_areas = true
				var hit := space.intersect_ray(ray)
				if hit.get("collider")==target:
					return
	failures += 1
	push_error("No interaction ray "+label+" "+str(target.get_path())+" "+str(point))

func _ready() -> void:
	house = preload("res://house/HouseRoot.tscn").instantiate()
	house.process_mode = PROCESS_MODE_PAUSABLE
	house.seed_override = 6
	add_child(house)
	house.get_node("GraphicsPanel").difficulty.select(0)
	house.get_node("GraphicsPanel").resume()
	run = house.run
	space = house.get_world_3d().direct_space_state
	for item in run.items:
		item.queue_free()
	await frames(4)
	for slot in run.graph.slots:
		var y: float = house.Data.Y[slot.level]
		var item := Item.new()
		slot.anchor.add_child(item)
		item.setup(run,slot,"locker")
		var front: Vector3 = slot.anchor.global_basis.z
		var parts: Array = slot.guards.duplicate()
		parts.reverse()
		for guard in parts:
			var c: CollisionShape3D = guard.get_child(0)
			inspect(guard,c.global_position,y,front,"lid")
			guard._start(true,false,false)
			guard.duration = .001
			await frames(3)
		await frames(3)
		inspect(item,item.global_position,y,front,slot.kind)
		item.queue_free()
		for guard in parts:
			guard._start(false,false,false)
			guard.duration = .001
		await frames(3)
	house.hunt.silence()
	house.queue_free()
	for i in 15:
		OS.delay_msec(12)
		await get_tree().process_frame
	print("Physical access: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)
