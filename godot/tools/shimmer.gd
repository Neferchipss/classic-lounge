extends "res://tools/lift_view.gd"
## Two stills 2 mm apart at six spots of the ride, to find shimmering highlights.  -- --out=DIR
func _stills(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out); main.rig.bot = true
	while not main.get_node("City").started: await get_tree().process_frame
	main.prompt.hide(); main.brand.hide(); var k := 0
	for s in [[0.0, 0.0, 0.0], [0.15, 0.0, 0.1], [0.15, -1.2, 0.2], [0.45, 0.6, 0.1], [0.73, 0.0, 0.0], [1.0, -1.2, 0.05]]:
		_go(s[0]); main.rig.yaw = s[1]; main.rig.pitch = s[2]
		for j in 2:
			for w in 12: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%d_%d.png" % [out, k, j]); main.rig.global_position += main.rig.cam.global_basis.x * 0.002
		k += 1
	get_tree().quit()
