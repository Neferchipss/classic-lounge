extends "res://tools/lift_view.gd"
## The tower as the guest sees it from the lift, for the headset browser: only the triangles that can be seen, light stored in the corners.
## 1) -- --out=DIR --step=1   writes every triangle to DIR/tower.bin    2) python scripts/ride_visible.py DIR    3) -- --out=DIR --step=2   writes assets/world/ride_tower.res
const PROBE := "res://assets/world/probes/"
func _parts() -> Array:
	var a := []
	for n: MeshInstance3D in main.get_node("Tower").find_children("*", "MeshInstance3D", true, false):
		for s in n.mesh.get_surface_count(): a.append([n, s])
	return a


func _stills(o: String) -> void:
	main.set_process(false); _go(0.0)
	if "--step=1" in OS.get_cmdline_user_args(): _write(o)
	else: _build(o)
	get_tree().quit()


func _put(f: FileAccess, name_: String, n: MeshInstance3D, s: int, rel := Transform3D()) -> void:
	var a := n.mesh.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var t := rel * n.global_transform
	for k in v.size(): v[k] = t * v[k]
	var m := n.get_surface_override_material(s); if n.material_override: m = n.material_override
	f.store_pascal_string(name_); f.store_pascal_string(m.resource_path.get_file() if m else ""); f.store_32(v.size()); f.store_32(a[Mesh.ARRAY_INDEX].size())
	f.store_buffer(v.to_byte_array()); f.store_buffer((a[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())


func _write(o: String) -> void:
	var f := FileAccess.open(o + "/tower.bin", FileAccess.WRITE); var l := main.lift
	for p in _parts(): _put(f, "tower|%s|%d" % [p[0].name, p[1]], p[0], p[1])
	for n: MeshInstance3D in l.cabin.find_children("*", "MeshInstance3D", true, false):      # the cabin in its own space: it hides a lot
		for s in n.mesh.get_surface_count(): _put(f, "cabin|%s|%d" % [n.name, s], n, s, Transform3D(Basis(), -l.global_position))
	f.close(); var e := []
	for k in 161: var p := l.curve.sample_baked(l.toast_at * k / 160.0, true); e.append([p.x, p.y, p.z])
	var st: Vector3 = main.start_spot()
	FileAccess.open(o + "/eyes.json", FileAccess.WRITE).store_string(JSON.stringify({"lift": e, "start": [st.x, st.y, st.z]}))
	print("PACK written")


# ---- the same light as shaders/tower_pbr.gdshaderinc (LIGHT), worked out here once
var _env: Image
func _probe(d: Vector3, rough: float) -> Vector3:
	var w := _env.get_width(); var h := _env.get_height()
	var u := fposmod(atan2(d.x, -d.z) / TAU + 0.5, 1.0); var v := clampf(0.5 - asin(clampf(d.y, -1, 1)) / PI, 0.0, 1.0)
	var c := _env.get_pixel(mini(int(u * w), w - 1), mini(int(v * h), h - 1)); return Vector3(c.r, c.g, c.b)


func _flood(p: Vector3, n: Vector3) -> float:
	var i0 := maxf(floorf((p.y - 2.0) / 13.0), 0.0); var sum := 0.0
	for k in 2:
		var y := 2.0 + 13.0 * (i0 - k)
		if y < 0.0: break
		var r := 55.0 * exp(-y / 60.0)
		var d := Vector3(r * clampf(p.x / (0.4 * r), -1, 1), y, r * clampf(p.z / (0.4 * r), -1, 1)) - p
		var m2 := d.length_squared(); d /= sqrt(m2 + 0.0001)
		var e := 200.0 / (m2 + 28.0) * smoothstep(0.02, 0.55, -d.y) * smoothstep(22.0, 3.0, p.y - y) * maxf(n.dot(d) * 0.96 + 0.04, 0.0)
		sum += e / (1.0 + e * 0.45)
	return sum


func _deck(p: Vector3, n: Vector3) -> float:
	var h := p.y - 114.0 if p.y > 100.0 else p.y - 56.5
	return smoothstep(-0.6, 0.0, h) * clampf(1.0 - h / 7.0, 0, 1) * (0.55 + 0.45 * n.y)


func _par(m: ShaderMaterial, n: String, d): var v = m.get_shader_parameter(n); return d if v == null else v


func _build(o: String) -> void:
	var f := FileAccess.open(o + "/keep.bin", FileAccess.READ); var scene := Node3D.new(); scene.name = "RideTower"; var total := 0; var kept := 0; var eye0 := main.lift; var bags := {}
	for p in _parts():
		var n: MeshInstance3D = p[0]; var s: int = p[1]; var cnt := f.get_32(); var ix := f.get_buffer(cnt * 4).to_int32_array()
		var a := n.mesh.surface_get_arrays(s); total += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3; kept += cnt / 3
		if cnt == 0: continue
		var m := n.get_surface_override_material(s) as ShaderMaterial
		var baked := m.shader.resource_path.contains("baked") or m.shader.resource_path.contains("glass")
		var used := {}; var nix := PackedInt32Array(); nix.resize(cnt); var order := PackedInt32Array()
		for k in cnt:
			var i := ix[k]
			if not used.has(i): used[i] = order.size(); order.append(i)
			nix[k] = used[i]
		var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_INDEX] = nix
		for c in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
			if a[c] == null: continue
			var d = a[c].duplicate(); d.resize(order.size())
			for k in order.size(): d[k] = a[c][order[k]]
			b[c] = d
		if not baked:
			_env = _probe_image(m); var t := n.global_transform; var col := PackedColorArray(); col.resize(order.size()); var v: PackedVector3Array = b[Mesh.ARRAY_VERTEX]; var nn: PackedVector3Array = b[Mesh.ARRAY_NORMAL]
			var src: PackedColorArray = b[Mesh.ARRAY_COLOR] if b[Mesh.ARRAY_COLOR] else PackedColorArray(); var lamps: float = _par(m, "lamps", 1.0); var grime: float = _par(m, "grime", 1.0); var self_: float = _par(m, "self_light", 0.0)
			var gold := Vector3(1.0, 0.62, 0.27) * lamps; var sun := (Vector3(-0.5714, 0.0872, -0.8160) + Vector3(0, 0.12, 0)).normalized()
			for k in order.size():
				var w := t * v[k]; var r := (t.basis * nn[k]).normalized(); var at := clampf((w.y - 1.6) / 105.3, 0, 1)       # which way the iron faces the guest: judged from the cabin at the same height
				var e: Vector3 = eye0.curve.sample_baked(eye0.toast_at * at, true) + Vector3(0, 1.6, 0); if r.dot(e - w) < 0.0: r = -r
				var c := src[k] if src.size() else Color.WHITE; var open := c.a; var shade := open * open * 0.85
				var sk := _probe(r, 1.0); var g := sk.dot(Vector3(0.3, 0.5, 0.2)); sk = sk.lerp(Vector3(0.94, 0.97, 1.16) * g, 0.62)
				var dif := _flood(w, r) if lamps > 0.0 and self_ <= 0.0 else 0.0
				var l := sk * 1.75 * shade + Vector3(0.62, 0.30, 0.17) * maxf(r.dot(sun), 0.0) * shade * 0.9 + gold * (dif * lerpf(open, 1.0, 0.3) + 0.015 * shade) * 0.85 + Vector3(1.0, 0.66, 0.34) * (_deck(w, r) * 0.55 * shade)
				if self_ > 0.0: l = Vector3(c.r, c.g, c.b) * self_
				l *= lerpf(1.0, 0.98, grime); l *= Vector3.ONE.lerp(Vector3(0.47, 0.45, 0.43), clampf((1.0 - open) * 1.25, 0, 1) * grime * 0.8)
				var red: bool = _par(m, "facade", 0.0) > 0.0 and c.r > c.g * 2.5; var kind := 1.0      # alpha tells the shader: 0 = restaurant wall, 0.5 = its roof
				if red and absf(r.y) < 0.5: kind = 0.0
				elif red and absf(r.y) > 0.5: kind = 0.5
				if self_ <= 0.0: l *= Vector3(1.0, 0.86, 0.76) * Color(c.r, c.g, c.b).get_luminance() if kind == 0.5 else Vector3(c.r, c.g, c.b)
				l = Vector3(sqrt(l.x / 4.0), sqrt(l.y / 4.0), sqrt(l.z / 4.0)); col[k] = Color(minf(l.x, 1), minf(l.y, 1), minf(l.z, 1), kind)       # stored as a root: no steps in the dark
			b[Mesh.ARRAY_COLOR] = col; b[Mesh.ARRAY_TEX_UV2] = null; b[Mesh.ARRAY_NORMAL] = null
		var v2: PackedVector3Array = b[Mesh.ARRAY_VERTEX]
		for k in v2.size(): v2[k] = n.global_transform * v2[k]
		b[Mesh.ARRAY_VERTEX] = v2
		if b[Mesh.ARRAY_NORMAL] != null:
			var n2: PackedVector3Array = b[Mesh.ARRAY_NORMAL]
			for k in n2.size(): n2[k] = (n.global_transform.basis * n2[k]).normalized()
			b[Mesh.ARRAY_NORMAL] = n2
		var near := Backdrop.stays(n.name); var key := m.resource_path + ("|near" if near else "") + ("" if cnt < 12000 else "|" + n.name)      # small pieces of one material travel together
		if not bags.has(key): bags[key] = [m, near, baked, b]; continue
		var g: Array = bags[key][3]; var off: int = g[Mesh.ARRAY_VERTEX].size()
		for c in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
			if (g[c] == null) != (b[c] == null): push_error("PACK error: different corners in " + key); continue
			if g[c] != null: var all = g[c]; all.append_array(b[c]); g[c] = all
		var ii: PackedInt32Array = g[Mesh.ARRAY_INDEX]
		for k in nix: ii.append(k + off)
		g[Mesh.ARRAY_INDEX] = ii
	for key in bags:
		var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bags[key][3])
		var i := MeshInstance3D.new(); i.mesh = mesh; i.name = ("Near" if bags[key][1] else "Far") + str(scene.get_child_count()); i.set_meta("mat", bags[key][0].resource_path); i.set_meta("near", bags[key][1]); i.set_meta("baked", bags[key][2]); scene.add_child(i); i.owner = scene
	var ps := PackedScene.new(); ps.pack(scene); print("PACK save ", ResourceSaver.save(ps, "res://assets/world/ride_tower.scn", ResourceSaver.FLAG_COMPRESS), " kept %d of %d in %d pieces" % [kept, total, scene.get_child_count()])


var _imgs := {}
func _probe_image(m: ShaderMaterial) -> Image:
	var t: Texture2D = m.get_shader_parameter("env")
	if not _imgs.has(t):
		var i := t.get_image()
		if i.is_compressed(): i.decompress()
		if i.has_mipmaps(): i.clear_mipmaps()
		i.convert(Image.FORMAT_RGBF); i.resize(16, 8, Image.INTERPOLATE_TRILINEAR); _imgs[t] = i
	return _imgs[t]
