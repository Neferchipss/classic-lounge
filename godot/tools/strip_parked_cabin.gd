extends SceneTree
## Takes the parked west cabin out of the headset tower (assets/world/ride_tower.scn): city life (scripts/life.gd) moves its own copy up and down the west leg.
## A triangle goes when all three of its corners are corners of SM_LiftC_Cabin.glb (to the centimetre).   godot --headless -s res://tools/strip_parked_cabin.gd
func _init() -> void:
	var keys := {}
	var g: Node3D = load("res://assets/world/tower_pbr/SM_LiftC_Cabin.glb").instantiate()
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			for v in m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]: keys[_k(_world(m, g) * v)] = true
	var path := "res://assets/world/ride_tower.scn"; var t: Node3D = load(path).instantiate(); var gone := 0
	for p: MeshInstance3D in t.get_children():
		var old: ArrayMesh = p.mesh; var neu := ArrayMesh.new(); var changed := false
		for s in old.get_surface_count():
			var a := old.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array()
			for i in range(0, ix.size(), 3):
				if keys.has(_k(p.transform * v[ix[i]])) and keys.has(_k(p.transform * v[ix[i + 1]])) and keys.has(_k(p.transform * v[ix[i + 2]])): gone += 1; changed = true; continue
				keep.append(ix[i]); keep.append(ix[i + 1]); keep.append(ix[i + 2])
			a[Mesh.ARRAY_INDEX] = keep
			if keep.size() > 0: neu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); neu.surface_set_material(neu.get_surface_count() - 1, old.surface_get_material(s))
		if changed: p.mesh = neu
	print("[strip] cabin corners %d, triangles taken out %d" % [keys.size(), gone])
	if gone == 0: quit(); return
	var ps := PackedScene.new(); ps.pack(t); print("[strip] save ", ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)); quit()
func _k(v: Vector3) -> Vector3i: return Vector3i(roundi(v.x * 100.0), roundi(v.y * 100.0), roundi(v.z * 100.0))
func _world(n: Node3D, top: Node3D) -> Transform3D:
	var t := n.transform
	while n != top: n = n.get_parent(); t = n.transform * t
	return t
