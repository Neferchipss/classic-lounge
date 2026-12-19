class_name Backdrop extends Node3D
## Headset browser and phones: wherever the guest stands still, the far world is one 360 degree picture, taken in the full PC version (tools/bake_views).
## Far lighter than drawing Paris, and it shows all 13 million dots. Only what is close enough to look solid stays real. Without the pictures everything is drawn as before.
const SPOTS := ["aerial", "welcome", "approach", "top"]
const RIDE := [0.0, 0.08, 0.18, 0.30, 0.42, 0.54, 0.66, 0.78, 0.89, 1.0]      # parts of the way up where a picture of the city alone (no tower, no square) was taken: the dots show pieces of these while the lift moves
const NEAR_TOP := ["LiftB_Rails", "Shafts_Lift", "Floor2_Landing", "Tower_Level2_ParkRight", "Tower_Level2_RiverLeft", "Tower_Level2_RiverRight", "Tower_Mid_RiverRight"]      # tower parts right beside the cabin at the last stop
const PATCH := 13.0                        # metres of real ground round the feet on the square
var d: Director
var views := {}                            # spot -> Cubemap
var now := ""
var _tw: Tween
var _patch: MeshInstance3D
var _laid := {}                           # spot -> [mesh, material], made once


static func stays(n: String) -> bool: return NEAR_TOP.any(func(k): return k in n)


static func eye(n: String, m: Director) -> Vector3:
	if n.begins_with("ride"): return m.lift.curve.sample_baked(m.lift.toast_at * RIDE[int(n.trim_prefix("ride"))], true) + Vector3(0, 1.64, 0)
	match n:
		"aerial": return Opening.FROM
		"welcome": return Director.SQUARE + Vector3(0, 1.66, 0)
		"approach": return Director.WAY[0] + Vector3(0, 1.66, 0)
	return m.lift.curve.sample_baked(m.lift.toast_at, true) + Vector3(0, 1.64, 0)


func _ready() -> void:
	_set_mix(0.0)
	_patch = MeshInstance3D.new(); _patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _patch.extra_cull_margin = 16000.0; _patch.hide(); add_child(_patch)


## Can this device show packed (ETC2) pictures as they are? Headsets and phones can. Asked directly: the engine's own answer is wrong in a PC browser.
static var _can := -1
static func _packed() -> bool:
	if _can < 0: _can = int(RenderingServer.has_os_feature("etc2") if not OS.has_feature("web") else bool(JavaScriptBridge.eval("!!document.createElement('canvas').getContext('webgl2')?.getExtension('WEBGL_compressed_texture_etc')", true)))
	return _can == 1


## Called by the city loader, one spot after the other: the opening first.
func take(n: String, size: int, bytes: PackedByteArray) -> void:
	var one := bytes.size() / 6; var faces: Array[Image] = []
	for k in 6:
		var f := Image.create_from_data(size, size, true, Image.FORMAT_ETC2_RGB8, bytes.slice(k * one, (k + 1) * one))
		if not _packed() and f.decompress() != OK: return      # a PC pretending to be a headset
		faces.append(f)
	var c := Cubemap.new()
	if c.create_from_images(faces) == OK: views[n] = c
	print("[view] %s %s" % [n, "ready" if _packed() else "ready, unpacked"])


var relief: Relief                         # the city of the ride as a solid surface
var _pair := -1
## Gives the dots the two pictures nearest to the lift's height. With one missing they keep their plain colours.
func _process(_dt: float) -> void:
	if now != "" and now != "top" or d == null: return
	var city: CityCloud = d.get_node("City"); var u := d.lift.at / d.lift.toast_at; var i := 0
	while i < RIDE.size() - 2 and u > RIDE[i + 1]: i += 1
	var k := smoothstep(0.25, 0.75, clampf((u - RIDE[i]) / (RIDE[i + 1] - RIDE[i]), 0.0, 1.0)); var a := "ride%d" % i; var b := "ride%d" % (i + 1)
	if not views.has(a) or not views.has(b) or not (city.slim or relief): return
	for m: ShaderMaterial in ([relief.mat] if relief else [city.mat, city.soft]):
		if m == null: continue
		if _pair != i:
			if relief: m.set_shader_parameter("far_a", relief.far[i]); m.set_shader_parameter("far_b", relief.far[i + 1])
			m.set_shader_parameter("pic_a", views[a]); m.set_shader_parameter("pic_b", views[b]); m.set_shader_parameter("pic_a_at", eye(a, d)); m.set_shader_parameter("pic_b_at", eye(b, d)); m.set_shader_parameter("pics", 0.0 if "--plaindots" in Director.args() else 1.0)
		m.set_shader_parameter("pic_k", k)
	_pair = i


## Straight to this picture, behind black. "" or a picture that is not there = the real world.
func show_at(n: String) -> void:
	if _tw: _tw.kill()
	now = n if views.has(n) else ""
	if now: RenderingServer.global_shader_parameter_set("view", views[now])
	_set_mix(1.0 if now else 0.0); _real()
	_patch.visible = now in ["welcome", "approach"]
	if _patch.visible:
		if not _laid.has(now): _lay(eye(now, d)); _laid[now] = [_patch.mesh, _patch.material_override]
		_patch.mesh = _laid[now][0]; _patch.material_override = _laid[now][1]


## The lift has stopped: the real city turns into the picture, then goes.
func settle_at(n: String, time: float) -> void:
	if not views.has(n) or now == n: return
	RenderingServer.global_shader_parameter_set("view", views[n]); now = n
	_tw = create_tween(); _tw.tween_method(_set_mix, 0.0, 1.0, time); _tw.tween_callback(_real)


func _set_mix(v: float) -> void: RenderingServer.global_shader_parameter_set("view_mix", v)


## Shows or hides the real far world.
func _real() -> void:
	var on := now == ""; var out := not now in ["", "top"]
	d.get_node("City").visible = on; d.get_node("Centre").visible = on
	d.lift.visible = not out
	for p: Node3D in d.get_node("Tower").find_children("*", "MeshInstance3D", true, false): p.visible = on or (now == "top" and (p.get_meta("near") if p.has_meta("near") else stays(p.name)))


## Real ground round the feet: the same triangles as the square, fading into the picture.
func _lay(at: Vector3) -> void:
	var g := d.get_node_or_null("Centre/Ground") as MeshInstance3D
	if g == null: _patch.hide(); return
	var a := g.mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array()
	for k in range(0, ix.size(), 3):
		var box := AABB(v[ix[k]], Vector3.ZERO).expand(v[ix[k + 1]]).expand(v[ix[k + 2]])
		if box.grow(PATCH).has_point(Vector3(at.x, box.get_center().y, at.z)): keep.append_array(ix.slice(k, k + 3))
	if keep.is_empty(): _patch.hide(); return
	a[Mesh.ARRAY_INDEX] = keep; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); _patch.mesh = m
	var mat: ShaderMaterial = g.material_override.duplicate(); mat.shader = load("res://shaders/centre_patch.gdshader"); mat.set_shader_parameter("reach", PATCH); _patch.material_override = mat
