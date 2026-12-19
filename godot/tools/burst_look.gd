extends "res://tools/lift_view.gd"
## The splash and the logo burst, moment by moment, from the guest's eyes.   -- --out=DIR [--times=0.3,1,2]  [--side]
func _stills(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out); var m := main; m.rig.bot = true; m.prompt.hide(); m.brand.hide()
	while not m.get_node("City").started: await get_tree().process_frame
	for w in 40: await get_tree().process_frame
	m.backdrop.show_at(""); m.get_node("City").show(); m.set_process(false); m.opening.set_air(false); m._look("ride"); m.rig.set_veil(0.0); m.lift.set_gate(0.0)
	for h in m.rig.hands: h.hide()
	var times := "0.08,0.25,0.5,0.8,1.2,1.7,2.2,2.6,2.9,3.04,3.12,3.25,3.5,4.0,5.5"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--times="): times = a.trim_prefix("--times=")
	var l := m.lift; var cam: Camera3D = m.rig.cam; cam.fov = 75.0
	var eye := Vector3(0.75, 1.75, 0.0) if "--side" in OS.get_cmdline_user_args() else Vector3(0, 1.66, 0.02)
	cam.global_transform = Transform3D(Basis(), l.to_global(eye)).looking_at(l.to_global(Vector3(0, 1.62, -1.0)))
	m.toast.visible = true
	for i in 2: m.toast.glasses[i].transform = m.toast._stand(Vector3(-0.0655 if i == 0 else 0.0655, 1.495, -0.53), -0.24 if i == 0 else 0.24)
	m.burst.start(m.toast.bowl(0), m.toast.bowl(1)); m.burst.set_process(false)
	for s in times.split(","):
		var t := float(s); m.burst.clock = t; m.burst._pose()
		m.glow = 0.8; m.burst.gone = clampf((t - 9.0) / 1.6, 0.0, 1.0)      # from 9 s on: the logo melting away
		for w in 4: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%05.2f.png" % [out, t])
	get_tree().quit()
