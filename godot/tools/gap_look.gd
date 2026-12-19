extends "res://tools/lift_view.gd"
## Paris alone, from places between the pictures. Run three times and compare: the full PC city, --headset, --headset --plaindots.   -- --out=DIR
func _stills(o: String) -> void:
	DirAccess.make_dir_recursive_absolute(o); var m := main; m.rig.bot = true; var city: CityCloud = m.get_node("City")
	while not city.started or (city.layers > 1 and city.loaded < city.layers): await get_tree().process_frame
	for w in 30: await get_tree().process_frame
	m.set_process(false); m.prompt.hide(); m.rig.set_veil(0.0); m.opening.set_air(false); m.opening.show_title(0.0); m.opening.show_terms(0.0); m._look("ride"); m.backdrop.show_at(""); RenderingServer.global_shader_parameter_set("sky_turn", 0.0)
	for h in m.rig.hands: h.hide(); h.arm.hide()
	m.lift.hide(); m.get_node("Tower").hide(); if not "--square" in Director.args(): m.get_node("Centre").hide()
	for u: float in [0.04, 0.13, 0.36, 0.60, 0.835, 0.945, 1.0]:
		_go(u * _top()); m.lift.at = m.lift.toast_at * u; m.lift.set_process(false); m.lift.set_physics_process(false); var eye: Vector3 = m.lift.curve.sample_baked(m.lift.toast_at * u, true) + Vector3(0, 1.64, 0)
		for v in [["river", Vector3(-0.18, 0.0, 0)], ["left", Vector3(-0.18, 0.95, 0)]]:
			m.rig.cam.fov = 45.0; m.rig.cam.global_transform = Transform3D(Basis.from_euler(v[1]), eye)
			for w in 5: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [o, v[0], int(u * 1000) / 10])
	get_tree().quit()
