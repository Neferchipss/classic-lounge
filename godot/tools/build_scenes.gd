extends Node
## Builds the placeholder scenes once. After that, edit the .tscn files by hand: running this again overwrites them.
##   godot --headless --path . res://tools/build_scenes.tscn
var M := {}


func _ready() -> void:
	_materials()
	_world()
	_glass("glass_gold", Color(0.95, 0.66, 0.25, 0.75))
	_glass("glass_ruby", Color(0.55, 0.02, 0.06, 0.85))
	_cabin()
	_main()
	print("scenes built")
	get_tree().quit()


func _save(root: Node, path: String) -> void:
	_own(root, root)
	var p := PackedScene.new()
	assert(p.pack(root) == OK)
	assert(ResourceSaver.save(p, path) == OK)
	root.free()


func _own(n: Node, root: Node) -> void:
	for c in n.get_children():
		c.owner = root
		if c.scene_file_path == "": _own(c, root)


func _add(parent: Node, n: Node, name_: String, pos := Vector3.ZERO) -> Node:
	n.name = name_
	if n is Node3D and pos != Vector3.ZERO: n.position = pos
	parent.add_child(n)
	return n


func _std(name_: String, c: Color, rough := 0.8, metal := 0.0, emit := Color.BLACK, energy := 0.0) -> void:
	_shader(name_, "cabin_clear" if c.a < 1.0 else "cabin", {"colour": c, "rough": rough, "metal": metal, "emit": emit, "energy": energy})


func _keep(name_: String, m: Material) -> Material:
	var p := "res://assets/materials/M_%s.tres" % name_
	DirAccess.make_dir_recursive_absolute("res://assets/materials")
	ResourceSaver.save(m, p)
	m.take_over_path(p)
	M[name_] = m
	return m


func _shader(name_: String, file: String, params := {}) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % file)
	for k in params: m.set_shader_parameter(k, params[k])
	_keep(name_, m)


func _materials() -> void:
	for n in ["tower", "walls", "roofs", "water", "trees"]: _shader(n, n)
	_shader("ground_near", "ground", {"photo": load("res://assets/world/ground_near.jpg"), "paving": 1.0})
	_shader("ground_far", "ground", {"photo": load("res://assets/world/ground_far.jpg")})
	_shader("sky", "sky", {"pano": load("res://assets/world/sky_dusk.hdr")})
	_std("wood", Color(0.30, 0.135, 0.06), 0.55)
	_std("wood_dark", Color(0.15, 0.065, 0.03), 0.6)
	_std("bronze", Color(0.42, 0.26, 0.14), 0.5, 0.35)
	_std("brass", Color(0.85, 0.60, 0.25), 0.3, 0.6)
	_std("floor", Color(0.22, 0.13, 0.08), 0.7)
	_std("pane", Color(1.0, 0.85, 0.7, 0.05), 1.0)
	_std("lamp", Color(1, 0.8, 0.5), 0.5, 0.0, Color(1.0, 0.62, 0.28), 2.2)
	_std("button", Color(0.9, 0.62, 0.28), 0.35, 0.3, Color(1.0, 0.55, 0.18), 0.0)
	_std("glove", Color(0.93, 0.80, 0.70), 0.75)
	_std("crystal", Color(1.0, 0.95, 0.9, 0.22), 0.05)
	var v := StandardMaterial3D.new()
	v.albedo_color = Color(0.02, 0.012, 0.012, 1.0)
	v.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; v.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	v.cull_mode = BaseMaterial3D.CULL_DISABLED; v.no_depth_test = true; v.render_priority = 127
	_keep("veil", v)
	var b := StandardMaterial3D.new()
	b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; b.render_priority = 10
	_keep("brand", b)


# ------------------------------------------------------------------ outside world
func _world() -> void:
	var skin: Script = load("res://scripts/skin.gd")
	var city := Node3D.new(); city.name = "City"
	for e in [["city_walls", "walls"], ["city_roofs", "roofs"], ["terrain_near", "ground_near"], ["terrain_far", "ground_far"], ["water", "water"], ["bridges", "ground_far"]]:
		var h := Node3D.new(); h.set_script(skin); h.set("material", M[e[1]])
		_add(city, h, (e[0] as String).to_pascal_case())
		_add(h, load("res://assets/world/%s.glb" % e[0]).instantiate(), "Mesh")
	(city.get_node("Bridges") as Node3D).set("material", M["ground_near"])
	var t := Node3D.new(); t.set_script(load("res://scripts/city_trees.gd")); t.set("material", M["trees"])
	_add(city, t, "Trees")
	_save(city, "res://scenes/world/city.tscn")
	var tower := Node3D.new(); tower.name = "Tower"; tower.set_script(skin); tower.set("material", M["tower"])
	_add(tower, load("res://assets/world/tower_lod.glb").instantiate(), "Mesh")
	_save(tower, "res://scenes/world/tower.tscn")


# ------------------------------------------------------------------ helpers for simple shapes
func _box(st: SurfaceTool, c: Vector3, s: Vector3, b := Basis()) -> void:
	var m := BoxMesh.new(); m.size = s
	st.append_from(m, 0, Transform3D(b, c))


func _boxes(parent: Node, name_: String, mat: String, list: Array) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in list: _box(st, b[0], b[1], b[2] if b.size() > 2 else Basis())
	var i := MeshInstance3D.new(); i.mesh = st.commit(); i.material_override = M[mat]
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(parent, i, name_)
	return i


func _lathe(profile: Array, seg := 24) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in profile.size() - 1:
		for s in seg:
			var q := []
			for c in [[k, s], [k + 1, s], [k + 1, s + 1], [k, s + 1]]:
				var a: float = TAU * c[1] / seg
				q.append(Vector3(cos(a) * profile[c[0]].x, profile[c[0]].y, sin(a) * profile[c[0]].x))
			for j in [0, 1, 2, 0, 2, 3]: st.add_vertex(q[j])
	st.index(); st.generate_normals()
	return st.commit()


func _mesh(parent: Node, name_: String, mesh: Mesh, mat: String, pos := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = mesh; i.material_override = M[mat]
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(parent, i, name_, pos)
	return i


func _glass(name_: String, wine: Color) -> void:
	_std(name_, wine, 0.1, 0.0, Color(wine.r, wine.g, wine.b), 0.35)
	var g := Node3D.new(); g.name = name_.to_pascal_case()
	_mesh(g, "Crystal", _lathe([Vector2(0.0, 0.0), Vector2(0.034, 0.001), Vector2(0.030, 0.004), Vector2(0.005, 0.010), Vector2(0.0038, 0.05), Vector2(0.0045, 0.092), Vector2(0.018, 0.102), Vector2(0.034, 0.125), Vector2(0.039, 0.150), Vector2(0.037, 0.180), Vector2(0.032, 0.205)]), "crystal")
	_mesh(g, "Wine", _lathe([Vector2(0.0, 0.097), Vector2(0.015, 0.1025), Vector2(0.0315, 0.125), Vector2(0.0365, 0.150), Vector2(0.0, 0.150)]), name_)
	_save(g, "res://scenes/props/%s.tscn" % name_)


# ------------------------------------------------------------------ the cabin: 2.2 wide, 2.0 deep, 2.6 high. Gate on +Z, river on -Z
func _cabin() -> void:
	var L := Node3D.new(); L.name = "Lift"; L.set_script(load("res://scripts/lift.gd"))
	var X := 1.12; var Z := 1.02; var H := 2.55
	_boxes(L, "Floor", "floor", [[Vector3(0, -0.06, 0), Vector3(2.4, 0.10, 2.2)]])
	_boxes(L, "Ceiling", "wood_dark", [[Vector3(0, H + 0.05, 0), Vector3(2.4, 0.1, 2.2)], [Vector3(0, H - 0.04, -Z + 0.06), Vector3(2.2, 0.16, 0.05)], [Vector3(X - 0.06, H - 0.04, 0), Vector3(0.05, 0.16, 2.0)], [Vector3(-X + 0.06, H - 0.04, 0), Vector3(0.05, 0.16, 2.0)]])
	var fr := []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]: fr.append([Vector3(sx * X, H / 2, sz * Z), Vector3(0.10, H, 0.10)])
		fr.append([Vector3(sx * X, H / 2, 0), Vector3(0.05, H, 0.05)])
		fr.append([Vector3(sx * X, 0.86, 0), Vector3(0.09, 0.05, 2.0)])
		fr.append([Vector3(sx * 0.58, H / 2, Z), Vector3(0.08, H, 0.08)])
		fr.append([Vector3(sx * 0.86, 0.86, Z), Vector3(0.5, 0.05, 0.08)])
	fr.append([Vector3(0, 0.86, -Z), Vector3(2.2, 0.05, 0.09)])
	fr.append([Vector3(0, 2.28, Z), Vector3(2.2, 0.10, 0.08)])
	_boxes(L, "Frame", "bronze", fr)
	var pan := [[Vector3(0, 0.42, -Z), Vector3(2.2, 0.84, 0.05)]]
	for sx in [-1.0, 1.0]:
		pan.append([Vector3(sx * X, 0.42, 0), Vector3(0.05, 0.84, 2.0)])
		pan.append([Vector3(sx * 0.86, 0.42, Z), Vector3(0.5, 0.84, 0.05)])
	_boxes(L, "Panels", "wood", pan)
	var rail := [[Vector3(0, 1.0, -Z + 0.11), Vector3(1.9, 0.035, 0.035)]]
	for sx in [-1.0, 1.0]:
		rail.append([Vector3(sx * (X - 0.11), 1.0, 0), Vector3(0.035, 0.035, 1.7)])
		for z in [-0.75, 0.0, 0.75]: rail.append([Vector3(sx * (X - 0.06), 1.0, z), Vector3(0.1, 0.02, 0.02)])
	_boxes(L, "Handrail", "brass", rail)
	_boxes(L, "Panes", "pane", [[Vector3(0, 1.68, -Z), Vector3(2.1, 1.6, 0.006)], [Vector3(X, 1.68, 0), Vector3(0.006, 1.6, 1.9)], [Vector3(-X, 1.68, 0), Vector3(0.006, 1.6, 1.9)]])
	_boxes(L, "LampCages", "bronze", [[Vector3(-0.55, 2.46, 0), Vector3(0.14, 0.02, 0.14)], [Vector3(0.55, 2.46, 0), Vector3(0.14, 0.02, 0.14)], [Vector3(-0.55, 2.27, 0), Vector3(0.12, 0.015, 0.12)], [Vector3(0.55, 2.27, 0), Vector3(0.12, 0.015, 0.12)]])
	_boxes(L, "Lamps", "lamp", [[Vector3(-0.55, 2.36, 0), Vector3(0.09, 0.16, 0.09)], [Vector3(0.55, 2.36, 0), Vector3(0.09, 0.16, 0.09)]])
	# folding gate: two halves, each scaled in x from its post
	for sx in [-1.0, 1.0]:
		var g := Node3D.new(); _add(L, g, "GateL" if sx < 0 else "GateR", Vector3(sx * 0.54, 0, Z))
		var bars := []
		for k in 5: bars.append([Vector3(-sx * 0.135 * k, 1.12, 0), Vector3(0.018, 2.2, 0.018)])
		for y in 6:
			for d in [-1.0, 1.0]: bars.append([Vector3(-sx * 0.27, 0.22 + y * 0.36, 0.012 * d), Vector3(0.64, 0.012, 0.008), Basis(Vector3.BACK, d * 0.56)])
		_boxes(g, "Bars", "brass", bars)
	# button on a small console, front right
	var btn := Node3D.new(); _add(L, btn, "Button", Vector3(0.66, 1.15, -0.80)); btn.rotation = Vector3(-0.25, -0.35, 0)
	_boxes(btn, "Plate", "bronze", [[Vector3(0, 0, -0.01), Vector3(0.16, 0.20, 0.02)], [Vector3(0, -0.02, -0.12), Vector3(0.05, 0.06, 0.22)]])
	var cap := _boxes(btn, "Cap", "button", [[Vector3(0, 0, 0.012), Vector3(0.075, 0.075, 0.04)]])
	_boxes(cap, "Chevron", "wood_dark", [[Vector3(-0.011, 0, 0.033), Vector3(0.034, 0.008, 0.003), Basis(Vector3.BACK, 0.78)], [Vector3(0.011, 0, 0.033), Vector3(0.034, 0.008, 0.003), Basis(Vector3.BACK, -0.78)]])
	# the toast
	var T := Node3D.new(); T.set_script(load("res://scripts/toast.gd")); _add(L, T, "Toast", Vector3(0, 1.06, -0.62))
	var disc := CylinderMesh.new(); disc.top_radius = 0.26; disc.bottom_radius = 0.25; disc.height = 0.018; disc.radial_segments = 40; disc.rings = 0
	_mesh(T, "Tray", disc, "brass", Vector3(0, -0.012, 0))
	_add(T, load("res://scenes/props/glass_gold.tscn").instantiate(), "GlassL", Vector3(-0.15, 0, 0))
	_add(T, load("res://scenes/props/glass_ruby.tscn").instantiate(), "GlassR", Vector3(0.15, 0, 0))
	# words, logo, lights
	var p := Label3D.new(); p.font = load("res://assets/fonts/PlayfairDisplay.ttf"); p.font_size = 96; p.pixel_size = 0.00115; p.outline_size = 18
	p.outline_modulate = Color(0.12, 0.04, 0.03, 0.6); p.modulate = Color(1, 0.95, 0.86); p.no_depth_test = true; p.render_priority = 20; p.outline_render_priority = 19
	p.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_add(L, p, "Prompt", Vector3(0, 2.0, 1.06))
	var q := QuadMesh.new(); q.size = Vector2(1.3, 1.3 * 300.0 / 1400.0)
	_mesh(L, "Brand", q, "brand", Vector3(0, 1.62, -0.97))
	_save(L, "res://scenes/lift.tscn")


# ------------------------------------------------------------------ main
func _main() -> void:
	var R := Node3D.new(); R.name = "Main"; R.set_script(load("res://scripts/director.gd"))
	var env := Environment.new(); var sky := Sky.new(); sky.sky_material = M["sky"]; sky.process_mode = Sky.PROCESS_MODE_QUALITY; sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new(); we.environment = env; _add(R, we, "Environment")
	_add(R, load("res://scenes/world/city_cloud.tscn").instantiate(), "City"); _add(R, load("res://scenes/world/centre.tscn").instantiate(), "Centre")
	_add(R, load("res://scenes/world/tower.tscn").instantiate(), "Tower")
	_add(R, load("res://scenes/lift.tscn").instantiate(), "Lift")
	var rig := XROrigin3D.new(); rig.set_script(load("res://scripts/rig.gd")); _add(R, rig, "Rig")
	var cam := XRCamera3D.new(); cam.near = 0.05; cam.far = 22000.0; cam.fov = 75.0; _add(rig, cam, "Camera", Vector3(0, 1.66, 0))
	var v := SphereMesh.new(); v.radius = 0.3; v.height = 0.6; v.radial_segments = 16; v.rings = 8
	_mesh(cam, "Veil", v, "veil")
	for e in [["L", "left_hand"], ["R", "right_hand"]]:
		var c := XRController3D.new(); c.tracker = e[1]; c.pose = "grip"; _add(rig, c, "Ctrl" + e[0])
		var h := Node3D.new(); h.set_script(load("res://scripts/hand.gd")); h.set("left", e[0] == "L"); h.set("skin", M["glove"]); _add(rig, h, "Hand" + e[0])
	_save(R, "res://scenes/main.tscn")
