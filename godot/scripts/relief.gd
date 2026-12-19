class_name Relief extends Node3D
## The city of the headset's ride as a solid surface (shaders/relief.gdshader). One net for the whole way up, only the distances and pictures change. Cut into 24 slices: what is behind the guest is not drawn.
const COLS := 1200
const ROWS := 205
const SLICES := 24
const FILE := "view_ride_depth.bin"
var mat := ShaderMaterial.new()
var far: Array[ImageTexture] = []
var _slices: Array[MeshInstance3D] = []
var _rays: Array[PackedVector3Array] = []


static func bytes() -> int: return Backdrop.RIDE.size() * COLS * ROWS * 2


func _init(d: PackedByteArray) -> void:
	process_priority = 200                     # after the fake head of the tests (fake_look.gd), or it hides the wrong slices
	var one := COLS * ROWS * 2
	for k in Backdrop.RIDE.size(): far.append(ImageTexture.create_from_image(Image.create_from_data(COLS, ROWS, false, Image.FORMAT_RH, d.slice(k * one, (k + 1) * one))))
	mat.shader = load("res://shaders/relief.gdshader"); mat.render_priority = 20
	var bd := FileAccess.get_file_as_bytes("res://data/far_band_depth.bin")      # sharp far city: scripts/far_band.py
	if bd.size() == 1920 * 720 * 2 and ResourceLoader.exists("res://assets/world/far_band/far_band.png") and "--band" in Director.args():      # off: the dots do not line up with the 4K pictures to the pixel, so it doubled edges (19 Dec). The ride pictures carry the detail instead (top_detail.py SPOT=rideK)
		mat.set_shader_parameter("far_band", load("res://assets/world/far_band/far_band.png"))
		mat.set_shader_parameter("band_depth", ImageTexture.create_from_image(Image.create_from_data(1920, 720, false, Image.FORMAT_RH, bd)))
		mat.set_shader_parameter("band_on", 1.0)
		for a in Director.args():
			for p in ["band_near", "band_full", "band_split", "band_haze", "band_debug"]:
				if a.begins_with("--%s=" % p): mat.set_shader_parameter(p, float(a.get_slice("=", 1)))
		print("[relief] sharp far city on")
	var n := COLS / SLICES + 1; var ix := PackedInt32Array()
	for r in ROWS - 1: for c in n - 1: var a := r * n + c; ix.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	for s in SLICES:
		var v := PackedVector3Array(); var rays := PackedVector3Array()
		for r in ROWS: for c in n: v.append(Vector3(s * (n - 1) + c, r, 0))
		for e: float in [20.0, 5.0, -10.0, -25.0, -40.0, -60.0, -80.0]: for c: float in [0.0, 0.5, 1.0]: var az := ((s + c) / SLICES - 0.5) * TAU; rays.append(Vector3(sin(az) * cos(deg_to_rad(e)), sin(deg_to_rad(e)), -cos(az) * cos(deg_to_rad(e))))
		var g := []; g.resize(Mesh.ARRAY_MAX); g[Mesh.ARRAY_VERTEX] = v; g[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g); m.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
		var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); _slices.append(i); _rays.append(rays)


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_visible_in_tree(): return
	var f := -cam.global_basis.z
	for s in SLICES: _slices[s].visible = Array(_rays[s]).any(func(r: Vector3): return r.dot(f) > 0.42)      # within 65 degrees of where the guest looks
