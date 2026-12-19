extends Node
## Materials for the baked hall and cabin: copies of the tower materials with their baked light.  godot --headless --path . res://tools/build_bake.tscn
const D := "res://assets/materials/tower/"
const B := "res://assets/world/tower_bake/"
func _ready() -> void:
	for w in ["Hall", "Cabin"]:
		DirAccess.make_dir_recursive_absolute(D + w)
		for f in DirAccess.get_files_at(D):
			if not f.begins_with("M_Lift_"): continue
			var m: ShaderMaterial = load(D + f).duplicate()
			m.set_shader_parameter("env", load("res://assets/world/probes/%s.res" % w.to_lower()))
			if f != "M_Lift_Glass.tres":
				m.shader = load("res://shaders/tower_baked.gdshader"); m.set_shader_parameter("lm", load("%sLM_%s.png" % [B, w]))
			if w == "Hall" and f != "M_Lift_Glass.tres": m.set_shader_parameter("calm_sky", 1.0)
			if w == "Cabin" and f == "M_Lift_Glass.tres": m.shader = load("res://shaders/cabin_glass_window.gdshader")      # mirrors the lit cabin (city life, 18 Dec)
			if f == "M_Lift_RailIron.tres": m.set_shader_parameter("top_fade", 1.0)
			if f == "M_Lift_Lamp.tres": m.set_shader_parameter("tint", Color(1.0, 0.80, 0.56).linear_to_srgb())
			assert(ResourceSaver.save(m, D + w + "/" + f) == OK)
	print("bake materials done"); get_tree().quit()
