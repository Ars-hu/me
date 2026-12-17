extends Node3D
const Kit := preload("res://house/art/Kit.gd")
var grip := Marker3D.new()
var phase := 0.
var player
var weight := 0.

func setup(body) -> void:
	player = body
	player.beam.light_cull_mask &= ~16
	var leather := Kit.new(self)
	leather.local_uv = true
	leather.oval(Vector3(.026,-.115,.039),Vector3(.062,.066,.059),"leather",Vector3(.13,0,.37))
	leather.bar(Vector3(.042,-.132,.068),Vector3(.138,-.25,.214),.051,"navy",1.58)
	leather.bar(Vector3(.04,-.131,.064),Vector3(.056,-.151,.089),.067,"leather")
	for i in 4:
		var p := Vector3(.038,-.136+i*.019,.004)
		var q := p+Vector3(-.044,.009,-.038)
		var end := q+Vector3(-.032,-.002,.021)
		leather.bar(p,q,.011,"leather")
		leather.oval(q,Vector3.ONE*.012,"ebony")
		leather.bar(q,end,.011,"leather",.85)
		leather.oval(end,Vector3.ONE*.01,"leather")
	leather.bar(Vector3(.027,-.094,.071),Vector3(-.032,-.066,.036),.017,"leather")
	leather.oval(Vector3(-.034,-.066,.026),Vector3(.015,.018,.023),"leather")
	leather.flush(3.)
	add_child(grip)
	var light := OmniLight3D.new()
	light.position = Vector3(-.108,.139,.291)
	light.light_energy = .143
	light.light_color = Color("efccac")
	light.omni_range = .56
	light.light_cull_mask = 16
	add_child(light)
	visible = false

func present(item) -> void:
	visible = item!=null
	weight = 0.
	if item:
		item.hold(grip)
		for mesh in find_children("*","GeometryInstance3D",true,false):
			mesh.layers = 16
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(dt: float) -> void:
	if not visible:
		return
	phase += dt*(1.9+player.velocity.length()*2.9)
	weight = move_toward(weight,1.,dt*3.8)
	var p: Vector3 = player.camera.global_position
	var line := PhysicsRayQueryParameters3D.create(p,p+player.camera.global_basis*Vector3(.233,-.19,-.586),1)
	var hit := get_world_3d().direct_space_state.intersect_ray(line)
	var factor := 1. if hit.is_empty() else clampf(p.distance_to(hit.position)/.65,.24,1.)
	scale = scale.lerp(Vector3.ONE*factor,1.-exp(-dt*28.))
	position = Vector3(.253+.009*sin(phase),-.147+.006*cos(phase*2.)-.214*(1.-weight),-.453)*scale.x
	rotation.z = .044*sin(phase*.54)-.23*(1.-weight)
