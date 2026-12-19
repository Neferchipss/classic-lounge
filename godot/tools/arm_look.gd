extends "res://tools/lift_view.gd"
## The toast as the guest sees it, with the wrist turned in different ways, and the headset menu.   -- --out=DIR
func _stills(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out); var m := main; m.rig.bot = true; m.prompt.hide(); m.brand.hide(); var cam: Camera3D = m.rig.cam
	while not m.get_node("City").started: await get_tree().process_frame
	for w in 40: await get_tree().process_frame
	m.set_process(false); m.opening.set_air(false); m._look("ride"); m.rig.set_veil(0.0); m.lift.set_gate(0.0); m.backdrop.show_at("top" if m.small() else ""); RenderingServer.global_shader_parameter_set("sky_turn", 0.0)
	for h in m.rig.hands: h.hide(); h.arm.hide()
	m.rig.global_position = m.lift.global_position; m.rig.head = Vector3(0, 1.66, 0); cam.fov = 95.0; m.toast.appear(); var h: Hand = m.rig.hands[1]; h.holding = true; m.toast.mine = 1; m.toast._held = true; h.wanted = true
	var eye := Vector3(0, 1.66, 0)
	for v in [["a_natural", Vector3(-0.05, 0.2, 1.35), Vector3(0.20, -0.30, -0.42)], ["b_palm_down", Vector3(0, 0.1, 0), Vector3(0.22, -0.32, -0.40)], ["c_controller", Vector3(0.4, 0.3, 0.6), Vector3(0.24, -0.28, -0.38)], ["d_stretched", Vector3(0, 0, 1.5), Vector3(0.08, -0.20, -0.55)], ["e_look_left", Vector3(0, 0, 1.5), Vector3(0.15, -0.25, -0.45)], ["f_look_down", Vector3(0, 0, 1.5), Vector3(0.18, -0.30, -0.42)]]:
		var look := Vector3(-0.22, {"e_look_left": 0.75}.get(v[0], 0.0), 0); if v[0] == "f_look_down": look.x = -0.75
		cam.transform = Transform3D(Basis.from_euler(look), eye); h.sim_frame = Transform3D(Basis.from_euler(v[1]), eye + v[2]); h.sim_curl = 0.3
		for w in 260: h.shoulder = m.rig.to_global(eye + Vector3(0.19, -0.25, 0.07)); h.update(false, null, 0.014); m.toast.tick(0.014, m.rig.hands, cam.global_position, true); if m.toast.state == "raised": m.toast.state = "taken"; m.toast._since = 0.0
		for w in 6: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, v[0]])
	m.toast.reset(); h.hide(); h.arm.hide(); m.backdrop.show_at("aerial"); m.rig.global_position = Opening.feet(0.0, true); cam.fov = 75.0; cam.transform = Transform3D(Basis(Vector3.UP, Opening.yaw()) * Basis(Vector3.RIGHT, Opening.PITCH), eye)
	m.lift.hide(); m.lobby.show_up()
	for w in 60: m.lobby.tick(0.014); m.lobby._lit = [1.0, 0.0]; m.lobby.show(); await get_tree().process_frame
	m.lobby._buttons[0].material_override.set_shader_parameter("lit", 1.0)
	for w in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/menu.png"); get_tree().quit()
