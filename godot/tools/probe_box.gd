extends SceneTree
## How many corners of the headset tower lie inside a box (the parked west cabin).   godot --headless -s res://tools/probe_box.gd
func _init() -> void:
	var t: Node3D = load("res://assets/world/ride_tower.scn").instantiate(); var lo := Vector3(-46, 9.5, -46); var hi := Vector3(-39, 16.8, -39); var n := 0; var names := {}
	for p: MeshInstance3D in t.get_children():
		for s in p.mesh.get_surface_count():
			var a := p.mesh.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for ix in a[Mesh.ARRAY_INDEX]:
				var w := p.transform * v[ix]
				if w.x > lo.x and w.x < hi.x and w.y > lo.y and w.y < hi.y and w.z > lo.z and w.z < hi.z: n += 1; names[p.name + " " + str(p.get_meta("mat"))] = true
	print("inside: ", n, " ", names.keys()); quit()
