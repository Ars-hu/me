extends Node
const Modes := preload("res://hunt/Modes.gd")
const States := preload("res://hunt/Listener.gd").State
const Home := preload("res://house/HouseRoot.tscn")
var checks := 0
var failures := 0
var world
var p
var hunt
var e
var panel
var history := []
var events := []

func check(ok: bool,reason: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(reason)

func tick(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func start(mode: int) -> void:
	world = Home.instantiate()
	world.seed_override = 6
	world.process_mode = PROCESS_MODE_PAUSABLE
	add_child(world)
	p = world.player
	panel = world.get_node("GraphicsPanel")
	check(get_tree().paused and panel.boot and panel.difficulty.item_count==7,"menu")
	check(not world.alert.visible and world.run.exits.flames.visible,"title")
	panel.difficulty.select(mode)
	panel._mode(mode)
	panel.resume()
	hunt = world.hunt
	e = hunt.enemy
	if e:
		e.state_changed.connect(func(value):history.append(value))
	p.set_process(false)
	p.set_physics_process(false)
	await tick(20)
	check(world.alert.visible and not world.run.exits.flames.visible and not is_instance_valid(hunt.portrait),"title cleanup")

func dispose() -> void:
	world.queue_free()
	await tick(3)
	history.clear()

func _ready() -> void:
	var chosen: int = SoundBus.mode
	SoundBus.emitted.connect(func(_w,_p,_r,_priority,kind):events.append(kind))
	for i in range(1,7):
		check(Modes.SPEED[i]>Modes.SPEED[i-1] and Modes.HEARING[i]>Modes.HEARING[i-1],"scaling")
	check(Modes.SPEED[6]>6.7 and Modes.ALERT[6]==0.,"extreme")
	for id in ["wood","stone","stride","current","flame","drip","pipes","metal","blow","cry","whisper","knock","board","plates","breath"]:
		check(SoundBus.clip(id,false).data.size()>1024,"audio "+id)
	check(AudioServer.get_bus_index("Cellar")>0 and AudioServer.get_bus_index("Wood")>0,"rooms")
	await start(0)
	check(not e,"practice")
	hunt.step(p.position,true)
	check(&"step" in events,"signal")
	await dispose()
	await start(2)
	await stealth()
	await dispose()
	for index in [1,3,4,5]:
		await start(index)
		check(e!=null and e.mode==index,"difficulty "+str(index))
		var sound_origin: Vector3 = e.position+Vector3.RIGHT*5.8
		world.mechanical_noise(sound_origin,10.,2,&"tool")
		check(e.heard==1 and e.target==sound_origin and e.state==States.ALERT,"hearing "+str(index))
		await dispose()
	await start(6)
	await routes()
	await death()
	await dispose()
	SoundBus.mode = chosen
	for i in 15:
		OS.delay_msec(12)
		await get_tree().process_frame
	print("Stage 5: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)

func stealth() -> void:
	p.position = Vector3(-6.,0.,-3.48)
	e.position = Vector3(-6.,0.,-2.85)
	e.goal(Vector3(-6.,0.,-3.59))
	p.beam.show()
	await tick(11)
	check(e.heard==0 and not hunt.defeat and e.state==States.PATROL,"blind even at contact")
	panel.pause()
	var before: Vector3 = e.position
	await tick(9)
	check(e.position==before and not panel.difficulty.visible,"pause")
	panel.resume()
	e.position = Vector3(-6.,0.,-1.6)
	world.mechanical_noise(p.position,1.,1,&"step")
	check(e.heard==0,"quiet")
	p.position = Vector3(-8.,0.,-6.)
	var position_heard := Vector3(-6.,0.,-3.5)
	world.mechanical_noise(position_heard,9.,1,&"step")
	check(e.heard==1 and e.state==States.ALERT,"alert")
	await tick(39)
	check(States.INVESTIGATE in history,"investigate")
	world.mechanical_noise(Vector3(-6.,0.,-3.64),9.,1,&"step")
	check(e.state==States.CHASE,"chase")
	await tick(94)
	check(States.SEARCH in history and not hunt.defeat,"search")
	world.mechanical_noise(e.position+Vector3.RIGHT*2.,16.,3,&"drop")
	var goal: Vector3 = e.target
	world.mechanical_noise(e.position+Vector3.LEFT*2.,8.,1,&"step")
	check(e.target==goal,"priority")
	e.position=Vector3(-6.,0.,-4.1)
	p.position=Vector3(-6.,0.,-4.91)
	e.beacon(true,p)
	check(not e._contact(),"no hit through door")
	e.beacon(false,p)
	hunt.haunt()
	check(hunt.glitch>0.,"haunting")
	var tray = hunt.china[0]
	p.position = tray.to_global(Vector3(.41,-1.08,.41))
	hunt._plates()
	check(not tray.visible and &"plates" in events,"china")
	var prior = world.get_node("NavigationRegion3D").navigation_mesh
	var gate = world.floors[-2].portals.filter(func(g):return g.key=="locker")[0].door
	check(not e._can_breach(gate.leaf),"no breaking padlocks")
	gate.unlock()
	await tick(4)
	check(world.get_node("NavigationRegion3D").navigation_mesh!=prior,"lock changes map")
	check(e._can_breach(gate.leaf),"unlocked passage")
	var drawer = world.run.graph.slots.filter(func(s):return s.kind=="drawer")[0].guards[0]
	check(not e._can_breach(drawer),"no forcing drawers")

func routes() -> void:
	check(world.rig.night_factor<1.,"extreme lighting")
	var doll = world.run.items.filter(func(i):return i.id=="doll")[0]
	for lid in doll.slot.guards:
		lid.progress = 1.
	doll.update_access()
	world.run.take(doll)
	check(e.marked and e.state==States.CHASE and e.target==p.position,"immediate beacon")
	var places := [Vector3(-8.1,0,-5.58),Vector3(-1.92,3.4,-5.2),Vector3(-5.41,6.8,-5.21),Vector3(3.3,10.2,-2.51),Vector3(8.27,0,3.2),Vector3(-2.87,-2.8,-3.35),Vector3(-7.09,-5.6,-3.42),Vector3(6.07,-5.6,-6.14),Vector3(-8.1,0,-5.58)]
	for target in places:
		p.position = target
		await tick(2)
		check(e.target==p.position,"live beacon")
		for i in 1400:
			if e.position.distance_to(target)<1.17:
				break
			await tick(1)
		check(e.position.distance_to(target)<1.17,"route "+str(target)+" from "+str(e.position))
		if failures>0 and e.position.distance_to(target)>=1.17:
			return
	check(&"breach" in events,"forced door")
	world.run.drop()
	check(not e.marked,"drop cancels beacon")
	p.position = Vector3(-6.,0.,-3.1)
	await tick(76)
	check(&"drop" in events and e.target!=p.position,"throw distracts")

func death() -> void:
	p.position = Vector3(-8.,0.,-5.77)
	e.position = p.position+Vector3(.34,0,.37)
	e.beacon(true,p)
	await tick(6)
	check(hunt.defeat!=null and e.finished and InputManager.blocked,"caught")
	if not hunt.defeat:
		return
	await tick(35)
	check(GraphicsConfig.flash>0. and p.camera.global_position.x>50.,"camera and distortion")
	await tick(110)
	check(hunt.defeat.done and hunt.defeat.page.visible and GraphicsConfig.danger==0.,"loss")
