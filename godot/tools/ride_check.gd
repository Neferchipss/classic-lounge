extends "res://tools/lift_view.gd"
## Stills of the real game's city.  -- --out=DIR [--layers=1]
func _stills(out: String) -> void:
	while not main.get_node("City").started: await get_tree().process_frame
	main.rig.bot = true
	for s in [["1_front", 0.0, -0.2, 1.0], ["2_corner", -0.78, -0.2, 1.0], ["3_back", 3.14, -0.2, 1.0], ["4_mid", -0.78, -0.12, 0.55], ["5_low", 0.5, -0.2, 0.2], ["6_ground", 0.0, 0.0, 0.0]]:
		_go(s[3]); main.rig.yaw = s[1]; main.rig.pitch = s[2]
		for w in 12: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, s[0]])
	var t := Time.get_ticks_usec(); for w in 60: await RenderingServer.frame_post_draw
	print("ms a frame, ground: %.1f" % ((Time.get_ticks_usec() - t) / 60000.0)); _go(1.0); t = Time.get_ticks_usec(); for w in 60: await RenderingServer.frame_post_draw
	print("ms a frame, top: %.1f" % ((Time.get_ticks_usec() - t) / 60000.0)); get_tree().quit()
