extends "res://tools/lift_view.gd"
## Stills of the ride and the standing places, as the evening lights them.   -- --out=DIR [--headset] [--fullshade] [--near] (how close each tower part comes)
const VIEWS := [["hall", 1.57, -0.05], ["low", 0.0, -0.1], ["low", -1.2, 0.1], ["mid", 0.0, -0.35], ["mid", 1.5, -0.2], ["mid", -2.4, 0.2], ["top", 0.0, -0.2], ["top", 1.2, -0.1], ["top", -1.2, -0.1]]
func _stills(o: String) -> void:
	var m := main; m.rig.bot = true
	while not m.get_node("City").started: await get_tree().process_frame
	for w in 60: await get_tree().process_frame
	m.set_process(false); m.rig.outside = false; m._look("ride"); m.opening.set_air(false); m.get_node("City").set_air(false); RenderingServer.global_shader_parameter_set("sky_turn", 0.0); m.rig.set_veil(0.0); m.prompt.hide()
	m.backdrop.show_at("top") if "--top" in OS.get_cmdline_user_args() else m.backdrop.show_at("")
	for a in OS.get_cmdline_user_args(): if a.begins_with("--lod="): get_viewport().mesh_lod_threshold = float(a.get_slice("=", 1))
	if "--near" in OS.get_cmdline_user_args(): _near()
	for k in VIEWS.size():
		var v: Array = VIEWS[k]; var f := _top() * {"hall": 0.0, "low": 0.0, "mid": 0.45, "top": 1.0}[v[0]] as float; _go(f)
		var at: Vector3 = m.start_spot() if v[0] == "hall" else m.lift.global_position
		m.rig.global_position = at; m.rig.cam.transform = Transform3D(Basis(Vector3.UP, v[1]) * Basis(Vector3.RIGHT, v[2]), Vector3(0, 1.62, 0))
		for w in 8: await RenderingServer.frame_post_draw
		print("TRIS %d_%s %.2fM %d draws" % [k, v[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		get_viewport().get_texture().get_image().save_png("%s/%d_%s.png" % [o, k, v[0]])
	get_tree().quit()


func _near() -> void:
	var l := main.lift; var eyes := []
	for f in [0.0, 0.15, 0.3, 0.45, 0.6, 0.75, 0.9, 1.0]: eyes.append(l.curve.sample_baked(l.toast_at * f, true) + Vector3(0, 1.62, 0))
	print("EYES ", eyes)
	for n: MeshInstance3D in main.get_node("Tower").find_children("*", "MeshInstance3D", true, false):
		var line := ""; var tris := 0; var pts := PackedVector3Array()
		for s in n.mesh.get_surface_count(): var a := n.mesh.surface_get_arrays(s); pts.append_array(a[Mesh.ARRAY_VERTEX]); tris += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		for e in eyes:
			var b := 1e9; var p: Vector3 = n.global_transform.affine_inverse() * e
			for q in pts: b = minf(b, p.distance_squared_to(q))
			line += "%6.1f" % sqrt(b)
		print("NEAR %-34s %7d tris %2d surf %s" % [n.name, tris, n.mesh.get_surface_count(), line])
