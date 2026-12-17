extends RefCounted
## Local construction frame. Merge repeated pieces per room, never across moving pivots.
var root: Node3D
var frame := Transform3D.IDENTITY
var layers := {}
var palette := {}
var local_uv := false
var rng := RandomNumberGenerator.new()
var body: StaticBody3D
static var shapes := {}
const TINT := {
	"ebony":["oak","56473d"],"walnut":["oak","9e745a"],"paint":["oak","ddd3ad"],
	"red":["cloth","96352e"],"green":["cloth","306756"],"navy":["cloth","344c62"],
	"soot":["steel","363b43"],"gold":["brass","fff6b8"],"rubber":["leather","34383a"],
	"ivory":["porcelain","e9dcb9"],"bone":["porcelain","b7a089"],"skin":["porcelain","968274"],
	"blood":["leather","ae3131"],"page":["cloth","fff6d8"],"linen":["cloth","d3c5a6"],
	"car":["verdigris","889187"],"glass":["steel","6392a6"],"jade":["porcelain","427d64"],
	"pipe_red":["rust","ff5352"],"pipe_blue":["steel","3d83ec"],"stone":["b1_floor","cbc1a7"],
	"black":["cloth","1a1819"],"wax":["porcelain","edbd79"],"moss":["b2_wall","86a67a"]
}

func _init(target: Node3D, colors := {}) -> void:
	root = target
	palette = colors.duplicate()
	rng.seed = hash(str(root.name)+str(root.position))

func at(p: Vector3, yaw := 0.0, scale := 1.0) -> void:
	frame = Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale),p)

func material(key: String) -> Material:
	if not palette.has(key):
		if TINT.has(key):
			var t: Array = TINT[key]
			palette[key] = SurfaceLibrary.surface(t[0],1.2,.06,local_uv,Color(t[1]))
		elif key in ["flame","ice","eye","ember","shade"]:
			var v: Color = {"flame":Color("ffbb68"),"ice":Color("93cded"),"eye":Color("fff2d6"),"ember":Color("ff4015"),"shade":Color("7ead82")}[key]
			var m := SurfaceLibrary.surface("porcelain",.45,0.,local_uv,v)
			m.set_shader_parameter("lamp",v)
			palette[key] = m
		else:
			palette[key] = SurfaceLibrary.surface(key,2.4,-1.,local_uv)
	return palette[key]

func _put(form: String, p: Vector3, dims: Vector3, key: String, rot: Basis, tint: Color) -> void:
	var id := form+"/"+key
	if not layers.has(id):
		layers[id] = []
	layers[id].append([frame*Transform3D(rot*Basis.from_scale(dims),p),tint])

func box(p: Vector3, size: Vector3, mat: String, angles := Vector3.ZERO, tint := Color.WHITE) -> void:
	_put("cube",p,size,mat,Basis.from_euler(angles),tint)

func oval(p: Vector3, radii: Vector3, mat: String, angles := Vector3.ZERO, tint := Color.WHITE) -> void:
	_put("orb",p,radii,mat,Basis.from_euler(angles),tint)

func cylinder(p: Vector3, radius: float, length: float, mat: String, angles := Vector3.ZERO, ratio := 1.0) -> void:
	_put("c"+str(ratio),p,Vector3(radius,length,radius),mat,Basis.from_euler(angles),Color.WHITE)

func ring(p: Vector3, radius: float, thickness: float, mat: String, angles := Vector3.ZERO) -> void:
	_put("t"+str(snappedf(clampf(thickness/radius,.02,.88),.02)),p,Vector3.ONE*radius,mat,Basis.from_euler(angles),Color.WHITE)

func bar(a: Vector3, b: Vector3, radius: float, mat: String, ratio := 1.0) -> void:
	if a.distance_squared_to(b)<.000001:
		return
	_put("c"+str(ratio),(a+b)*.5,Vector3(radius,a.distance_to(b),radius),mat,Basis(Quaternion(Vector3.UP,a.direction_to(b))),Color.WHITE)

func beam(a: Vector3, b: Vector3, width: float, depth: float, mat: String) -> void:
	_put("cube",(a+b)*.5,Vector3(width,a.distance_to(b),depth),mat,Basis(Quaternion(Vector3.UP,a.direction_to(b))),Color.WHITE)

func cable(a: Vector3,b: Vector3,sag: float,r: float,m: String) -> void:
	var p := a
	for i in range(1,13):
		var u := i/12.
		var q := a.lerp(b,u)+Vector3.DOWN*4.*sag*u*(1.-u)
		bar(p,q,r,m)
		p = q

func label(msg: String,p: Vector3,px := .003,color := Color("e2be86"),angle := 0.0) -> Label3D:
	var text := Label3D.new()
	text.text = msg
	text.font_size = 64
	text.pixel_size = px
	text.outline_size = 0
	text.shaded = true
	text.modulate = color
	text.transform = frame*Transform3D(Basis(Vector3.UP,angle),p)
	text.visibility_range_end = 12.
	root.add_child(text)
	return text

func marker(id: String,p: Vector3,group: String) -> Marker3D:
	var m := Marker3D.new()
	m.name = id
	m.transform = frame*Transform3D(Basis.IDENTITY,p)
	m.set_meta("kind",id)
	m.add_to_group(group)
	root.add_child(m,true)
	return m

func solid(p: Vector3,dims: Vector3,angles := Vector3.ZERO,nav := true) -> CollisionShape3D:
	if not body:
		body = StaticBody3D.new()
		body.name = "Structure"
		root.add_child(body)
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = dims*frame.basis.get_scale().abs()
	c.transform = Transform3D(frame.basis.orthonormalized()*Basis.from_euler(angles),frame*p)
	body.add_child(c)
	if nav:
		c.add_to_group("nav_solid")
	return c

func block(p: Vector3,dims: Vector3,mat: String,angles := Vector3.ZERO) -> void:
	box(p,dims,mat,angles)
	solid(p,dims,angles)

func occlude(p: Vector3,dims: Vector3) -> void:
	var o := OccluderInstance3D.new()
	var shape := BoxOccluder3D.new()
	shape.size = dims*.94
	o.occluder = shape
	o.transform = frame*Transform3D(Basis.IDENTITY,p)
	root.add_child(o)

func _shape(form: String) -> PrimitiveMesh:
	if shapes.has(form):
		return shapes[form]
	var mesh: PrimitiveMesh
	if form=="cube":
		mesh = BoxMesh.new()
	elif form=="orb":
		mesh = SphereMesh.new()
		mesh.radius = 1.
		mesh.height = 2.
		mesh.radial_segments = 16
		mesh.rings = 9
	elif form.begins_with("t"):
		mesh = TorusMesh.new()
		var t := form.substr(1).to_float()
		mesh.inner_radius = 1.-t
		mesh.outer_radius = 1.+t
		mesh.rings = 24
		mesh.ring_segments = 8
	else:
		mesh = CylinderMesh.new()
		mesh.radial_segments = 16
		mesh.rings = 0
		mesh.height = 1.
		mesh.bottom_radius = 1.
		mesh.top_radius = form.substr(1).to_float()
	shapes[form] = mesh
	return mesh

func flush(distance := 24.) -> void:
	for id in layers:
		var list: Array = layers[id]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _shape(id.get_slice("/",0))
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i,list[i][0])
			mm.set_instance_color(i,list[i][1])
		var node := MultiMeshInstance3D.new()
		var key: String = id.get_slice("/",1)
		node.name = key+"_"+id.get_slice("/",0)
		node.multimesh = mm
		node.material_override = material(key)
		node.gi_mode = GeometryInstance3D.GI_MODE_STATIC if distance>=20 else GeometryInstance3D.GI_MODE_DISABLED
		node.visibility_range_end = distance
		if key in ["flame","ice","eye","ember","shade","water"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
	layers.clear()

func pool(p: Vector3,size: Vector2) -> void:
	var pool_mesh := PlaneMesh.new()
	pool_mesh.size = size
	pool_mesh.subdivide_width = ceili(size.x*9)
	pool_mesh.subdivide_depth = ceili(size.y*9)
	var water := MeshInstance3D.new()
	water.name = "Current"
	water.transform = frame*Transform3D(Basis.IDENTITY,p)
	pool_mesh.material = material("water")
	water.mesh = pool_mesh
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water,true)
