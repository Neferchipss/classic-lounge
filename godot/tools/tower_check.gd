extends "res://tools/lift_view.gd"
## Stills of the tower from where the guest is.  -- --out=DIR [--tower=file.bin] [--faces] [--nolod] [--only=a,b]
const VIEWS := [["a_start", 0.0, 0.1, 0.0, Vector3(45, 1.66, -40.5)], ["b_start_up", 0.7, 0.7, 0.0, Vector3(45, 1.66, -40.5)], ["c_start_back", 2.4, 0.35, 0.0, Vector3(45, 1.66, -40.5)], ["d_beside", 1.9, 0.15, 0.0, Vector3(50, 1.66, -46)], ["e_5", -0.4, 0.0, 0.05, null], ["f_15", -1.0, 0.0, 0.15, null], ["g_30", 0.8, 0.1, 0.3, null], ["h_50", 0.6, 0.1, 0.5, null], ["i_50_right", -1.2, 0.0, 0.5, null], ["j_70", 0.4, 0.0, 0.7, null], ["k_top_right", -1.57, 0.1, 1.0, null], ["l_top_back", 3.14, 0.1, 1.0, null], ["m_far", 2.6, 0.75, 0.0, Vector3(80, 1.7, -150)]]
func _arg(n: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + n: return "1"
		if a.begins_with("--" + n + "="): return a.get_slice("=", 1)
	return ""

static func read_mesh(f: String) -> ArrayMesh:
	var b := FileAccess.get_file_as_bytes(f); var nv := b.decode_s32(0); var nt := b.decode_s32(4); var o := 8
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12
	var cb := b.slice(o, o + nv * 4); o += nv * 4; var c := PackedColorArray(); c.resize(nv)
	for i in nv: c[i] = Color8(cb[i * 4], cb[i * 4 + 1], cb[i * 4 + 2])
	a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = b.slice(o, o + nt * 12).to_int32_array()
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

func _stills(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out); var tw: Node3D = main.get_node("Tower")
	var meshes := tw.find_children("*", "MeshInstance3D", true, false); var mat: Material = meshes[0].material_override
	if _arg("tower") != "":
		for m in meshes: m.hide()
		var m := MeshInstance3D.new(); m.mesh = read_mesh(_arg("tower")); m.material_override = mat; tw.add_child(m); meshes = [m]
	if _arg("scene") != "":                    # another tower scene in place of the game's one
		for m in meshes: m.hide()
		var n: Node = load(_arg("scene")).instantiate(); tw.add_child(n)
		if _arg("baked"):                  # hall with baked light in place of the plain one
			n.get_node("SM_Boarding_Hall").hide(); var bh: Node3D = load("res://assets/world/tower_bake/SM_Boarding_Hall_Baked.glb").instantiate(); bh.set_script(load("res://scripts/tower_pbr.gd")); bh.set("sub", "Hall/"); n.add_child(bh)
		meshes = n.find_children("*", "MeshInstance3D", true, false)
	if _arg("nolod"): for m in meshes: m.lod_bias = 10000.0
	if _arg("faces"):
		var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, cull_disabled, fog_disabled; varying vec3 w; void vertex(){ w = VERTEX; } void fragment(){ float l = 0.35 + 0.65 * abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), normalize(VIEW))); ALBEDO = (FRONT_FACING ? vec3(0.35) : vec3(0.6, 0.0, 0.0)) * l; }"
		var sm := ShaderMaterial.new(); sm.shader = sh
		for m in meshes: m.material_override = sm
	while not main.get_node("City").started: await get_tree().process_frame
	for w in 60: await get_tree().process_frame
	main.rig.bot = true; main.rig.get_node("HandL").hide(); main.rig.get_node("HandR").hide(); var only := _arg("only"); var v := get_viewport().get_viewport_rid()
	var views: Array = VIEWS
	if _arg("views") != "":                    # json file: [[name, yaw, pitch, [x, y, z]], ...]
		views = JSON.parse_string(FileAccess.get_file_as_string(_arg("views"))).map(func(q): return [q[0], q[1], q[2], 0.0, Vector3(q[3][0], q[3][1], q[3][2])] + q.slice(4))
	var cabin: Node3D = null
	for s in views:
		if only != "" and not (s[0] as String).get_slice("_", 0) in only.split(","): continue
		_go(s[3]); main.rig.yaw = s[1]; main.rig.pitch = s[2]; main.lift.visible = false
		if s.size() > 5:                       # the new cabin, standing at this point of the real route
			if not cabin: cabin = load("res://assets/world/tower_bake/SM_Lift_Cabin_Baked.glb" if _arg("baked") else "res://assets/world/tower_pbr/SM_Lift_Cabin.glb").instantiate(); cabin.set_script(load("res://scripts/tower_pbr.gd")); cabin.set("sub", "Cabin/" if _arg("baked") else ""); add_child(cabin)
			cabin.position = Vector3(s[5][0], s[5][1], s[5][2])
		var c: Camera3D = main.rig.cam; var free: Camera3D = null
		if s[4] != null: free = Camera3D.new(); add_child(free); free.fov = c.fov; free.far = c.far; free.near = 0.05; free.global_transform = Transform3D(Basis(Vector3.UP, s[1]) * Basis(Vector3.RIGHT, s[2]), s[4]); free.current = true
		for w in 12: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, s[0]])
		if _arg("nudge") != "":                # same view 2 mm further: pixels that jump = surfaces fighting
			var cc: Camera3D = free if free else c; cc.position += Vector3(0.002, 0.001, 0.0)
			for w in 4: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_n.png" % [out, s[0]]); cc.position -= Vector3(0.002, 0.001, 0.0)
		RenderingServer.viewport_set_measure_render_time(v, true); var g := 0.0
		for w in 40: await RenderingServer.frame_post_draw; g += RenderingServer.viewport_get_measured_render_time_gpu(v)
		print("%-14s graphics card %.2f ms   triangles %.2f million" % [s[0], g / 40, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
		if free: c.current = true; free.queue_free()
	get_tree().quit()
