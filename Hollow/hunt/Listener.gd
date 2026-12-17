extends CharacterBody3D
## Blind controller. Only hear() and the doll can update the target with
## information from the player. A contact query prevents hits across walls.
const Modes := preload("res://hunt/Modes.gd")
enum State { PATROL, ALERT, INVESTIGATE, CHASE, SEARCH }
const BEATS := [
	Vector3(-5.4,0,4.4),Vector3(-8.1,0,-5.58),Vector3(1.6,0,-7.2),
	Vector3(8.27,0,3.2),Vector3(-2.87,-2.8,-3.35),Vector3(6.88,-2.8,4.1),
	Vector3(-7.09,-5.6,-3.42),Vector3(6.07,-5.6,-6.14),Vector3(-3.3,3.4,.62),
	Vector3(-1.92,3.4,-5.2),Vector3(1.74,6.8,-1.23),Vector3(-5.41,6.8,-5.21),
	Vector3(3.3,10.2,-2.51),Vector3(-5.83,10.2,3.86)]
@onready var agent := $Route as NavigationAgent3D
@onready var figure := $Figure as Node3D
var world
var mode: int
var actor: Node3D
var marked := false
var state := State.PATROL
var target := Vector3.ZERO
var last_sound := Vector3.ZERO
var memory := 0.
var delay := 0.
var search_left := 0.
var focus := 0
var heard := 0
var tracking := false
var finished := false
var since_sound := 100.
var rng := RandomNumberGenerator.new()
var clock := 0.
var stride := 0.
var phase := 0.
var breath: AudioStreamPlayer3D
var waiting
var stuck := 0.
var steer := Vector3.ZERO
var steer_time := 0.
var retarget := 0.
var ready_map := false
var path_timeout := 0.
var last_beat := 0
var seesaw := 1.
var map: RID
signal caught
signal state_changed(value: int)

func setup(house, difficulty: int) -> void:
	world = house
	mode = difficulty
	actor = house.player
	map = get_world_3d().navigation_map
	rng.seed = house.run.graph.run_seed+274
	breath = SoundBus.play(self,"breath",global_position+Vector3.UP*1.6,-7.,.88,true,13.)
	SoundBus.emitted.connect(hear)
	house.run.beacon.connect(beacon)
	if house.run.carried()=="doll":
		beacon(true,actor)

func change(next: int) -> void:
	if next!=state:
		state = next
		state_changed.emit(state)

func beacon(on: bool,body: Node3D) -> void:
	if finished:
		return
	if not on and not marked:
		return
	marked = on
	if on:
		actor = body
		change(State.CHASE)
		memory = Modes.MEMORY[mode]
		goal(body.global_position)
	else:
		# A drop can be intercepted as a new acoustic event on impact.
		focus = 0

func hear(source: Node, pos: Vector3, radius: float, priority: int, kind: StringName) -> void:
	if source!=world or marked or finished or kind==&"breach":
		return
	var diff := pos-global_position
	var floor_gap := absf(diff.y)
	var cost := diff.length()+floor_gap*.53
	if cost>radius*Modes.HEARING[mode]:
		return
	if since_sound<.63 and focus>priority:
		return
	var fresh := since_sound<1.46 and last_sound.distance_to(pos)<5.4
	heard += 1
	since_sound = 0.
	focus = priority
	last_sound = pos
	memory = Modes.MEMORY[mode]
	tracking = fresh or priority>=3 or state==State.CHASE
	goal(pos)
	if state in [State.PATROL,State.SEARCH]:
		delay = Modes.ALERT[mode]
		change(State.ALERT)
	if delay<=0.:
		change(State.CHASE if tracking else State.INVESTIGATE)

func goal(p: Vector3) -> void:
	target = p
	path_timeout = 0.
	if ready_map:
		# Keep the raw event even if the nearest walkable point is at a doorway.
		agent.target_position = NavigationServer3D.map_get_closest_point(map,p)

func patrol() -> void:
	change(State.PATROL)
	var index := rng.randi_range(0,BEATS.size()-1)
	if index==last_beat:
		index = (index+1)%BEATS.size()
	last_beat = index
	goal(BEATS[index])

func search() -> void:
	change(State.SEARCH)
	search_left = Modes.SEARCH[mode]
	focus = 0
	_search_point()

func _search_point() -> void:
	var a := rng.randf_range(0.,TAU)
	var p := last_sound+Vector3(cos(a),0,sin(a))*rng.randf_range(1.1,3.72)
	goal(p)

func _physics_process(dt: float) -> void:
	if finished or not world:
		return
	if not ready_map:
		if NavigationServer3D.map_get_iteration_id(map)==0:
			return
		ready_map = true
		if state==State.PATROL:
			patrol()
		else:
			goal(target)
	clock += dt
	since_sound += dt
	memory -= dt
	retarget -= dt
	path_timeout += dt
	if marked:
		var point := actor.global_position
		last_sound = point
		if retarget<=0. or point.distance_to(agent.target_position)>.85 and retarget<.07:
			goal(point)
			retarget = .148
		target = point
		memory = Modes.MEMORY[mode]
		change(State.CHASE)
	elif state==State.ALERT:
		delay -= dt
		_face(last_sound,dt)
		if delay<=0.:
			change(State.CHASE if tracking else State.INVESTIGATE)
	elif state==State.SEARCH:
		search_left -= dt
		if search_left<=0.:
			patrol()
	elif state==State.CHASE and memory<=0.:
		change(State.INVESTIGATE)
	if state in [State.CHASE,State.INVESTIGATE] and _contact():
		finished = true
		caught.emit()
		return
	if state==State.ALERT or _waiting():
		_animate(dt,0.)
		return
	var next := agent.get_next_path_position()
	if agent.is_navigation_finished() or path_timeout>58.:
		if marked:
			_face(target,dt)
		elif state==State.PATROL:
			patrol()
		elif state==State.SEARCH:
			_search_point()
		else:
			search()
		_animate(dt,0.)
		return
	var dir := (next-global_position).slide(Vector3.UP).normalized()
	var speed: float = Modes.SPEED[mode]*[.505,.0,.852,1.,.61][state]
	if _door(dir):
		_animate(dt,0.)
		return
	steer_time -= dt
	if steer_time>0.:
		dir = steer
	var begin := global_position
	_face(begin+dir,dt)
	velocity = dir*speed
	velocity.y = -.31 if is_on_floor() else -4.
	move_and_slide()
	var travelled := begin.distance_to(global_position)
	if travelled<dt*speed*.21:
		stuck += dt
	else:
		stuck = maxf(0.,stuck-dt*.72)
	if stuck>.31:
		_recover(dir)
	_animate(dt,travelled)

func _contact() -> bool:
	# Quiet bystanders cannot trigger acquisition. Only finish a hit at
	# the last sound or beacon, never on a patrol or a chance encounter.
	var delta := actor.global_position-global_position
	if absf(delta.y)>.73 or delta.length()>.91:
		return false
	if not marked and (memory<=0. or last_sound.distance_to(actor.global_position)>1.24):
		return false
	var ray := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*1.31,actor.camera.global_position,1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _waiting() -> bool:
	if not is_instance_valid(waiting):
		return false
	if waiting.pending or (waiting.opened and waiting.progress<.85):
		_face(waiting.global_position,.05)
		return true
	waiting = null
	agent.target_position = NavigationServer3D.map_get_closest_point(map,target)
	return false

func _can_breach(body: Object) -> bool:
	return body.has_method("breach") and (body.is_door or body.is_in_group("hatches")) and not body.opened and body.lock_id==""

func _door(dir: Vector3) -> bool:
	var start := global_position+Vector3.UP*.94
	var q := PhysicsRayQueryParameters3D.create(start,start+dir*1.03,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var body = hit.collider
		if _can_breach(body):
			waiting = body
			body.breach(self)
			return true
	# Open the horizontal hatch from either landing before reaching it.
	var hatch = world.floors[3].get_node("AtticHatch")
	if not hatch.opened and absf(global_position.x-10.37)<1.02 and absf(global_position.z)<3.05 and global_position.y>7.23:
		waiting = hatch
		hatch.breach(self)
		return true
	return false

func _recover(dir: Vector3) -> void:
	stuck = 0.
	# Slide around the free edge of opened doors or protruding drawers.
	# Only physical movement is used, including during recovery.
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var obstacle = hit.get_collider()
		if _can_breach(obstacle):
			waiting = obstacle
			obstacle.breach(self)
			return
		if absf(hit.get_normal().y)<.5:
			var side := hit.get_normal().cross(Vector3.UP)
			if side.dot(dir)<0.:
				side *= -1.
			steer = (side+hit.get_normal()*.28).normalized()
			steer_time = .36/minf(3.,Modes.SPEED[mode])
			break
	if steer_time<=0.:
		seesaw *= -1.
		steer = dir.rotated(Vector3.UP,seesaw*1.81)
		steer_time = .16
	agent.target_position = NavigationServer3D.map_get_closest_point(map,target)

func _face(p: Vector3,dt: float) -> void:
	var dir := p-global_position
	var yaw := atan2(dir.x,dir.z)
	rotation.y = lerp_angle(rotation.y,yaw,minf(1.,dt*10.4))

func _animate(dt: float,distance: float) -> void:
	stride += distance
	phase += distance*4.3
	var speed := clampf(distance/maxf(dt,.001)*.414,0.,1.4)
	var swing := sin(phase)*speed
	figure.position.y = .013*sin(clock*2.7)+absf(sin(phase))*.027*speed
	figure.rotation.x = lerpf(figure.rotation.x,.084*speed,dt*9.)
	figure.rotation.z = .034*swing+.027*sin(clock*1.18)
	figure.get_node("LegLeft").rotation.x = .33*swing
	figure.get_node("LegRight").rotation.x = -.33*swing
	figure.get_node("ArmLeft").rotation.x = -.25*swing-.18*speed
	figure.get_node("ArmRight").rotation.x = .25*swing-.18*speed
	var skull = figure.get_node("Skull")
	skull.rotation.z = -.16+sin(clock*1.78)*.084+(.39 if state==State.ALERT else .0)
	skull.rotation.y = sin(clock*2.32)*(.64 if state in [State.ALERT,State.SEARCH] else .15)
	breath.bus = SoundBus.room_bus(global_position)
	breath.pitch_scale = .81+speed*.23
	if stride>.73:
		stride = fmod(stride,.73)
		SoundBus.play(world,"stride",global_position+Vector3.UP*.15,-3.,rng.randf_range(.85,1.1))
