extends "res://tools/lift_view.gd"
## Clean stills and a slow camera move from the top for client updates.  -- --out=DIR [--video]
const SHOTS := [["top_front", 0.0, -0.10, 116.0], ["top_left", 1.35, -0.12, 116.0], ["top_frontleft", 0.7, -0.12, 116.0], ["top_right", -1.2, -0.14, 116.0], ["top_back", 3.14, -0.14, 116.0], ["mid_front", 0.15, -0.12, 60.0], ["down_square", 2.2, -0.7, 60.0]]
func _stills(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	while not main.get_node("City").started: await get_tree().process_frame
	for w in 60: await get_tree().process_frame
	main.rig.bot = true; main.rig.get_node("HandL").hide(); main.rig.get_node("HandR").hide(); _go(1.0); main.lift.visible = false
	var c := Camera3D.new(); add_child(c); c.fov = 58.0; c.far = main.rig.cam.far; c.near = 0.05; c.current = true
	if "--video" in OS.get_cmdline_user_args():
		main.get_node("Tower").visible = false
		var n := 480
		for i in n:
			var t := smoothstep(0.0, 1.0, float(i) / (n - 1))
			c.transform = Transform3D(Basis(Vector3.UP, lerpf(1.45, -0.75, t)) * Basis(Vector3.RIGHT, lerpf(-0.07, -0.13, t)), Vector3(0, lerpf(112.0, 118.0, t), -24))
			for w in (12 if i == 0 else 1): await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/v_%04d.jpg" % [out, i], 0.95)
	else:
		for s in SHOTS:
			main.get_node("Tower").visible = false
			c.transform = Transform3D(Basis(Vector3.UP, s[1]) * Basis(Vector3.RIGHT, s[2]), Vector3(0, s[3], -24))
			for w in 14: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, s[0]])
		main.get_node("Tower").visible = true
		for s in [["toast_river", 0.0, 0.0, Vector3(16, 83, -16)], ["toast_left", 0.75, 0.0, Vector3(16, 83, -16)], ["square_back", 2.4, 0.2, Vector3(45, 1.66, -40.5)], ["square_wide", 2.2, 0.35, Vector3(20, 1.7, -30)], ["square_lamps", 0.9, 0.12, Vector3(30, 1.7, 10)], ["far", 2.6, 0.62, Vector3(80, 1.7, -150)]]:
			c.transform = Transform3D(Basis(Vector3.UP, s[1]) * Basis(Vector3.RIGHT, s[2]), s[3])
			for w in 14: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, s[0]])
	get_tree().quit()
