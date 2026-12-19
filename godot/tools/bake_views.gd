extends "res://tools/lift_view.gd"
## Takes the 360 degree pictures that stand in for the far world in the headset browser and on phones (scripts/backdrop.gd shows them).
## Run on the PC with the full city, Mobile renderer:   godot --path godot res://tools/bake_views.tscn -- --out=DIR [--only=aerial] [--size=2048]
## Afterwards DIR holds previews; the packed pictures are in assets/world/views/.
const FACES := [[Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.UP], [Vector3.UP, Vector3.FORWARD], [Vector3.DOWN, Vector3.BACK], [Vector3.BACK, Vector3.UP], [Vector3.FORWARD, Vector3.UP]]
func _stills(o: String) -> void:
	var m := main; m.rig.bot = true; var size := 2048; var faces := ""; var only := ""; var grow := 2.6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = a.get_slice("=", 1)
		if a.begins_with("--grow="): grow = float(a.get_slice("=", 1))
		if a.begins_with("--size="): size = int(a.get_slice("=", 1))
		if a.begins_with("--faces="): faces = a.get_slice("=", 1)      # take finished faces (face_K.png) from this folder for the top view instead of drawing them (scripts/top_detail.py)
	var bare := "--bare" in OS.get_cmdline_user_args()      # the top view without the tower: tells scripts/top_detail.py where the iron is
	var city: CityCloud = m.get_node("City")
	while city.loaded < city.layers: await get_tree().process_frame
	m.set_process(false); m.rig.set_veil(0.0); m.prompt.hide(); m.opening.show_title(0.0); m.opening.show_terms(0.0); m.rig.hide()
	var under: Array[ShaderMaterial] = []; var extra := []
	for u in [[5.0, 1.2], [11.0, 5.0]]:         # [how big, how far under]
		var b: ShaderMaterial = city.mat.duplicate(); b.set_shader_parameter("grow", u[0]); b.set_shader_parameter("behind", u[1]); under.append(b)
		for r in city._rids: var i := RenderingServer.instance_create2(r[0], get_world_3d().scenario); RenderingServer.instance_geometry_set_material_override(i, b.get_rid()); extra.append(i)
	DirAccess.make_dir_recursive_absolute("res://assets/world/views")
	var vp := SubViewport.new(); vp.size = Vector2i(size * 2, size * 2); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.mesh_lod_threshold = 0.5; add_child(vp)
	var cam := Camera3D.new(); cam.fov = 90.0; cam.near = 0.1; cam.far = 22000.0; vp.add_child(cam)
	var soft := ShaderMaterial.new(); soft.shader = load("res://shaders/city_floor.gdshader"); soft.set_shader_parameter("city", load("res://assets/world/city_floor.png"))
	var floor_: MeshInstance3D = city.get_children().filter(func(c): return c is MeshInstance3D)[0]; var dark: Material = floor_.mesh.material
	for n: String in Backdrop.SPOTS + range(Backdrop.RIDE.size()).map(func(k): return "ride%d" % k):
		if only and not n.begins_with(only): continue
		var ride := n.begins_with("ride"); city.show(); floor_.mesh.material = soft if ride else dark; m.get_node("Centre").visible = not ride; m.get_node("Tower").visible = not ride
		var air := n == "aerial"; var top := n == "top"
		m._look("ride" if top or ride else n); m.opening.set_air(air); city.set_air(air)
		if air: city.mat.set_shader_parameter("grow", grow)
		for i in extra: RenderingServer.instance_set_visible(i, air)
		RenderingServer.global_shader_parameter_set("sky_turn", deg_to_rad(Opening.SUN_TURN) if air else 0.0)
		_go(_top() if top else 0.0); m.lift.visible = not top and not ride
		for p in m.get_node("Tower").find_children("*", "GeometryInstance3D", true, false): p.visible = not (top and (bare or Backdrop.stays(p.name)))
		cam.global_position = Backdrop.eye(n, m); print("EYE %s %.3f %.3f %.3f" % [n, cam.global_position.x, cam.global_position.y, cam.global_position.z])
		var all := PackedByteArray(); var sheet := Image.create(size * 3, size * 2, false, Image.FORMAT_RGB8)
		for k in 6:
			cam.look_at(cam.global_position + FACES[k][0], FACES[k][1]); cam.make_current()
			for w in 6: await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.resize(size, size, Image.INTERPOLATE_LANCZOS)
			var fd := faces + ("" if top else "/" + n)      # ride pictures: DIR/rideK/face_K.png
			if (top or ride) and faces != "" and FileAccess.file_exists(fd + "/face_%d.png" % k): img = Image.load_from_file(fd + "/face_%d.png" % k); img.convert(Image.FORMAT_RGB8)
			if ride and k == 2: img.fill(Color.BLACK)      # never looked at: the dots end at the horizon
			elif ride and k != 3: img.fill_rect(Rect2i(0, 0, size, int(size * 0.12)), Color.BLACK)
			sheet.blit_rect(img, Rect2i(0, 0, size, size), Vector2i(k % 3 * size, k / 3 * size))
			img.flip_x(); img.generate_mipmaps(); img.compress(Image.COMPRESS_ETC2, Image.COMPRESS_SOURCE_GENERIC)
			if k == 0: print("VIEW ", n, " format ", img.get_format(), " bytes ", img.get_data().size())
			all.append_array(img.get_data())
		sheet.save_jpg(o + "/view_%s.jpg" % n, 0.9)
		if top or ride: sheet.save_png(o + "/view_%s%s.png" % [n, "_bare" if bare else ""])
		if bare: continue       # a measuring picture only, not packed
		var z := all.compress(FileAccess.COMPRESSION_DEFLATE)
		var f := FileAccess.open("res://assets/world/views/view_%s_%d_%d.bin" % [n, size, all.size()], FileAccess.WRITE); f.store_buffer(z); f.close()
		print("VIEW %s %.1f MB, packed %.1f MB" % [n, all.size() / 1e6, z.size() / 1e6])
	for i in extra: RenderingServer.free_rid(i)
	get_tree().quit()
