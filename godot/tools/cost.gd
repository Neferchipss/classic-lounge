extends "res://tools/lift_view.gd"
## What one frame costs at each place of the evening: triangles/points, draw calls.   -- --out=x [--layers=1] [--headset]
func _stills(_o: String) -> void:
	var m := main; m.rig.bot = true
	while not m.get_node("City").started: await get_tree().process_frame
	for w in 200: await get_tree().process_frame
	m.rig.outside = false; m.lift.riding = false
	for a in OS.get_cmdline_user_args(): if a.begins_with("--lod="): get_viewport().mesh_lod_threshold = float(a.get_slice("=", 1))
	for place in ["aerial", "welcome", "approach", "cabin_low", "cabin_top"]:
		m.opening.set_air(place == "aerial")
		if place == "aerial": m.rig.global_position = Opening.feet(0.0, true); m.rig.yaw = Opening.yaw()
		elif place == "welcome": m.rig.global_position = Director.SQUARE; m.rig.yaw = Director.SQUARE_YAW; m.rig.pitch = 0.2
		elif place == "approach": m.rig.global_position = Director.WAY[0]; m.rig.yaw = Director.ARRIVE_YAW
		else:
			m.rig.yaw = 0.0; m.rig.pitch = 0.0; m.rig.global_position = m.lift.global_position; _go(0.0 if place == "cabin_low" else _top())
		m.rig.head = Vector3(0, 1.66, 0); m.set_process(false); m.rig.cam.transform = Transform3D(Basis(Vector3.UP, m.rig.yaw) * Basis(Vector3.RIGHT, m.rig.pitch), m.rig.head)
		for w in 8: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(_o + "/%s.jpg" % place)
		var names := []
		var all := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		for n in ["City", "Tower", "Centre", "Lift"]:
			var o := m.get_node_or_null(n)
			if o == null: continue
			var was: bool = o.visible; o.visible = false
			for w in 4: await RenderingServer.frame_post_draw
			names.append("%s %.2fM" % [n, (all - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)) / 1e6]); o.visible = was
		print("COST %-10s %.2fM primitives, %d draws | %s" % [place, all / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), ", ".join(names)])
	get_tree().quit()
