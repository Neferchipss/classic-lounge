extends "res://tools/lift_view.gd"
## Photographs all directions around three spots, unprocessed light, for scripts/probes.py.  --rendering-method forward_plus ... -- --out=DIR
func _stills(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	while not main.get_node("City").started: await get_tree().process_frame
	for w in 90: await get_tree().process_frame
	var env: Environment = main.get_node("Environment").environment.duplicate(); env.tonemap_mode = Environment.TONE_MAPPER_LINEAR; env.tonemap_exposure = 1.0
	main.rig.bot = true; for h in ["HandL", "HandR"]: main.rig.get_node(h).hide()
	main.prompt.hide(); main.brand.hide(); main.toast.hide(); main.rig.cam.get_node("Veil").hide()
	var sv := SubViewport.new(); sv.size = Vector2i(512, 512); sv.use_hdr_2d = true; sv.msaa_3d = Viewport.MSAA_4X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(sv); sv.world_3d = get_viewport().world_3d
	var c := Camera3D.new(); c.fov = 90.0; c.near = 0.05; c.far = main.rig.cam.far; c.environment = env; sv.add_child(c); c.current = true
	var l := main.lift
	for p in [["hall", false], ["cabin", true], ["tower", false]]:
		if p[0] == "hall": l._place(l.curve.sample_baked(0.0))
		else: l._place(l.curve.sample_baked(l.toast_at, true))
		l.visible = p[0] != "tower"
		var at: Vector3 = {"hall": l.to_global(l.from_uw(Vector2(3.2, 3.9), 1.7)), "cabin": l.to_global(l.from_uw(Vector2(3.4, 0.0), 1.45)), "tower": l.to_global(l.from_uw(Vector2(6.4, 0.0), 1.5))}[p[0]]
		var dirs := [[Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.UP], [Vector3.UP, Vector3.BACK], [Vector3.DOWN, Vector3.FORWARD], [Vector3.BACK, Vector3.UP], [Vector3.FORWARD, Vector3.UP]]
		for i in 6:
			c.global_transform = Transform3D(Basis.looking_at(dirs[i][0], dirs[i][1]), at)
			for w in 8: await RenderingServer.frame_post_draw
			var im := sv.get_texture().get_image(); im.convert(Image.FORMAT_RGBAH); var f := FileAccess.open("%s/%s_%d.bin" % [out, p[0], i], FileAccess.WRITE); f.store_buffer(im.get_data()); f.close()
	get_tree().quit()
