extends Node3D
## Films camera moves through the city (tower hidden) for point-cloud tests and Magi guide images, plus true distances.
##   godot --path . --rendering-method gl_compatibility --resolution 1036x588 res://tools/sweep.tscn -- --out=DIR --yaw=0 --pitch=-12 --from=20 --to=116 --n=40 --side=0 --ahead=45 --fov=90 [--depth]
## yaw 0 looks to the river (Trocadero), 90 = right of that, 180 = Champ de Mars, 270 = left.
func _ready() -> void:
	var o := {"out": "", "yaw": "0", "pitch": "0", "from": "20", "to": "116", "n": "40", "side": "0", "ahead": "45", "fov": "90"}
	for a in OS.get_cmdline_user_args():
		if "=" in a: o[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	var depth := "--depth" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(o.out)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	for c in main.get_children():
		if c is WorldEnvironment or c is DirectionalLight3D: main.remove_child(c); add_child(c)
	main.free()
	add_child(load("res://scenes/world/city.tscn").instantiate())
	RenderingServer.global_shader_parameter_set("toast_glow", 0.0)
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.far = 20000.0; cam.near = 0.5
	cam.keep_aspect = Camera3D.KEEP_WIDTH; cam.fov = float(o.fov)
	await get_tree().process_frame
	if depth:
		var s := Shader.new()
		s.code = "shader_type spatial; render_mode unshaded, cull_disabled, fog_disabled; varying float z; void vertex(){ z = -(MODELVIEW_MATRIX * vec4(VERTEX,1.0)).z; } void fragment(){ float v = floor(clamp(log2(max(z,1.0))/15.0,0.0,1.0)*65535.0); ALBEDO = vec3(floor(v/256.0), mod(v,256.0), 255.0)/255.0; }"
		var m := ShaderMaterial.new(); m.shader = s
		for g in find_children("*", "GeometryInstance3D", true, false): g.material_override = m
		for e in get_children(): if e is WorldEnvironment: e.environment = Environment.new()
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	var b := Basis(Vector3.UP, -deg_to_rad(float(o.yaw)))
	var log_ := []
	for k in int(o.n):
		var f := k / maxf(1.0, float(o.n) - 1.0)
		cam.global_transform = Transform3D(b * Basis(Vector3.RIGHT, deg_to_rad(float(o.pitch))), b * Vector3((f - 0.5) * float(o.side), 0, -float(o.ahead)) + Vector3.UP * lerpf(float(o.from), float(o.to), f))
		for w in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s%03d.png" % [o.out, "d" if depth else "f", k])
		log_.append([cam.global_position.x, cam.global_position.y, cam.global_position.z])
	FileAccess.open("%s/cams.json" % o.out, FileAccess.WRITE).store_string(JSON.stringify(log_))
	get_tree().quit()
