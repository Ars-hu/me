extends Node
const House := preload("res://house/HouseRoot.tscn")
const Graph := preload("res://run/SpawnGraph.gd")
const Item := preload("res://run/Pickup.gd")
var checks := 0
var failed := 0
var house
var run
var ex
var player
var seed_rare := -1
var last_noise := 0.
var beacon_on := false

func check(ok: bool,reason: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(reason)

func tick(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func start(number: int) -> void:
	house = House.instantiate()
	house.process_mode = PROCESS_MODE_PAUSABLE
	house.seed_override = number
	add_child(house)
	house.get_node("GraphicsPanel").difficulty.select(0)
	house.get_node("GraphicsPanel").resume()
	run = house.run
	player = house.player
	ex = run.exits
	house.noise.connect(func(_at,r,_p):last_noise=r)
	run.beacon.connect(func(active,_actor):beacon_on=active)
	await tick(5)
	player.set_process(false)
	player.set_physics_process(false)

func reset() -> void:
	house.queue_free()
	await tick(3)

func distribution() -> void:
	var g := Graph.new(run.graph.slots)
	var count := 0
	var n := 1000
	for number in n:
		var ok := g.generate(number)
		check(ok,"generator "+str(number))
		if not ok:
			continue
		if g.well:
			count += 1
			if seed_rare<0:
				seed_rare = number
		if number==15:
			var first := g.layout.duplicate()
			g.generate(number)
			check(first==g.layout,"repeatable")
			var copy := first.duplicate()
			copy.erase(copy.find_key("fuel"))
			check(not g.validate(copy,g.well),"second fuel")
			copy = first.duplicate()
			var vault = copy.keys().filter(func(k):return g.slots[k].room=="vault1")[0]
			var key = copy.find_key("locker")
			copy[key] = copy[vault]
			copy[vault] = "locker"
			check(not g.validate(copy,g.well),"key in locked room")
			var x: int = copy.find_key("code")
			var y: int = copy.find_key("desk_key")
			var a: String = g.slots[x].key
			var b: String = g.slots[y].key
			g.slots[x].key = "desk_key"
			g.slots[y].key = "code"
			check(not g.validate(first,g.well),"circular dependency")
			g.slots[x].key = a
			g.slots[y].key = b
	check(count>=50 and count<=100,"rare distribution")
	for rare in [false,true]:
		g.well = rare
		check(g.fallback(),"constructive placement")
	print("Rare pairs ",count," / ",n," · first seed ",seed_rare," · candidate slots ",g.slots.size())

func aim(p: Vector3,target: Vector3):
	player.global_position = p
	player.camera.look_at(target)
	player.reach.force_raycast_update()
	return player.reach.get_collider()

func use_at(key: String,p: Vector3) -> void:
	var st = ex.stations[key]
	var hit = aim(p,st.global_position)
	check(hit==st,"ray to "+key+" hit "+str(hit)+" wanted "+str(st.global_position))
	player._action("interact")

func find_item(id: String):
	for item in run.items:
		if item.id==id and item.mode!=Item.State.FITTED:
			return item
	return null

func equip(id: String) -> void:
	if run.held:
		run.drop()
		run.recall()
	var item = find_item(id)
	if not item:
		check(false,"missing "+id)
		return
	for guard in item.slot.guards:
		guard.progress = 1.
	item.update_access()
	run.take(item)
	check(run.carried()==id,"take "+id)

func inventory() -> void:
	var apple = run.items.filter(func(i):return not i.slot.guards.is_empty())[0]
	run.take(apple)
	check(not run.held and not apple.visible,"closed lid blocks item")
	equip("doll")
	var old = run.held
	run.take(run.items[0])
	check(run.held==old and old.get_parent()==run.hand.grip and beacon_on,"one hand + beacon")
	player._action("drop")
	check(not run.held and not beacon_on,"beacon off")
	await tick(85)
	check(last_noise>=15. and old.mode==Item.State.DROPPED,"audible impact")
	var hit = aim(Vector3(old.global_position.x,0,old.global_position.z+1.),old.global_position)
	check(hit==old,"retake dropped item "+str(hit))
	player._action("interact")
	check(run.held==old,"retake")
	run.drop()
	check(run.recall()==1 and run.recall()==0 and old.get_parent()==old.slot.anchor,"recover without duplicates")
	var lid = house.floors[2].get_node("office/safe").get_meta("guards")[0]
	run.interact(lid)
	check(lid.lock_id=="code","wrong item")
	equip("code")
	run.interact(lid)
	check(lid.lock_id=="" and run.carried()=="code","safe")
	equip("desk_key")
	var drawer = run.graph.slots.filter(func(s):return s.key=="desk_key")[0].guards[0]
	run.interact(drawer)
	check(drawer.lock_id=="","drawer")
	equip("locker")
	var doors := 0
	for d in get_tree().get_nodes_in_group("doors"):
		if d.lock_id=="locker":
			run.interact(d.leaf)
			doors += 1
			check(d.leaf.lock_id=="","grille unlock")
	check(doors==3,"locked room")
	run.journal.open()
	await tick(3)
	check(run.journal.sheet.visible,"journal")
	run.journal.back()

func door_end() -> void:
	var pos := Vector3(-5.8,0,8.69)
	aim(pos,Vector3(-5.8,1.3,10.))
	player._action("interact")
	check(not run.finale,"cannot leave yet")
	equip("hammer")
	player._action("interact")
	check(ex.has("boards"),"remove boards")
	equip("lockpick")
	player._action("interact")
	check(not ex.has("lock"),"live lock")
	equip("cutter")
	use_at("power",Vector3(8.27,0,3.2))
	check(ex.has("power") and not ex.wire_sparks.emitting,"power off")
	equip("master_key")
	aim(pos,Vector3(-5.8,1.3,10.))
	player._action("interact")
	check(ex.has("lock"),"padlock")
	player._action("interact")

func car_end() -> void:
	var front := Vector3(-.729,-2.8,-7.38)
	aim(front,ex.stations.engine.global_position)
	player._action("interact")
	await tick(38)
	check(ex.car.get_node("Hood").opened,"hood")
	for id in ["battery","spark"]:
		equip(id)
		use_at("engine",front)
		check(ex.has(id) and not run.held,"install "+id)
	equip("fuel")
	use_at("tank",Vector3(-2.87,-2.8,-2.83))
	check(ex.has("tank") and find_item("fuel")!=null,"gas")
	var left := Vector3(-2.96,-2.8,-4.801)
	aim(left,ex.car.to_global(Vector3(.961,.91,.362)))
	player._action("interact")
	await tick(36)
	equip("ignition")
	use_at("driver",left)
	check(not run.finale,"closed shutter")
	use_at("shutter",Vector3(2.237,-2.8,-1.71))
	await tick(157)
	check(ex.gates.shutter.progress==1.,"mechanism")
	use_at("driver",left)

func boat_end() -> void:
	for id in ["fuel","motor"]:
		equip(id)
		use_at("stern",Vector3(-6.35,-5.6,-6.762))
	var pos := Vector3(-8.916,-5.6,-6.757)
	equip("wheel")
	use_at("helm",pos)
	use_at("helm",pos)
	check(not run.finale,"closed sluice")
	use_at("sluice",Vector3(-3.78,-5.6,-8.32))
	await tick(157)
	check(ex.gates.sluice.progress==1.,"sluice")
	use_at("helm",pos)

func well_end() -> void:
	var p := Vector3(6.11,-5.6,-7.22)
	for id in ["gear","crank"]:
		equip(id)
		use_at("winch",p)
		check(ex.has(id),"winch "+id)
		if id=="gear":
			use_at("bucket",Vector3(8.26,-5.6,-6.121))
			check(not run.finale,"missing crank")
	use_at("bucket",Vector3(8.26,-5.6,-6.121))

func soul_end() -> void:
	var p := Vector3(-8.,0,-7.47)
	equip("matches")
	use_at("hearth",p)
	check(not run.finale and not ex.flames.visible,"cold fireplace")
	equip("doll")
	use_at("hearth",p)
	check(not beacon_on and not run.held and ex.has("doll"),"put doll")
	equip("lighter")
	use_at("hearth",p)
	check(ex.flames.visible,"ignite")

func _ready() -> void:
	await start(10)
	distribution()
	await inventory()
	await reset()
	for id in ["exit","car","boat","well","soul"]:
		await start(seed_rare if id=="well" else 10)
		match id:
			"exit":door_end()
			"car":await car_end()
			"boat":await boat_end()
			"well":well_end()
			"soul":soul_end()
		check(run.finale!=null and run.finale.route==id,"finish "+id)
		if run.finale:
			await tick(471)
			check(run.finale.done and run.finale.card.visible and InputManager.blocked,"credits "+id)
		await reset()
	# The dummy mixer uses real time even when physics runs unthrottled.
	for frame in 15:
		OS.delay_msec(12)
		await get_tree().process_frame
	print("Stage 4: %d checks, %d failures" % [checks,failed])
	get_tree().quit(1 if failed else 0)
