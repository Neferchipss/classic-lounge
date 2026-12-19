extends "res://tools/lift_view.gd"
## Fast stills: jumps to a height and looks, no ride.  -- --out=DIR "--at=83:0,83:45,105:0"   (height of the guest's eyes in m : degrees left of the river : optional degrees up)
func _stills(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out); main.rig.bot = true; main.prompt.hide(); main.brand.hide()
	while not main.get_node("City").started: await get_tree().process_frame
	for w in 60: await get_tree().process_frame
	var l := main.lift
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			for s in a.trim_prefix("--at=").split(","):
				var q := s.split(":"); var f := 0.0
				while f < 1.0 and l.curve.sample_baked(l.length * f, true).y + 1.66 < float(q[0]): f += 0.002
				_go(f); main.rig.yaw = deg_to_rad(float(q[1])); main.rig.pitch = deg_to_rad(float(q[2])) if q.size() > 2 else -0.08
				for w in 10: await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, s.replace(":", "_")])
	get_tree().quit()
