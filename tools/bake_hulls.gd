extends SceneTree

# Splits every prop model into a few convex pieces (V-HACD) and saves their points, in the model's own
# space, to assets/models/hulls.json. Decomposition takes up to a second a model, too slow to do on a
# phone at level start, so it is baked here and rerun whenever MODELS changes:
#   godot --headless --path . --script res://tools/bake_hulls.gd

const OUT := "res://assets/models/hulls.json"

func _init() -> void:
	var settings := MeshConvexDecompositionSettings.new()
	settings.max_convex_hulls = 8
	settings.resolution = 100000
	settings.max_concavity = 0.002
	settings.max_num_vertices_per_convex_hull = 32
	var baked := {}
	var paths: Array = PropKit.MODELS.values()
	for path: String in paths:
		if baked.has(path): continue
		var model: Node3D = load(path).instantiate()
		get_root().add_child(model)
		# Every part of the model merged into one mesh, so a model built from many parts (the animals are
		# one per limb) still comes out as at most max_convex_hulls pieces.
		var merged := SurfaceTool.new()
		merged.begin(Mesh.PRIMITIVE_TRIANGLES)
		var stack: Array = [[model,Transform3D.IDENTITY]]
		while not stack.is_empty():
			var item: Array = stack.pop_back()
			var node: Node3D = item[0]
			var to_root: Transform3D = item[1]
			for child in node.get_children():
				if child is Node3D: stack.append([child,to_root*child.transform])
			if node is MeshInstance3D and node.mesh:
				for surface in node.mesh.get_surface_count():
					merged.append_from(node.mesh,surface,to_root)
		var whole := MeshInstance3D.new()
		whole.mesh = merged.commit()
		get_root().add_child(whole)
		whole.create_multiple_convex_collisions(settings)
		var pieces: Array = []
		for body in whole.get_children():
			if not body is StaticBody3D: continue
			for collider in body.get_children():
				if not (collider is CollisionShape3D and collider.shape is ConvexPolygonShape3D): continue
				var flat: Array = []
				for point: Vector3 in collider.shape.points:
					var p: Vector3 = body.transform*(collider.transform*point)
					flat.append_array([snappedf(p.x,0.0001),snappedf(p.y,0.0001),snappedf(p.z,0.0001)])
				if flat.size()>=12: pieces.append(flat)
		whole.queue_free()
		model.queue_free()
		baked[path] = pieces
		print("%s: %d pieces" % [path.get_file(),pieces.size()])
	var file := FileAccess.open(OUT,FileAccess.WRITE)
	file.store_string(JSON.stringify(baked))
	file.close()
	quit()
