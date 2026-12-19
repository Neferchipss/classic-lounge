extends "res://tools/lift_view.gd"
## Stills from any place.  -- --out=DIR "--cam=name:x,y,z:x,y,z:fov;..." (eye, target, Godot metres) [--lift=floor height] [--hide=Node,Node] [--gold=1] [--turn=degrees the sunset moves] [--paint] (paint = every tower part its own plain colour)
func _opt(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k): return a.get_slice("=", 1) if "=" in a else "1"
	return d
func _v(s: String) -> Vector3: var q := s.split(","); return Vector3(float(q[0]), float(q[1]), float(q[2]))
func _stills(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out); main.rig.bot = true; main.prompt.hide(); main.brand.hide()
	while not main.get_node("City").started: await get_tree().process_frame
	for w in 60: await get_tree().process_frame
	var l := main.lift; var f := 0.0; var h := float(_opt("lift", "0.05"))
	while f < 1.0 and l.curve.sample_baked(l.length * f, true).y < h: f += 0.0005
	_go(f)
	for n in _opt("hide").split(",", false): for x in main.find_children(n, "Node3D", true, false): x.hide()
	if _opt("paint") == "1":
		var k := 0
		for p in main.get_node("Tower").find_children("SM_*", "Node3D", true, false):
			var m := StandardMaterial3D.new(); m.albedo_color = Color.from_hsv(fmod(k * 0.381, 1.0), 0.75, 0.95); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if _opt("paint") == "1" and _opt("flat") == "1" else BaseMaterial3D.SHADING_MODE_PER_PIXEL; k += 1; print("paint ", p.name, " ", m.albedo_color.to_html(false))
			for q in p.find_children("*", "MeshInstance3D", true, false) + ([p] if p is MeshInstance3D else []):
				for s in q.mesh.get_surface_count(): q.set_surface_override_material(s, m)
		var sun := DirectionalLight3D.new(); add_child(sun); sun.rotation = Vector3(-0.8, 0.6, 0); sun.light_energy = 1.0
	RenderingServer.global_shader_parameter_set("tower_gold", float(_opt("gold", "0"))); RenderingServer.global_shader_parameter_set("sky_turn", deg_to_rad(float(_opt("turn", "0"))))
	RenderingServer.global_shader_parameter_set("sky_light", float(_opt("light", "1")))
	if _opt("mesh") != "": var q: Node3D = load("res://scenes/world/city.tscn").instantiate(); q.position.y = float(_opt("mesh")); add_child(q); for w in 10: await get_tree().process_frame
	var c := Camera3D.new(); add_child(c); c.near = 0.05; c.far = 8000
	for s in _opt("cam").split(";", false):
		var q := s.split(":"); c.fov = float(q[3]) if q.size() > 3 else 70.0; c.look_at_from_position(_v(q[1]), _v(q[2])); c.make_current()
		for w in 10: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, q[0]])
	get_tree().quit()
