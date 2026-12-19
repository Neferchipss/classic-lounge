class_name Arm extends MeshInstance3D
## A sleeved arm from a hand back to a shoulder, so the hands belong to people. The guest: dark jacket, white cuff, back to their own shoulder. The woman: satin sleeve to the elbow, from beside them.
const RINGS := [0.0, 0.012, 0.030, 0.045, 0.046, 0.052, 0.065]
const FORE := 0.265                         # wrist to elbow, elbow to shoulder
const UPPER := 0.30
var hers := false
var mat := ShaderMaterial.new()


func _init(woman := false) -> void:
	hers = woman
	var t := PackedFloat32Array(RINGS); for k in 52: t.append(0.08 + 0.92 * k / 51.0)
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var n := 25
	for r in t.size():
		for k in n: v.append(Vector3(k, r, 0) * 0.01); uv.append(Vector2(float(k) / (n - 1), t[r]))
		if r > 0: for k in n - 1: var a := (r - 1) * n + k; ix.append_array([a, a + n, a + 1, a + 1, a + n, a + n + 1])
	var g := []; g.resize(Mesh.ARRAY_MAX); g[Mesh.ARRAY_VERTEX] = v; g[Mesh.ARRAY_TEX_UV] = uv; g[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g); mesh = m
	mat.shader = load("res://shaders/sleeve.gdshader"); mat.set_shader_parameter("env", load("res://assets/world/probes/cabin.res"))
	if hers: mat.set_shader_parameter("wide", Vector3(0.052, 0.050, 0.060)); mat.set_shader_parameter("cloth", Vector3(0.115, 0.006, 0.022))
	else: mat.set_shader_parameter("cuff", 1.0)
	material_override = mat; top_level = true; extra_cull_margin = 16000.0; cast_shadow = SHADOW_CASTING_SETTING_OFF


## hand = the palm in the world (+Z runs up the arm), where = the shoulder in the world.
func aim(hand: Transform3D, size: float, where: Vector3, there: float) -> void:
	visible = there > 0.01
	if not visible: return
	global_transform = Transform3D.IDENTITY
	var z := hand.basis.z.normalized(); var wrist := hand * Vector3(0, 0, 0.068 * size); var el := wrist + z * FORE * size
	if not hers:                            # elbow where this wrist and this shoulder allow it, as near as possible to where the hand points back to
		var reach := 0.985 * (FORE + UPPER) * size
		if (where - wrist).length() > reach: where = wrist + (where - wrist).normalized() * reach      # never stretch the arm: past its reach the shoulder comes along (out of sight) instead (18 Dec)
		var to := where - wrist; var d := maxf(to.length(), 0.05); var k := maxf(1.0, d / (0.985 * (FORE + UPPER))); var f := FORE * k; var u := UPPER * k; var ax := to / d
		var a := clampf((f * f - u * u + d * d) / (2.0 * d), -f, f); var mid := wrist + ax * a
		var pole := (el - mid) / FORE + Vector3.DOWN * 0.35; pole -= ax * pole.dot(ax)
		if pole.length() < 0.05: pole = Vector3.DOWN - ax * Vector3.DOWN.dot(ax)
		el = mid + pole.normalized() * sqrt(maxf(f * f - a * a, 0.0))
	var start := hand * Vector3(0, 0, (0.225 if hers else 0.086) * size)
	var plane := (el - start).cross(where - el)
	if plane.length() < 0.004: plane = hand.basis.x
	for p in [["from", start], ["from_dir", z.lerp((el - start).normalized(), 0.0 if hers else 0.45).normalized()], ["elbow", el], ["shoulder", where], ["side", plane.normalized()], ["there", there]]: mat.set_shader_parameter(p[0], p[1])
