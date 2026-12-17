extends Node
var G := GraphicsConfig
var L := SurfaceLibrary
var count := 0
var failed := 0

func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		failed += 1
		push_error(label)

func frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	G.path = "user://graphics-test-%s.json" % OS.get_process_id()
	G.load_config()
	var world := preload("res://stage2/Exposure.tscn").instantiate()
	world.process_mode = PROCESS_MODE_PAUSABLE
	add_child(world)
	var rig = world.get_node("GraphicsRig")
	var ui = world.get_node("GraphicsPanel")
	var controls = world.get_node("Controls")
	await frames()
	check(ui.boot and ui.view.visible and get_tree().paused,"launch screen")
	ui.show_graphics()
	await frames()
	check(ui.panel.visible and not ui.entry.visible,"entry settings")
	for style in 5:
		ui.boxes.style.item_selected.emit(style)
		await frames()
		check(G.settings.style==style and rig.post.get_shader_parameter("style")==style,"style %d" % style)
		check(world.materials.wall.shader == (L.CEL if style==3 else L.PBR),"material style")
		check(world.materials.wall.get_shader_parameter("base_map") != null,"maps survive shader swap")
		check(ui.panel.get_global_rect().end.y<=ui.view.size.y and ui.panel.position.y>=0,"settings bounds")
	check(ui.boxes.neon.get_parent().visible,"neon controls")
	ui.boxes.neon.value = 140
	check(is_equal_approx(rig.post.get_shader_parameter("neon"),1.4),"neon level")
	G.edit("brightness",900)
	check(G.settings.brightness==250 and rig.env.tonemap_exposure>1.5,"upper brightness clamp")
	G.edit("brightness",0)
	check(G.settings.brightness==50 and rig.env.tonemap_exposure<1.0,"lower brightness clamp")
	G.edit("fog",false)
	check(not rig.env.fog_enabled and not rig.env.volumetric_fog_enabled,"fog off")
	G.edit("fog",true)
	check(rig.env.volumetric_fog_enabled if G.forward else rig.env.fog_enabled,"platform fog")
	G.edit("shadows",0)
	check(not world.get_node("Player").beam.shadow_enabled,"shadows off")
	G.edit("shadows",2)
	check(world.get_node("Player").beam.light_projector!=null,"cookie restored")
	ui._tab(1)
	await frames()
	ui.boxes.vhs.item_selected.emit(1)
	ui.boxes.distortion.value = 90
	G.set_threat(.81,.55)
	await frames()
	check(is_equal_approx(rig.post.get_shader_parameter("threat"),.81) and is_equal_approx(rig.post.get_shader_parameter("shock"),.55),"threat signal")
	check(is_equal_approx(rig.post.get_shader_parameter("vhs"),.9),"VHS")
	ui._tab(2)
	for i in 4:
		ui.selection.item_selected.emit(i)
		check(G.settings.scale==G.PROFILES[i].scale and Engine.max_fps==G.FPS[G.settings.fps],"profile %d" % i)
	if G.forward:
		G.edit("upscale",2)
		check(G.settings.aa==0 and get_viewport().scaling_3d_mode==Viewport.SCALING_3D_MODE_FSR2,"FSR2 excludes MSAA")
		G.edit("aa",4)
		check(G.settings.upscale==0 and get_viewport().use_taa,"TAA")
	else:
		G.edit("aa",4)
		G.edit("upscale",2)
		check(G.settings.aa==1 and G.settings.upscale==0 and not rig.env.sdfgi_enabled,"mobile fallback")
	G.save_config()
	G.edit("style",0)
	G.load_config()
	check(G.settings.style==4 and G.settings.neon==140,"config reload")
	var f := FileAccess.open(G.path,FileAccess.WRITE)
	f.store_string('{"style":"wrong","brightness":1000,"glow":[],"scale":-5}')
	f.close()
	G.load_config()
	check(G.settings.style==0 and G.settings.brightness==250 and G.settings.glow and G.settings.scale==50,"config validation")
	ui.back()
	ui.control_menu()
	await frames()
	check(controls.overlay.visible and not ui.view.visible,"controls overlay")
	controls.close_menu()
	await frames()
	check(ui.view.visible and get_tree().paused,"controls returns to entry")
	ui.resume()
	check(not InputManager.blocked and not get_tree().paused,"resume")
	InputManager.pause_requested.emit()
	check(not ui.boot and get_tree().paused and ui.entry.visible,"pause screen")
	ui.show_graphics()
	ui._tab(0)
	check(ui.panel.visible,"pause settings")
	for level in L.FLOORS:
		world.preview_floor(level)
		var palette := L.floor_set(level)
		for slot in ["wall","floor"]:
			check(palette[slot].resource_name==L.FLOORS[level]+"_"+slot,"floor library")
			for channel in L.MAPS:
				var texture = palette[slot].get_shader_parameter(L.MAPS[channel])
				check(texture is Texture2D and texture.get_width()>=512 and texture.get_height()>=512,"surface %d/%s/%s" % [level,slot,channel])
	overrides()
	ui.back()
	ui.resume()
	DirAccess.remove_absolute(G.path)
	print("Stage 2: %d checks, %d failures" % [count,failed])
	get_tree().quit(1 if failed else 0)

func overrides() -> void:
	var prefix := "user://override-test-%s/" % OS.get_process_id()
	var pbr := prefix+"pbr_override/steel/"
	var models := prefix+"models_override/"
	DirAccess.make_dir_recursive_absolute(pbr)
	DirAccess.make_dir_recursive_absolute(models)
	var alt := Image.create(2048,2048,false,Image.FORMAT_RGB8)
	alt.fill(Color("47807f"))
	alt.save_png(pbr+"albedo.png")
	var original := L.asset_root
	L.asset_root = prefix
	check(L.resolve("steel","albedo").get_width()==2048,"2K override")
	check(L.resolve("steel","normal").get_width()==512,"per-map fallback")
	var holder := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	holder.add_child(shape)
	add_child(holder)
	var src := Node3D.new()
	var part := MeshInstance3D.new()
	part.mesh = SphereMesh.new()
	part.position.x = 2.
	src.add_child(part)
	part.owner = src
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var path := models+"valve.glb"
	check(doc.append_from_scene(src,state)==OK and doc.write_to_filesystem(state,path)==OK,"fixture GLB")
	var visual := L.mount(holder,"valve",Node3D.new())
	check(visual.name=="VisualOverride" and visual.get_child_count()==1 and shape.get_parent()==holder,"GLB visual only")
	if visual.get_child_count():
		check(is_equal_approx(visual.get_child(0).position.x,2.),"model transform")
	src.free()
	L.asset_root = original
	for file in [pbr+"albedo.png",path,pbr,prefix+"pbr_override",models,prefix]:
		DirAccess.remove_absolute(file)
