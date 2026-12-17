extends RefCounted
const PATH := "res://house/navigation/HouseNav.res"

static func bake(world: Node3D,seal_locks := false) -> NavigationMesh:
	var mesh := NavigationMesh.new()
	mesh.agent_height = 1.80
	mesh.agent_radius = .30
	mesh.agent_max_climb = .25
	mesh.agent_max_slope = 46.
	mesh.cell_size = .10
	mesh.cell_height = .05
	mesh.edge_max_error = 1.06
	mesh.region_min_size = 2.
	mesh.region_merge_size = 4.
	mesh.detail_sample_distance = 6.
	mesh.detail_sample_max_error = 1.
	var geo := NavigationMeshSourceGeometryData3D.new()
	var cube := BoxMesh.new().get_faces()
	for c in world.get_tree().get_nodes_in_group("nav_solid"):
		if world.is_ancestor_of(c) and not c.is_queued_for_deletion():
			var t: Transform3D = world.global_transform.affine_inverse()*c.global_transform
			t.basis = t.basis*Basis.from_scale(c.shape.size)
			geo.add_faces(cube,t)
	if seal_locks:
		for door in world.get_tree().get_nodes_in_group("doors"):
			if world.is_ancestor_of(door) and door.lock_id!="":
				var t: Transform3D = world.global_transform.affine_inverse()*door.global_transform
				t.origin.y += 1.12
				t.basis = t.basis*Basis.from_scale(Vector3(1.16,2.24,.23))
				geo.add_faces(cube,t)
	NavigationServer3D.bake_from_source_geometry_data(mesh,geo)
	return mesh
