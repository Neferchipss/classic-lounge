extends Node
## Puts the baked cabin into scenes/lift.tscn in place of the old box cabin, and the new tower into scenes/main.tscn. Run once.
func _ready() -> void:
	var l: Node3D = load("res://scenes/lift.tscn").instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	for n in ["Floor", "Ceiling", "Frame", "Panels", "Handrail", "Panes", "LampCages", "Lamps", "GateL", "GateR", "Cabin", "ButtonPost"]:
		if l.has_node(n): var o := l.get_node(n); l.remove_child(o); o.free()
	var c := Node3D.new(); c.name = "Cabin"; c.set_script(load("res://scripts/tower_pbr.gd")); c.set("sub", "Cabin/"); l.add_child(c); c.owner = l; l.move_child(c, 0)
	c.position = Vector3(-3.3 * 0.70710678, 0, 3.3 * 0.70710678 + 0.25)      # cabin file: origin on the rear line; guest spot: 25 cm in front of the middle
	var g: Node = load("res://assets/world/tower_bake/SM_Lift_Cabin_Baked.glb").instantiate(); c.add_child(g); g.owner = l
	var p := MeshInstance3D.new(); p.name = "ButtonPost"; var m := CylinderMesh.new(); m.top_radius = 0.03; m.bottom_radius = 0.03; m.height = 1.1; m.radial_segments = 14; m.rings = 0; p.mesh = m; p.cast_shadow = 0
	p.material_override = load("res://assets/materials/M_bronze.tres"); l.add_child(p); p.owner = l; var b: Node3D = l.get_node("Button"); var at := b.transform * Vector3(0, -0.02, -0.17); p.position = Vector3(at.x, 0.55, at.z)
	var s := PackedScene.new(); assert(s.pack(l) == OK); assert(ResourceSaver.save(s, "res://scenes/lift.tscn") == OK); print("ride built"); get_tree().quit()
