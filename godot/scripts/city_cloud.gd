class_name CityCloud extends Node3D
## The city: 13 million dots made from the painted pictures and videos. Pieces come from scripts/pack_cloud.py.
## PC reads them from the project. The browser downloads them next to index.html, rough layer first, so the ride can start early.
signal ready_to_show
signal trouble                             # browser: something the evening cannot start without did not arrive. Waits for "again"
signal again
@export_dir var folder := "res://assets/world/cloud_outer"       # cloud = the whole city, cloud_outer = without the square under the tower (that is geometry, see centre.gd)
const AIR_GROW := 2.2                      # light city only: bigger dots close the gaps, from the air and from the lift
const LIGHT_GROW := 1.5
const SHARE := [0.12, 0.40, 1.0]           # part of all dots on screen once layer 1, 2, 3 is in
var mat := ShaderMaterial.new()
var started := false                       # the first layer is on screen (or failed): the ride may begin
var layers := 3
var loaded := 0
var backdrop: Backdrop                     # headset and phones: the 360 degree pictures come the same way as the dots
var web := OS.has_feature("web")


func _ready() -> void:
	mat.shader = load("res://shaders/city_dots.gdshader")
	mat.set_shader_parameter("sky_match", 1.0); Director.lighter(mat)
	_floor()
	if "--centre=dots" in Director.args(): folder = "res://assets/world/cloud"
	if Director.small():                       # phones and headsets
		layers = 1
		if get_parent() is Director and not "--noviews" in Director.args(): backdrop = get_parent().backdrop
	for a in Director.args(): if a.begins_with("--layers="): layers = int(a.get_slice("=", 1))
	var txt := (await _sure("city_index.json")).get_string_from_utf8()
	var idx = JSON.parse_string(txt) if txt != "" else null
	if idx == null: push_error("city: no index"); _start(); return
	if backdrop: await _views()
	if backdrop and layers == 1 and not "--plaindots" in Director.args() and range(Backdrop.RIDE.size()).all(func(k): return backdrop.views.has("ride%d" % k)):
		var far := await _get_file(Relief.FILE, Relief.bytes())
		if far.size() == Relief.bytes():      # no dots at all in the headset's ride
			backdrop.relief = Relief.new(far); add_child(backdrop.relief); _ground.hide(); loaded = 1; _start(); print("[city] relief"); return
	slim = layers == 1 and Director.small() and not "--olddots" in Director.args() and idx.files.any(func(f): return int(f.layer) == 0)      # the headset's own, evenly spread dots (scripts/headset_dots.py)
	for l in ([0] if slim else range(1, layers + 1)):
		for f in idx.files:
			if int(f.layer) != l: continue
			var z := await _sure(f.file, int(f.raw)) if l < 2 else await _get_file(f.file, int(f.raw))
			if z.is_empty(): push_error("city: missing " + f.file); continue
			await _add(z)
		if slim and backdrop and range(Backdrop.RIDE.size()).all(func(k): return backdrop.views.has("ride%d" % k)) and not "--plaindots" in Director.args(): mat.shader = load("res://shaders/city_dots_ride.gdshader")
		_grow = 1.0 if slim else 1.5 * minf(1.0 / sqrt(SHARE[l - 1]), 2.4); set_air(_air)
		loaded = maxi(l, 1); _start()
	print("[city] %d layers in" % layers)


## All of them before the ride may begin: the slim tower of the headset build cannot be shown from outside.
func _views() -> void:
	var txt := (await _sure("views.json")).get_string_from_utf8(); var list = JSON.parse_string(txt) if txt != "" else null
	if list == null: return
	for v in list:
		var b := await _sure(v.file, int(v.raw))
		if not b.is_empty(): backdrop.take(v.spot, int(v.size), b); await get_tree().process_frame


var _grow := 1.5
var _ground: MeshInstance3D
var slim := false
var soft: ShaderMaterial                   # the coloured floor (headset and phones)
var _air := false

## Seen from the air the light city (headset, phone) has gaps between its dots: make them bigger for that one shot.
func set_air(on: bool) -> void:
	_air = on
	mat.set_shader_parameter("grow", _grow * (1.0 if layers > 1 or slim else AIR_GROW if on else LIGHT_GROW))


func _start() -> void:
	if not started: started = true; ready_to_show.emit()


## A dark floor under everything: a gap between dots shows shade, not sky.
func _floor() -> void:
	var m := CylinderMesh.new(); m.top_radius = 6000.0; m.bottom_radius = 6000.0; m.height = 0.1; m.radial_segments = 96
	var dark := StandardMaterial3D.new(); dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; dark.albedo_color = Color8(20, 21, 26); m.material = dark
	var f := MeshInstance3D.new(); f.mesh = m; f.position.y = -16.0; add_child(f); _ground = f
	if Director.small() and not "--olddots" in Director.args():      # in the colours of the city, out to the horizon
		soft = ShaderMaterial.new(); soft.shader = load("res://shaders/city_floor.gdshader"); soft.set_shader_parameter("city", load("res://assets/world/city_floor.png"))
		m.top_radius = 20000.0; m.bottom_radius = 20000.0; m.material = soft; f.extra_cull_margin = 16000.0


signal _landed
var _keep: JavaScriptObject

## The same, but never gives up: without this file the evening would look broken, so the guest is asked to try again.
func _sure(n: String, raw := 0) -> PackedByteArray:
	while true:
		var b := await _get_file(n, raw)
		if not b.is_empty() or not web: return b
		push_warning("city: no " + n); trouble.emit(); await again
	return PackedByteArray()


## Gives the bytes, already unpacked if packed. The browser fetches and unpacks in the background, so the ride does not stutter.
func _get_file(n: String, raw := 0) -> PackedByteArray:
	if not web:
		var b := FileAccess.get_file_as_bytes(("res://assets/world/views" if n.begins_with("view") else folder).path_join(n))
		return b.decompress(raw, FileAccess.COMPRESSION_DEFLATE) if raw and not b.is_empty() else b
	for wait: float in [0.0, 0.7, 2.0, 5.0]:      # a short drop in the Wi-Fi is over by then
		if wait > 0.0: await get_tree().create_timer(wait).timeout
		var got := [PackedByteArray()]
		_keep = JavaScriptBridge.create_callback(func(a: Array): got[0] = JavaScriptBridge.js_buffer_to_packed_byte_array(a[0]) if a[0] != null else PackedByteArray(); _landed.emit())
		JavaScriptBridge.get_interface("window").set("__city_landed", _keep)
		JavaScriptBridge.eval("fetch(new URL('city/%s', location.href), {signal: AbortSignal.timeout(120000)}).then(r => { if (!r.ok) throw r.status; return %s }).then(b => window.__city_landed(b)).catch(e => { console.warn('city file', e); window.__city_landed(null) })" % [n, "new Response(r.body.pipeThrough(new DecompressionStream('deflate'))).arrayBuffer()" if raw else "r.arrayBuffer()"], true)
		await _landed
		if not got[0].is_empty() and (raw == 0 or got[0].size() == raw): return got[0]      # half a file is no file
	return PackedByteArray()


## The bytes go to the graphics card as they are: 8 bytes of place (rounded inside each block), 4 bytes of colour and size.
func _add(d: PackedByteArray) -> void:
	var n := d.decode_s32(0); var at := 4 + n * 28
	for k in n:
		var o := 4 + k * 28
		var c := d.decode_s32(o); var f := d.slice(o + 4, o + 28).to_float32_array()
		var box := AABB(Vector3(f[0], f[1], f[2]), Vector3(f[3], f[4], f[5]))
		var mesh := RenderingServer.mesh_create()
		RenderingServer.mesh_add_surface(mesh, {"primitive": RenderingServer.PRIMITIVE_POINTS, "format": RenderingServer.ARRAY_FORMAT_VERTEX | RenderingServer.ARRAY_FORMAT_COLOR | RenderingServer.ARRAY_FLAG_COMPRESS_ATTRIBUTES | RenderingServer.ARRAY_FLAG_FORMAT_CURRENT_VERSION,
			"vertex_data": d.slice(at, at + c * 8), "attribute_data": d.slice(at + c * 8, at + c * 12), "vertex_count": c, "aabb": box})
		at += c * 12
		var i := RenderingServer.instance_create2(mesh, get_world_3d().scenario)
		RenderingServer.instance_geometry_set_material_override(i, mat.get_rid())
		RenderingServer.instance_set_visible(i, is_visible_in_tree())
		_rids.append([mesh, i])
		if web and started: await get_tree().process_frame      # one block a frame, so the ride stays smooth

var _rids := []

func _notification(w: int) -> void:
	if w == NOTIFICATION_VISIBILITY_CHANGED: for r in _rids: RenderingServer.instance_set_visible(r[1], is_visible_in_tree())
	if w == NOTIFICATION_PREDELETE:
		for r in _rids: RenderingServer.free_rid(r[1]); RenderingServer.free_rid(r[0])
