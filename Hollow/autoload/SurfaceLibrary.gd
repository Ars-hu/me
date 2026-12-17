extends Node
## Only the visual child is replaced. Collision, pivots, scripts and state stay on the owner.
const FLOORS := {4:"attic",3:"third",2:"second",1:"first",-1:"b1",-2:"b2"}
const MAPS := {"albedo":"base_map","normal":"relief_map","roughness":"rough_map","ao":"cavity_map"}
const METAL := {"rust":0.53,"steel":0.83,"brass":0.86,"verdigris":0.63}
const PBR := preload("res://graphics/shaders/PBR.gdshader")
const CEL := preload("res://graphics/shaders/Cel.gdshader")
var asset_root := "res://assets/"
var materials := {}
var style := 0
var quality := 3
var neon := 1.0

func floor_set(level: int) -> Dictionary:
	var id: String = FLOORS[level]
	return {"wall":surface(id+"_wall"),"floor":surface(id+"_floor"),"ceiling":surface("ceiling")}

func _imported(path: String) -> bool:
	if not OS.has_feature("editor"):
		return ResourceLoader.exists(path)
	# A fresh checkout may have .import metadata but no editor cache yet.
	if not FileAccess.file_exists(path+".import"):
		return false
	var metadata := ConfigFile.new()
	if metadata.load(path+".import") != OK:
		return false
	for field in metadata.get_section_keys("remap"):
		if field.begins_with("path") and FileAccess.file_exists(metadata.get_value("remap",field)):
			return true
	return false

func _texture(path: String) -> Texture2D:
	if _imported(path):
		var texture := ResourceLoader.load(path,"Texture2D") as Texture2D
		if texture:
			return texture
	if FileAccess.file_exists(path):
		var bytes := FileAccess.get_file_as_bytes(path)
		var img := Image.new()
		var result := ERR_FILE_UNRECOGNIZED
		match path.get_extension().to_lower():
			"png": result = img.load_png_from_buffer(bytes)
			"webp": result = img.load_webp_from_buffer(bytes)
			"jpg","jpeg": result = img.load_jpg_from_buffer(bytes)
		if result == OK and not img.is_empty():
			img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
	return null

func resolve(id: String, channel: String) -> Texture2D:
	for ext in ["png","webp","jpg","jpeg"]:
		var custom := _texture(asset_root+"pbr_override/%s/%s.%s" % [id,channel,ext])
		if custom:
			return custom
	var original := _texture("res://assets/pbr/%s/%s.png" % [id,channel])
	if not original and id != "oak":
		return resolve("oak",channel)
	return original

func surface(id: String, span := 2.4, moisture := -1.0, use_mesh_uv := false, tint := Color.WHITE) -> ShaderMaterial:
	var cache_key := str([id,span,moisture,use_mesh_uv,tint])
	if materials.has(cache_key):
		return materials[cache_key]
	var mat := ShaderMaterial.new()
	mat.resource_name = id
	mat.shader = CEL if style == 3 else PBR
	for channel in MAPS:
		mat.set_shader_parameter(MAPS[channel],resolve(id,channel))
	mat.set_shader_parameter("metal",METAL.get(id,0.0))
	mat.set_shader_parameter("world_uv",not use_mesh_uv)
	mat.set_shader_parameter("span",maxf(0.01,span))
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("liquid",id=="water")
	if moisture < 0:
		moisture = 0.88 if id in ["b1_floor","b2_floor"] else 0.08
	mat.set_shader_parameter("moisture",moisture)
	mat.set_shader_parameter("normal_gain",1.3 if id == "water" else 0.85)
	_style(mat)
	materials[cache_key] = mat
	return mat

func _style(mat: ShaderMaterial) -> void:
	var shader := CEL if style == 3 else PBR
	if mat.shader != shader:
		mat.shader = shader
	mat.set_shader_parameter("style",style)
	mat.set_shader_parameter("quality",quality)
	mat.set_shader_parameter("neon",neon)

func configure(index: int, lighting: int, intensity: float) -> void:
	if style==index and quality==lighting and neon==intensity:
		return
	style = index
	quality = lighting
	neon = intensity
	for mat in materials.values():
		_style(mat)

func model(id: String) -> Node3D:
	var path := asset_root+"models_override/"+id+".glb"
	var imported: Node
	if _imported(path):
		var scene := ResourceLoader.load(path,"PackedScene") as PackedScene
		if scene:
			imported = scene.instantiate()
	elif FileAccess.file_exists(path):
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(path,state) == OK:
			imported = doc.generate_scene(state)
	if not imported:
		return null
	var visual := Node3D.new()
	visual.name = "VisualOverride"
	_copy_meshes(imported,visual,Transform3D.IDENTITY)
	imported.free()
	if visual.get_child_count() == 0:
		visual.free()
		return null
	return visual

func _copy_meshes(node: Node, dest: Node3D, parent: Transform3D) -> void:
	var local := parent
	if node is Node3D:
		local = parent*node.transform
	if node is MeshInstance3D and node.mesh:
		var part := MeshInstance3D.new()
		part.mesh = node.mesh
		part.transform = local
		part.material_override = node.material_override
		for i in node.mesh.get_surface_count():
			part.set_surface_override_material(i,node.get_surface_override_material(i))
		dest.add_child(part)
	for child in node.get_children():
		_copy_meshes(child,dest,local)

func mount(owner: Node3D, id: String, fallback: Node3D) -> Node3D:
	var visual := model(id)
	if visual:
		if fallback.get_parent() == null:
			fallback.free()
		else:
			fallback.hide()
	else:
		visual = fallback
	if not visual.get_parent():
		owner.add_child(visual)
	return visual
