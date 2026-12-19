class_name Life extends Node3D
## City life for the headset (and PC): cars, walkers, lit windows, boats, birds, the Trocadéro fountain, the other lift, the tower sparkle at the toast.
## Places come from scripts/life_data.py (IGN roads, river and buildings). Moving things are drawn by the graphics card from a table of paths (data/life_paths.bin),
## so hundreds of them cost almost nothing on the processor. Where the far world is a 360 picture without depth (the opening), they are hidden; at the last stop they are
## tested against the depth map of that picture (shaders/life.gdshaderinc).  Switch off for comparing: --nolife
const CARS_PER_KM := {1: 26.0, 2: 22.0, 3: 16.0, 4: 9.0}      # calm evening traffic
const WALKERS := 150
const BOATS := 3
var d: Director
var data: Dictionary
var paths: ImageTexture
var rows := {"boat": [], "car": [], "walk": []}
var lengths: Array[float] = []
var t := 0.0
var lights := 0.38
var _boats: Array[Node3D] = []
var _boat_curves: Array[Curve3D] = []
var other_lift: Node3D
var _lift_rest := 0.0
var birds: MultiMeshInstance3D
var _flock_mat: ShaderMaterial
var sparkle := 0.0
var _clouds := 0.0
var _rng := RandomNumberGenerator.new()
var _mats: Array[ShaderMaterial] = []
var _seine: ShaderMaterial


func _ready() -> void:
	_rng.seed = 18
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/life.json"))
	var raw := FileAccess.get_file_as_bytes("res://data/life_paths.bin")
	var n: int = data.paths.size()
	paths = ImageTexture.create_from_image(Image.create_from_data(1024, n, false, Image.FORMAT_RGBAF, raw))
	for k in n:
		rows[data.paths[k].kind].append(k); lengths.append(raw.decode_float((k * 1024) * 16 + 12))
	_windows(); _birds();      # no fountain spray, no car lights (trails, 18 Dec), no people, no boats: modelled ones looked like toys next to the photo (18 Dec). _walkers() and _boats_make() kept for reference
	_other_lift(); _sparkle()      # _river(): the Seine surface flickered low in the ride and rippled oddly at the top (18 Dec), off
	RenderingServer.global_shader_parameter_set("lights_on", lights)


func _mat(shader: String, extra := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % shader); m.set_shader_parameter("paths", paths)
	for k in extra: m.set_shader_parameter(k, extra[k])
	_mats.append(m); return m


func _multi(mesh: Mesh, count: int, m: Material, nm: String) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = count
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.name = nm
	i.custom_aabb = AABB(Vector3(-3000, -50, -3000), Vector3(6000, 400, 6000)); add_child(i)
	return mm


# ---------------------------------------------------------------- cars: a dark body with head and tail lights, on the real roads in their real direction
func _cars() -> void:
	var list := []
	for r: int in rows.car:
		var L := lengths[r]; var imp := int(data.paths[r].imp); var many := int(L / 1000.0 * CARS_PER_KM.get(imp, 8.0)); var speed := _rng.randf_range(7.5, 11.0)
		for k in many: list.append([r, (k + _rng.randf_range(-0.3, 0.3)) / float(many), speed, L])
	var body := _car_mesh(); var glow := _car_lights_mesh()
	var paint := [Color(0.08, 0.08, 0.09), Color(0.55, 0.56, 0.58), Color(0.85, 0.85, 0.83), Color(0.18, 0.2, 0.24), Color(0.32, 0.05, 0.05), Color(0.12, 0.16, 0.25), Color(0.4, 0.4, 0.42)]
	var b := _multi(glow, list.size(), _mat("life_car_lights"), "CarLights")      # only the lamps: modelled car bodies looked like toys from the tower
	for k in list.size():
		var c := Color(list[k][0], list[k][1], list[k][2], list[k][3])
		for mm in [b]: mm.set_instance_transform(k, Transform3D.IDENTITY); mm.set_instance_custom_data(k, c); mm.set_instance_color(k, paint[_rng.randi() % paint.size()])
	print("[life] %d cars" % list.size())


## Low box with a cabin on it, 4.4 m long, 1.8 wide; -Z = forward.
func _car_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(-0.9, 0.18, -2.2), Vector3(0.9, 0.8, 2.2), 0.0)
	_box(st, Vector3(-0.8, 0.8, -0.9), Vector3(0.8, 1.42, 1.3), 1.0)      # cabin: glass, darker
	st.generate_normals(); return st.commit()


static func _box(st: SurfaceTool, lo: Vector3, hi: Vector3, tag: float) -> void:
	var c := [Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)]
	for f in [[0, 3, 2, 1], [4, 5, 6, 7], [0, 4, 7, 3], [1, 2, 6, 5], [3, 7, 6, 2], [0, 1, 5, 4]]:
		for q in [0, 1, 2, 0, 2, 3]: st.set_color(Color(1, 1, 1, tag)); st.add_vertex(c[f[q]])


## Four little quads (two head lamps, two tail lamps). The shader turns them to the eye and keeps them at least a few pixels big.
func _car_lights_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l in [[Vector3(-0.62, 0.62, -2.22), 1.0], [Vector3(0.62, 0.62, -2.22), 1.0], [Vector3(-0.66, 0.7, 2.22), 0.0], [Vector3(0.66, 0.7, 2.22), 0.0]]:
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_color(Color(1, 1, 1, l[1])); st.set_uv(q); st.add_vertex(l[0])
	return st.commit()


# ---------------------------------------------------------------- walkers: small figures with swinging legs, on footpaths and pavements near the tower, alone or in pairs
func _walkers() -> void:
	var w: Array = rows.walk.filter(func(r): return lengths[r] > 30.0)
	var weight := w.map(func(r):      # most people near the tower, where the guest can see them; fewer further out
		var pts: Array = data.paths[r].path; var m: Array = pts[pts.size() / 2]
		return lengths[r] * exp(-Vector2(m[0], m[2]).length() / 220.0))
	var total: float = weight.reduce(func(a, b): return a + b, 0.0)
	var list := []
	while list.size() < WALKERS:
		var x := _rng.randf() * total; var k := 0
		while x > weight[k]: x -= weight[k]; k += 1
		var r: int = w[k]; var ph := _rng.randf(); var sp := _rng.randf_range(1.0, 1.45); var side := _rng.randf_range(-1.2, 1.2)
		list.append([r, ph, sp * (1.0 if _rng.randf() < 0.5 else -1.0), side])
		if _rng.randf() < 0.35: list.append([r, ph + 0.7 / lengths[r], list[-1][2], side + 0.55])      # walking together
	var clothes := [Color(0.08, 0.08, 0.1), Color(0.22, 0.2, 0.18), Color(0.5, 0.42, 0.33), Color(0.15, 0.18, 0.28), Color(0.6, 0.58, 0.55), Color(0.42, 0.08, 0.08), Color(0.3, 0.32, 0.26)]
	var mm := _multi(_person_mesh(), list.size(), _mat("life_person"), "Walkers")
	for k in list.size():
		mm.set_instance_transform(k, Transform3D.IDENTITY); mm.set_instance_custom_data(k, Color(list[k][0], list[k][1], list[k][2], list[k][3])); mm.set_instance_color(k, clothes[_rng.randi() % clothes.size()])
	print("[life] %d walkers" % list.size())


## 1.7 m: legs (vertex alpha 0.25 left, 0.5 right swing at the hip), body 0.75, head 1.0. -Z = forward.
static func _person_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(-0.17, 0.0, -0.07), Vector3(-0.03, 0.86, 0.07), 0.25); _box(st, Vector3(0.03, 0.0, -0.07), Vector3(0.17, 0.86, 0.07), 0.5)
	_box(st, Vector3(-0.21, 0.84, -0.12), Vector3(0.21, 1.46, 0.12), 0.75); _box(st, Vector3(-0.09, 1.48, -0.1), Vector3(0.09, 1.7, 0.1), 1.0)
	st.generate_normals(); return st.commit()


# ---------------------------------------------------------------- windows: lit one after the other as the evening darkens
func _windows() -> void:
	var w: Array = data.windows; var q := QuadMesh.new(); q.size = Vector2(1.1, 1.4)
	var mm := _multi(q, w.size(), _mat("life_window"), "Windows")
	for k in w.size():
		var p: Array = w[k]
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, p[3]), Vector3(p[0], p[1], p[2])))
		var warm := _rng.randf(); mm.set_instance_color(k, Color(1.0, 0.62 + 0.18 * warm, 0.30 + 0.25 * warm * warm)); mm.set_instance_custom_data(k, Color(p[4], _rng.randf(), 0, 0))
	print("[life] %d windows" % w.size())


# ---------------------------------------------------------------- fountain of Warsaw: tall jets in a row and arcs towards the Seine, ripples in the basin (shaders/life_jet)
func _fountain() -> void:
	var f: Dictionary = data.fountain; var c: Array = f.corners
	var a := Vector2(c[0][0], c[0][1]); var b := Vector2(c[1][0], c[1][1]); var e := Vector2(c[2][0], c[2][1])
	var along := (b - a) if (b - a).length() > (e - b).length() else (e - b)          # long side of the basin points to the Seine
	var mid := (a + e) * 0.5; var dir := along.normalized(); if dir.y > 0: dir = -dir                 # towards the river (-Z)
	var across := Vector2(-dir.y, dir.x); var y: float = f.at[1] + 0.2; var L := along.length() * 0.42
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var jets := [0]
	var add := func(at: Vector2, h: float, reach: Vector2, width: float, phase: float):
		for s in 14:                  # a ribbon along the parabola, turned to the eye in the shader
			for q in [[s, -1], [s + 1, -1], [s + 1, 1], [s, -1], [s + 1, 1], [s, 1]]:
				var u: float = q[0] / 14.0; var p := Vector3(at.x + reach.x * u, y + h * 4.0 * u * (1.0 - u) * (0.0 if reach.length() < 0.1 else 1.0) + (h * u if reach.length() < 0.1 else 0.0), at.y + reach.y * u)
				st.set_uv(Vector2(u, q[1])); st.set_uv2(Vector2(width, phase)); st.set_color(Color(at.x, y, at.y, h)); st.add_vertex(p)
		jets[0] += 1
	add.call(mid, 14.0, Vector2.ZERO, 1.6, 0.0)                                       # the big one in the middle
	for k in range(-5, 6):
		if k == 0: continue
		add.call(mid + dir * k * L / 5.5, 5.5 + 1.5 * absf(sin(k * 1.7)), Vector2.ZERO, 0.8, k * 0.37)
	for s in [-1.0, 1.0]:
		for k in range(-4, 5):
			add.call(mid + across * s * 9.0 + dir * k * L / 4.5, 4.0, across * -s * 7.0, 0.5, k * 0.21 + s)      # arcs across the basin
	var i := MeshInstance3D.new(); i.mesh = st.commit(); i.material_override = _mat("life_jet"); i.name = "Fountain"; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 200, 400)); i.position = Vector3.ZERO; add_child(i)
	print("[life] fountain, %d jets" % jets[0])


# ---------------------------------------------------------------- boats: lit tour boats on the Seine, with a wake and their lights in the water
func _boats_make() -> void:
	for k in BOATS:
		var r: int = rows.boat[k % rows.boat.size()]; var cv := Curve3D.new()
		for p in data.paths[r].path: cv.add_point(Vector3(p[0], p[1], p[2]))
		_boat_curves.append(cv)
		var b := _boat(); add_child(b); _boats.append(b)
	print("[life] %d boats" % BOATS)


func _boat() -> Node3D:
	var root := Node3D.new(); root.name = "Boat"
	# no hull, no flag: at dusk from 100 m up a tour boat is its lit windows, its wake and its light on the water (modelled hulls looked like toys)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lamps := []
	for z in range(-19, 22): for x in [-3.2, 0.0, 3.2]: lamps.append([Vector3(x, 2.4, z), _rng.randf_range(0.08, 0.22) * (0.4 if _rng.randf() < 0.2 else 1.0)])      # overlapping soft lights: one warm, uneven band, not a row of dots
	lamps.append([Vector3(0, 4.2, -21.5), 0.5]); lamps.append([Vector3(0, 2.2, 25.0), 0.35])
	for l in lamps:
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]: st.set_color(Color(l[1], 0, 0)); st.set_uv(c); st.add_vertex(l[0])
	var hull := MeshInstance3D.new(); hull.mesh = st.commit(); hull.material_override = _mat("life_boat_lights"); hull.custom_aabb = AABB(Vector3(-6, -2, -30), Vector3(12, 10, 60)); root.add_child(hull)
	var wake := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(26, 110); q.subdivide_depth = 4; wake.mesh = q; wake.position = Vector3(0, 0.05, 70); wake.material_override = _mat("life_wake"); root.add_child(wake)
	var glow := MeshInstance3D.new(); var g := PlaneMesh.new(); g.size = Vector2(18, 70); glow.mesh = g; glow.position = Vector3(0, 0.08, 0); glow.material_override = _mat("life_water_glow"); root.add_child(glow)
	for m in [hull, wake, glow]: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


# ---------------------------------------------------------------- birds: one flock crossing the sunset, and a pair of swifts that pass close to the cabin
func _birds() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector3(0, 0, -0.16), Vector3(0.05, 0, 0.12), Vector3(-0.05, 0, 0.12), Vector3(0.04, 0, -0.04), Vector3(0.38, 0.0, 0.06), Vector3(0.05, 0, 0.06), Vector3(-0.04, 0, -0.04), Vector3(-0.05, 0, 0.06), Vector3(-0.38, 0.0, 0.06)]
	for k in pts.size(): st.set_color(Color(1, 1, 1, 0.0 if k < 3 else 1.0)); st.add_vertex(pts[k])
	var mesh := st.commit(); _flock_mat = _mat("life_bird")
	var n := 0      # the flock is gone (it looked drawn); only the two swifts past the window stay
	var mm := _multi(mesh, n + 2, _flock_mat, "Birds")
	for k in n + 2:
		var swift := k >= n
		var off := Vector3(_rng.randf_range(-9, 9), _rng.randf_range(-3, 3), _rng.randf_range(-7, 7)) if not swift else Vector3(1.5 * (k - n), 0, 0)
		mm.set_instance_transform(k, Transform3D.IDENTITY); mm.set_instance_custom_data(k, Color(off.x, off.y, off.z, _rng.randf())); mm.set_instance_color(k, Color(1, 0, 0, 1) if swift else Color(0, 0, 0, 1))
	birds = get_child(get_child_count() - 1)


# ---------------------------------------------------------------- the other lift: the tower's own west cabin, sliding down its rails while we go up
const OTHER_CABIN := "res://assets/world/life/west_cabin.glb"      # a copy of the tower's own west cabin (the tower files are left out of the headset build)
func _other_lift() -> void:
	if not ResourceLoader.exists(OTHER_CABIN): return
	for n in d.get_node("Tower").find_children("SM_LiftC_Cabin*", "", true, false): (n as Node3D).visible = false; n.name = "ParkedCabin_moved_by_life"      # PC: the parked one moves now
	other_lift = Node3D.new(); other_lift.name = "OtherLift"; add_child(other_lift)
	var g: Node3D = load(OTHER_CABIN).instantiate(); other_lift.add_child(g)
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(s); var nm := (src.resource_name + src.resource_path) if src else ""
			var col := Color(0.30, 0.20, 0.14)
			if src is BaseMaterial3D: col = (src as BaseMaterial3D).albedo_color
			m.set_surface_override_material(s, _mat("life_cabin", {"glass": 1.0 if "lass" in nm else 0.0, "paint": col}))
	var people := MultiMesh.new(); people.transform_format = MultiMesh.TRANSFORM_3D; people.mesh = _person_mesh(); people.instance_count = 5
	for k in 5: people.set_instance_transform(k, Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.8, 0.8)), Vector3(-42.5 + _rng.randf_range(-1.6, 1.6), 10.2, -42.4 + _rng.randf_range(-1.6, 1.6))))
	var pi := MultiMeshInstance3D.new(); pi.multimesh = people; pi.material_override = _mat("life_cabin", {"person": 1.0}); other_lift.add_child(pi)
	_lift_rest = _route_at_height(10.0)
	var lo := 1e9; for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false): lo = minf(lo, m.get_aabb().position.y)
	print("[life] other lift: west cabin, floor at %.1f m" % lo)


## Distance along our own route where its floor is at this height. The west route is ours, mirrored (x -> -x).
func _route_at_height(h: float) -> float:
	var c := d.lift.curve; var s := 0.0
	while s < c.get_baked_length() and c.sample_baked(s, true).y < h: s += 0.25
	return s


func _place_other(s: float) -> void:
	var c := d.lift.curve; var m := func(p: Vector3): return Vector3(-p.x, p.y, p.z)
	other_lift.position = m.call(c.sample_baked(s, true)) - m.call(c.sample_baked(_lift_rest, true))


# ---------------------------------------------------------------- the tower's sparkle: thousands of white flashes on the iron for a few minutes (from the toast on)
func _sparkle() -> void:
	if not FileAccess.file_exists("res://data/sparkle.bin"): return
	var b := FileAccess.get_file_as_bytes("res://data/sparkle.bin").to_float32_array(); var n := b.size() / 3
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in n:
		var p := Vector3(b[k * 3], b[k * 3 + 1], b[k * 3 + 2]); var seed := _rng.randf()
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]: st.set_uv(q); st.set_color(Color(1, 1, 1, seed)); st.add_vertex(p)
	var i := MeshInstance3D.new(); i.mesh = st.commit(); i.material_override = _mat("life_sparkle"); i.name = "Sparkle"; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 400, 400)); add_child(i)
	print("[life] sparkle: %d lamps" % n)


## The Seine as a moving water surface (shaders/seine.gdshader), cut from the map's river outline (data/river.json, scripts/life_data.py).
func _river() -> void:
	var r: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/river.json"))
	var v := PackedVector3Array(); var y: float = r.y + 0.05
	for k in range(0, r.v.size(), 2): v.append(Vector3(r.v[k], y, r.v[k + 1]))
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_INDEX] = PackedInt32Array(r.i)
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_seine = ShaderMaterial.new(); _seine.shader = load("res://shaders/seine.gdshader"); _seine.render_priority = 21
	var mi := MeshInstance3D.new(); mi.name = "Seine"; mi.mesh = m; mi.material_override = _seine; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-3000, -20, -3000), Vector3(6000, 40, 6000)); add_child(mi)


func start_sparkle() -> void: var tw := create_tween(); tw.tween_property(self, "sparkle", 1.0, 1.5)
func stop_sparkle() -> void: var tw := create_tween(); tw.tween_property(self, "sparkle", 0.0, 2.0)


# ---------------------------------------------------------------- every frame
func _process(dt: float) -> void:
	t += dt
	RenderingServer.global_shader_parameter_set("life_t", t)
	var now := d.backdrop.now
	var flat := now in ["aerial", "welcome", "approach"] or d.id() in ["aerial", "terms", "welcome", "look_up", "approach"]
	var top := now == "top" and d.backdrop.relief != null
	RenderingServer.global_shader_parameter_set("life_on", 0.0 if flat else 1.0)
	RenderingServer.global_shader_parameter_set("life_test", 1.0 if top else 0.0)
	if top:
		RenderingServer.global_shader_parameter_set("life_far", d.backdrop.relief.far[Backdrop.RIDE.size() - 1])
		RenderingServer.global_shader_parameter_set("life_eye", Backdrop.eye("top", d))
	for n in get_children(): if n.name in ["Cars", "CarLights", "Walkers", "Windows", "Fountain", "Seine"]: n.visible = not flat
	var rm: ShaderMaterial = d.backdrop.relief.mat if d.backdrop.relief else null      # the water mirrors the same two pictures the ride's city shows
	if _seine and rm: for k in ["pic_a", "pic_b", "pic_a_at", "pic_b_at", "pic_k", "far_a"]: _seine.set_shader_parameter(k, rm.get_shader_parameter(k))
	# windows: a few more every second from the moment the lift starts, most of Paris lit by the goodbye
	var want := 0.38 + 0.5 * clampf(d.lift.at / maxf(d.lift.toast_at, 1.0), 0.0, 1.0) + (0.08 if d.id() in ["toast", "signature", "farewell", "complete"] else 0.0)
	lights = move_toward(lights, want, dt * 0.02); RenderingServer.global_shader_parameter_set("lights_on", lights)
	RenderingServer.global_shader_parameter_set("sparkle", sparkle)
	_clouds = move_toward(_clouds, 0.0 if flat else 1.0, dt * 0.25)      # the pictures of the square and the air have no clouds of their own to mask: fade in once the lift moves
	RenderingServer.global_shader_parameter_set("clouds", _clouds)
	for k in _boats.size():
		var cv := _boat_curves[k]; var L := cv.get_baked_length(); var s := fposmod(k * L / BOATS + t * 3.4 + 140.0, L)
		var a := cv.sample_baked(s, true); var b := cv.sample_baked(minf(s + 6.0, L), true)
		_boats[k].visible = not flat and s > 40.0 and s < L - 40.0
		if (b - a).length() > 0.01: _boats[k].global_transform = Transform3D(Basis.looking_at(b - a, Vector3.UP), a)
	if other_lift:
		var u := clampf(d.lift.at / maxf(d.lift.toast_at, 1.0), 0.0, 1.0)
		other_lift.visible = not flat and now != "top"
		_place_other(lerpf(d.lift.toast_at * 0.96, _lift_rest, smoothstep(0.0, 1.0, u)))
	_flock(dt)


## The flock flies a slow loop in front of the lift, out over the river and back; the swifts cut past the window once, in the sundown.
func _flock(_dt: float) -> void:
	var c := d.lift.global_position + Vector3(0, 1.6, 0)
	var k := t * 0.05
	var centre := c + Vector3(sin(k) * 140.0 - 20.0, -18.0 + sin(k * 2.3) * 8.0, -130.0 + cos(k) * 60.0)
	var ahead := c + Vector3(sin(k + 0.05) * 140.0 - 20.0, -18.0 + sin((k + 0.05) * 2.3) * 8.0, -130.0 + cos(k + 0.05) * 60.0)
	_flock_mat.set_shader_parameter("centre", centre); _flock_mat.set_shader_parameter("heading", (ahead - centre).normalized())
	var sw := -1.0
	if d.id() == "sundown": sw = clampf((d.t - 5.0) / 2.6, 0.0, 1.0)            # 2.6 s, from right to left past the front window
	_flock_mat.set_shader_parameter("swift_u", sw)
	_flock_mat.set_shader_parameter("swift_from", d.lift.to_global(Vector3(24, 3.0, -9.0))); _flock_mat.set_shader_parameter("swift_to", d.lift.to_global(Vector3(-26, 0.5, -7.0)))
	birds.visible = not d.id() in ["aerial", "terms", "welcome", "look_up", "approach"]
