extends "res://tools/lift_view.gd"
## Jumps straight to the toast and plays it to the end of the logo.   -- --out=DIR [--nokeys]  (no keys: a PC guest who does nothing, standing in a corner)
func _stills(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out); var m := main
	while not m.get_node("City").started: await get_tree().process_frame
	for w in 30: await get_tree().process_frame
	if "--nokeys" in OS.get_cmdline_user_args(): m.rig.head += Vector3(0.9, 0, 0.6); m.rig.yaw = -1.2
	else: m.rig.yaw = 0.0
	m.waiting_for_guest = false
	for k in m.beats.size(): if m.beats[k].id == "toast": m._go(k)
	m.backdrop.show_at(""); m.opening.set_air(false); m._look("ride"); m.rig.outside = false; m.rig.lead = NAN; m.rig.turn = false; m.lift.set_gate(0.0); m._fade(0.0, 0.1); m.get_node("City").show()
	m.rig.global_position += m.lift.global_position - Vector3(m.rig.cam.global_position.x, m.rig.global_position.y, m.rig.cam.global_position.z)
	var n := 0; var last := -1.0; var clock := 0.0
	while m.id() in ["toast", "signature"]:
		await RenderingServer.frame_post_draw
		clock += get_process_delta_time()
		if not "--nokeys" in OS.get_cmdline_user_args() and clock > 1.0 and clock < 1.2:
			var e := InputEventKey.new(); e.keycode = KEY_E; e.physical_keycode = KEY_E; e.pressed = clock < 1.1; Input.parse_input_event(e)     # a short tap
		if clock - last >= 0.5:
			last = clock; get_viewport().get_texture().get_image().save_png("%s/%02d_%s_%s.png" % [out, n, m.id(), m.toast.state]); n += 1
	get_tree().quit()
