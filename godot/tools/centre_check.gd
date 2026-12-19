extends "res://tools/lift_view.gd"
## Stills and timings of the square.  -- --out=DIR [--centre=dots] [--only=a,b]
func _stills(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	while not main.get_node("City").started: await get_tree().process_frame
	for w in 90: await get_tree().process_frame
	main.rig.bot = true; var only := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--only="): only = a.get_slice("=", 1)
	# name, yaw, pitch, lift 0..1, or a free spot for the eyes
	for s in [["a_start", 0.0, 0.02, 0.0, Vector3(45, 1.66, -39.5)], ["b_start_right", -1.2, 0.05, 0.0, Vector3(45, 1.66, -39.5)], ["c_start_back", 2.6, 0.02, 0.0, Vector3(45, 1.66, -39.5)], ["d_trees", -0.75, 0.12, 0.0, Vector3(52, 1.7, -58)], ["k_air_25", -0.6, -0.35, 0.0, Vector3(30, 25, -10)], ["l_air_back", 2.9, -0.55, 0.0, Vector3(10, 90, -20)], ["m_air_right", -1.4, -0.45, 0.0, Vector3(10, 90, -20)], ["n_air_front", 0.0, -0.75, 0.0, Vector3(0, 116, 0)], ["e_lift_15", -1.0, -0.3, 0.15, null], ["f_lift_30", -0.5, -0.35, 0.3, null], ["g_lift_50", 0.6, -0.5, 0.5, null], ["h_top_front", 0.0, -0.45, 1.0, null], ["i_top_right", -1.57, -0.5, 1.0, null], ["j_top_back", 3.14, -0.45, 1.0, null]]:
		if only != "" and not (s[0] as String).get_slice("_", 0) in only.split(","): continue
		_go(s[3]); main.rig.yaw = s[1]; main.rig.pitch = s[2]; main.lift.visible = s[4] == null; main.get_node("Tower").visible = not "_air" in s[0]
		var c: Camera3D = main.rig.cam; var free: Camera3D = null
		if s[4] != null: free = Camera3D.new(); add_child(free); free.fov = c.fov; free.far = c.far; free.near = 0.05; free.global_transform = Transform3D(Basis(Vector3.UP, s[1]) * Basis(Vector3.RIGHT, s[2]), s[4]); free.current = true
		for w in 12: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, s[0]])
		var v := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(v, true); var g := 0.0
		for w in 60: await RenderingServer.frame_post_draw; g += RenderingServer.viewport_get_measured_render_time_gpu(v)
		print("%-14s graphics card %.2f ms   triangles %.2f million" % [s[0], g / 60, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
		if free: c.current = true; free.queue_free()
	get_tree().quit()
