extends "res://tools/lift_view.gd"
## The lift button up close and from the guest's spot, dark and lit, and what one frame costs.   -- --out=DIR
func _stills(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out); var m := main; m.rig.bot = true; m.prompt.hide(); m.brand.hide()
	while not m.get_node("City").started: await get_tree().process_frame
	for w in 40: await get_tree().process_frame
	m.set_process(false); m.opening.set_air(false); m._look("ride"); m.rig.set_veil(0.0); m.toast.hide(); m.lift.set_gate(0.0)
	RenderingServer.global_shader_parameter_set("sky_turn", 0.0)
	for h in m.rig.hands: h.hide()
	var cam: Camera3D = m.rig.cam; var b: Node3D = m.lift.button; cam.fov = 60.0
	for lit in [0.0, 1.0]:
		m.lift._glow(1.6 * lit)
		for v in [["guest", m.lift.to_global(Vector3(0.0, 1.66, 0.35)), 75.0], ["near", b.global_transform * Vector3(-0.12, 0.16, 0.62), 50.0], ["close", b.global_transform * Vector3(0.10, 0.05, 0.28), 50.0]]:
			cam.fov = v[2]; cam.global_transform = Transform3D(Basis(), v[1]).looking_at(b.global_position if v[0] != "guest" else b.global_position + Vector3(-0.25, 0.1, -0.2))
			for w in 8: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, v[0], "lit" if lit > 0 else "dark"])
	get_tree().quit()
