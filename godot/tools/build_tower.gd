extends Node
## Materials and scene for the textured tower.  godot --headless --path . res://tools/build_tower.tscn
const P := "res://assets/world/tower_pbr/"
const D := "res://assets/materials/tower/"
func _mat(n: String, tex: String, q := {}) -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/tower_pbr.gdshader")
	if tex != "": for e in [["bc", "BC"], ["nrm", "N"], ["orm", "ORM"]]: m.set_shader_parameter(e[0], load("%stextures/T_%s_%s.png" % [P, tex, e[1]]))
	m.set_shader_parameter("env", load("res://assets/world/probes/tower.res"))
	for k in q: m.set_shader_parameter(k, q[k])
	assert(ResourceSaver.save(m, D + n + ".tres") == OK)
func _c(r: float, g: float, b: float) -> Color: return Color(r, g, b, 1.0).linear_to_srgb()
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(D)
	_mat("M_Tower_Iron", "Iron", {"rough_mul": 0.95, "paint_mul": Vector3(0.70, 0.80, 1.00), "rust": 0.8}); _mat("M_Tower_IronPlate", "IronPlate", {"rough_mul": 0.95, "paint_mul": Vector3(0.70, 0.80, 1.00), "rust": 0.8}); _mat("M_Tower_Stone", "Stone", {"lamps": 0.5}); _mat("M_Tower_Floor", "Terrace", {"lamps": 0.5})
	_mat("M_Tower_Plain", "", {"tint": Color(1, 1, 1, 1), "flat_rough": 0.55, "lamps": 0.5, "facade": 1.0}); _mat("M_Tower_Glass", "", {"tint": _c(0.02, 0.03, 0.04), "flat_rough": 0.06, "lamps": 0.3})
	_mat("M_Lift_Yellow", "Iron", {"tint": _c(0.78, 0.38, 0.015), "bump": 0.3, "rough_mul": 0.55, "grime": 0.3}); _mat("M_Lift_Brown", "Iron", {"tint": _c(0.06, 0.026, 0.018), "bump": 0.5, "rough_mul": 0.7}); _mat("M_Lift_Wheel", "Iron", {"tint": _c(0.5, 0.085, 0.025), "bump": 0.5, "rough_mul": 0.75})
	_mat("M_Lift_RailIron", "Iron", {"rough_mul": 0.95, "paint_mul": Vector3(0.70, 0.80, 1.00), "rust": 0.8}); _mat("M_Lift_Stone", "Stone", {"lamps": 0.5}); _mat("M_Lift_Floor", "Terrace", {"lamps": 0.5}); _mat("M_Lift_CabinFloor", "CabinFloor", {"gain": 1.6, "rough_mul": 0.85})
	_mat("M_Lift_Metal", "", {"tint": _c(0.62, 0.60, 0.57), "flat_rough": 0.24, "metal": 1.0}); _mat("M_Lift_Brass", "", {"tint": _c(0.86, 0.60, 0.25), "flat_rough": 0.28, "metal": 1.0}); _mat("M_Lift_Sign", "", {"tint": _c(0.012, 0.013, 0.016), "flat_rough": 0.3})
	_mat("M_Lift_Shaft", "IronPlate", {"tint": Color(0.80, 0.74, 0.70, 0.0), "rough_mul": 0.8, "lamps": 0.0, "self_light": 2.6, "grime": 0.6})
	_mat("M_Lift_Lamp", "", {"tint": _c(1.0, 0.62, 0.28), "flat_rough": 0.5, "emit": 7.0}); var g := ShaderMaterial.new(); g.shader = load("res://shaders/tower_glass.gdshader"); g.set_shader_parameter("env", load("res://assets/world/probes/tower.res")); ResourceSaver.save(g, D + "M_Lift_Glass.tres")
	for f in DirAccess.get_files_at("res://assets/materials"):      # button, tray, glasses, hands
		var c := load("res://assets/materials/" + f) as ShaderMaterial
		if c and c.shader.resource_path.contains("/cabin"): c.set_shader_parameter("env", load("res://assets/world/probes/cabin.res")); ResourceSaver.save(c, "res://assets/materials/" + f)
	var t := Node3D.new(); t.name = "Tower"; t.set_script(load("res://scripts/tower_pbr.gd"))
	for f in DirAccess.get_files_at(P):
		if f.ends_with(".glb") and not f in ["SM_Lift_Cabin.glb", "SM_Boarding_Hall.glb"]:
			var i: Node = load(P + f).instantiate(); i.name = f.get_basename(); t.add_child(i); i.owner = t
	var h: Node = load("res://assets/world/tower_bake/SM_Boarding_Hall_Baked.glb").instantiate(); var hold := Node3D.new(); hold.name = "Hall"; hold.set_script(load("res://scripts/tower_pbr.gd")); hold.set("sub", "Hall/"); t.add_child(hold); hold.owner = t; hold.add_child(h); h.owner = t
	var s := PackedScene.new(); assert(s.pack(t) == OK); assert(ResourceSaver.save(s, "res://scenes/world/tower_pbr.tscn") == OK); print("built ", t.get_child_count(), " parts"); get_tree().quit()
