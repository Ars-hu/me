extends Node
const Plans := preload("res://house/floors/Plans.gd")
var world
var player
var fails := 0
var checks := 0
var radii := []
var map: RID

func check(result: bool, tag: String) -> void:
	checks += 1
	if not result:
		fails += 1
		push_error(tag)

func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func teleport(p: Vector3,yaw := 0.) -> void:
	player.position = p+Vector3.UP*.009
	player.rotation = Vector3(0,yaw,0)
	player.camera.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	InputManager.crouch_latched = false
	InputManager.clear_input()

func _ready() -> void:
	world = preload("res://house/HouseRoot.tscn").instantiate()
	world.process_mode = PROCESS_MODE_PAUSABLE
	add_child(world)
	player = world.player
	world.get_node("GraphicsPanel").difficulty.select(0)
	world.get_node("GraphicsPanel").resume()
	world.noise.connect(func(_at,r,_priority):radii.append(r))
	await ticks(6)
	map = get_viewport().world_3d.navigation_map
	for attempt in 300:
		if not NavigationServer3D.map_get_path(map,player.position,player.position+Vector3.FORWARD,true).is_empty():
			break
		await ticks(1)
	check(world.floors.size()==6,"six storeys")
	check(world.floors[1].fire_door_count==2,"two fireplace doors")
	check(world.get_node("NavigationRegion3D").navigation_mesh.get_polygon_count()>100,"navigation polygons")
	check(get_tree().get_nodes_in_group("doors").size()>=40,"doors")
	check(get_tree().get_nodes_in_group("loot").size()>=60,"caches")
	for l in Plans.LEVELS:
		var storey = world.floors[l]
		for id in storey.rooms:
			if id!="eaves":
				var center: Vector2 = storey.rooms[id].get_center()
				route(Vector3(center.x,storey.position.y,center.y),id)
		for s in [-1,1]:
			for z in [-2.84,2.84]:
				route(Vector3(s*10.37,storey.position.y,z),"landing")
		for pair in storey.portals:
			if pair.has("door"):
				check(not pair.door.leaf.opened and pair.door.leaf.progress==0,"manual only")
	await doors()
	await stairs()
	await crawl()
	await openings()
	await catalogue()
	world.hunt.silence()
	world.queue_free()
	for i in 15:
		OS.delay_msec(12)
		await get_tree().process_frame
	print("Stage 3: %d checks, %d failures" % [checks,fails])
	get_tree().quit(1 if fails else 0)

func route(to: Vector3,tag: String) -> void:
	var target := NavigationServer3D.map_get_closest_point(map,to)
	var path := NavigationServer3D.map_get_path(map,Vector3(-8.1,0.,-5.58),target,true)
	check(not path.is_empty() and path[-1].distance_to(target)<.153,tag+" nav "+str(to))

func walk(action: String,n: int) -> void:
	Input.action_press(action)
	await ticks(n)
	Input.action_release(action)
	await ticks(8)

func doors() -> void:
	var leaf = world.floors[1].portals.filter(func(g): return g.pair==["fire","foyer"])[0].door.leaf
	teleport(Vector3(-6,0,-3.3))
	await ticks(8)
	player.reach.force_raycast_update()
	check(player.reach.get_collider()==leaf,"ray on panel")
	await walk("walk_forward",31)
	check(player.position.z > -4.25 and not leaf.opened,"closed door blocks")
	teleport(Vector3(-6,0,-3.3))
	player._action("interact")
	await ticks(54)
	check(leaf.progress==1. and leaf.opened,"manually opened")
	await walk("walk_forward",37)
	check(player.position.z < -5.0,"pass open door "+str(player.position))
	teleport(Vector3(-6,0,-2.62))
	leaf.use(player,true)
	await ticks(53)
	check(leaf.progress>0 and leaf.progress<1.,"slow crouch")
	await ticks(38)
	check(leaf.progress==0 and radii.size()>=2 and radii[-1]<radii[-2],"quiet hinge")
	leaf.breach(player)
	await ticks(64)
	check(not leaf.opened,"delay on breach")
	await ticks(34)
	check(leaf.opened and leaf.progress==1.,"breach")
	check(not get_tree().get_first_node_in_group("main_exit").leaf.use(player,false),"barricade")

func stairs() -> void:
	for door in get_tree().get_nodes_in_group("doors"):
		if is_equal_approx(door.position.z,3.12) and door.title in ["Котельная","Винный погреб"]:
			door.leaf.use(player,false)
	var hatch = get_tree().get_first_node_in_group("hatches")
	hatch.use(player,false)
	await ticks(56)
	for i in 5:
		for s in [-1,1]:
			var lo: float = Plans.Y[Plans.LEVELS[i]]
			var hi: float = Plans.Y[Plans.LEVELS[i+1]]
			teleport(Vector3(s*10.37,lo,2.766))
			await ticks(4)
			await walk("walk_forward",169)
			check(absf(player.position.y-hi)<.09 and player.position.z< -2.52,"rise from "+str(lo)+" "+str(player.position))
			teleport(Vector3(s*10.37,hi,-2.886))
			await ticks(4)
			await walk("walk_back",116)
			check(absf(player.position.y-lo)<.09 and player.position.z>2.52,"descend from "+str(hi)+" "+str(player.position))

func crawl() -> void:
	for l in Plans.LEVELS:
		var storey = world.floors[l]
		for pair in storey.portals:
			if pair.key!="low":
				continue
			var offset := Vector3.BACK if pair.axis else Vector3.RIGHT
			var origin: Vector3 = storey.position+pair.center
			teleport(origin+offset*.735,0 if pair.axis else PI/2)
			await ticks(18)
			await walk("walk_forward",14)
			check((player.position-origin).dot(offset)>.25,"blocked upright "+str(origin))
			InputManager.crouch_latched = true
			await ticks(19)
			await walk("walk_forward",44)
			check((player.position-origin).dot(offset)<-.32,"crawl "+str(origin)+" "+str(player.position))
			InputManager.crouch_latched = false

func openings() -> void:
	for l in Plans.LEVELS:
		var storey = world.floors[l]
		for pair in storey.portals:
			if not pair.has("door") or pair.key!="":
				continue
			var leaf = pair.door.leaf
			var normal: Vector3 = pair.door.global_basis.z
			var origin: Vector3 = pair.door.global_position
			teleport(origin+normal*.77,pair.door.rotation.y)
			await ticks(17)
			if not leaf.opened:
				player._action("interact")
				await ticks(49)
			check(leaf.progress==1.,"open "+str(pair.pair)+" "+str(player.reach.get_collider()))
			await walk("walk_forward",29)
			check((player.position-origin).dot(normal)<-.35,"cross "+str(pair.pair)+" "+str(player.position))

func catalogue() -> void:
	var model = preload("res://house/models/Item.tscn").instantiate()
	model.position = Vector3(80,0,0)
	add_child(model)
	for id in model.Builder.ITEMS+["pursuer","boat","car","well"]:
		model.build(id)
		var total := 0
		for node in model.find_children("*","MultiMeshInstance3D",true,false):
			total += node.multimesh.instance_count
		check(total>=3,"detail "+id+" "+str(total))
	model.queue_free()
	for gate in get_tree().get_nodes_in_group("gates"):
		check(not gate.use(player,false),"operated by switch")
	var car = world.floors[-1].get_node("garage/Car")
	for side in [-1,1]:
		teleport(car.to_global(Vector3(0,0,2.733*side)),0 if side>0 else PI)
		await ticks(16)
		player.camera.look_at(car.to_global(Vector3(0,1.02,1.73*side)))
		player._action("interact")
		await ticks(36)
		var lid = car.get_children().filter(func(node):return node is AnimatableBody3D and node.title==("Капот" if side==1 else "Багажник"))
		check(lid.size()==1 and lid[0].progress==1.,"lid "+str(side))
