class_name Burst extends Node3D
## After the glasses meet: the filmed splash (Seedance, on black, after the client's film) rises from both glasses as two globules, they swirl, melt into one and burst, and the logo forms out of the drops. No flash, no fire (client, 17 Dec).
## The film is a card with one picture per frame, packed by scripts/splash_film.py. All from one clock, so it can be stopped at any moment: set `clock`.
const BOOM := 3.5                                         # seconds from the clink to the burst. Same number as "after" of the toast in timeline.json
const MID := Vector3(0, 1.64, -0.98)                      # middle of the swirl and the logo, lift space
const LOGO := "res://assets/brand_logo_PLACEHOLDER.glb"   # left out of the public web build, like the flat one
const HIT := 97.0                                          # the frame where the one drop bursts = BOOM
var clock := -1.0
var gone := 0.0: set = _set_gone
var from := [MID, MID]
var has_logo := false
var _film := MeshInstance3D.new()
var _frames := 0
var _parts: Array = []                                    # [letter, where it ends, its drop, delay, is the plate, number]
var _running := false


func build() -> void:
	var env: Texture2D = load("res://assets/world/probes/cabin.res")
	var card := QuadMesh.new(); card.size = Vector2(848.0 / 480.0, 1.0); _film.mesh = card
	_film.material_override = _mat("burst_film", {"film": _load_film()}); _film.material_override.render_priority = 4; add_child(_film)
	has_logo = ResourceLoader.exists(LOGO)
	if has_logo:
		var tree: Node3D = (load(LOGO) as PackedScene).instantiate(); add_child(tree)
		for m: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
			var plate := m.name.begins_with("Plate"); var home := m.position
			m.material_override = _mat("burst_logo", {"env": env, "plate": 1.0 if plate else 0.0, "side": 1.0 if home.x > 0.0 else 0.0})
			var ball: MeshInstance3D = null
			if not plate:
				var s := SphereMesh.new(); s.radius = 0.5; s.height = 1.0; s.radial_segments = 20; s.rings = 10
				ball = MeshInstance3D.new(); ball.mesh = s; ball.material_override = _mat("burst_logo", {"env": env, "drop": 1.0, "side": 1.0 if home.x > 0.0 else 0.0}); add_child(ball)
			_parts.append([m, home, ball, 0.0 if plate else 0.03 + absf(home.x) * 0.45, plate, _parts.size()])
	for n in find_children("*", "GeometryInstance3D", true, false): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stop()


func _mat(shader: String, par: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % shader)
	for k in par: m.set_shader_parameter(k, par[k])
	return m


## Pictures the graphics chip reads as they are: one kind for PCs, one for headsets. Each build carries only its own.
func _load_film() -> Texture2DArray:
	var kinds := ["dxt", "etc"] if RenderingServer.has_os_feature("s3tc") else ["etc", "dxt"]
	for kind in kinds:
		var f := FileAccess.open("res://assets/props/splash/film_%s.bin" % kind, FileAccess.READ)
		if f == null: continue
		var w := f.get_32(); var h := f.get_32(); _frames = f.get_32(); var fmt := f.get_32(); var size := f.get_32()
		var all := f.get_buffer(f.get_length() - f.get_position()).decompress(size, FileAccess.COMPRESSION_ZSTD); var one := size / _frames
		var layers: Array[Image] = []
		for k in _frames: layers.append(Image.create_from_data(w, h, false, fmt, all.slice(k * one, (k + 1) * one)))
		var t := Texture2DArray.new(); t.create_from_images(layers); return t
	push_error("no filmed splash in this build"); return null


func start(left: Vector3, right: Vector3) -> void:
	from = [to_local(left), to_local(right)]
	gone = 0.0; clock = 0.0; _running = true; visible = true; _pose()


func stop() -> void:
	_running = false; visible = false; clock = -1.0; gone = 0.0


## Draw everything once, too small to see, so the first splash does not hang.
func warm(on: bool) -> void:
	if _running: return
	clock = -1.0; _pose(); visible = on
	for n in find_children("*", "GeometryInstance3D", true, false): n.extra_cull_margin = 1e8 if on else 0.0      # also when it is behind the guest; the margin shrinks with the tiny size
	if on: _film.visible = true; _film.scale = Vector3.ONE * 0.001


func _process(dt: float) -> void:
	if not _running: return
	clock += dt
	if clock > BOOM + 14.0 or gone >= 1.0: stop(); return
	_pose()


func _set_gone(g: float) -> void:
	gone = g


## Picture of the film for this moment. The film is even in speed; here the round drop waits less and the burst hangs longer in the air.
func _frame() -> float:
	if clock < 3.0: return clock * 24.0
	if clock < BOOM: return 72.0 + (clock - 3.0) / (BOOM - 3.0) * (HIT - 72.0)
	return HIT + (clock - BOOM) * 15.0


func _pose() -> void:
	var since := clock - BOOM; var at := _frame(); var m: ShaderMaterial = _film.material_override
	# the film: as wide as the two glasses at first, its lower edge on their rims; then it grows up into the swirl and the burst round the logo
	_film.visible = clock >= 0.0 and at < _frames + 6.0
	m.set_shader_parameter("frame", clampf(at, 0.0, _frames - 1.001)); m.set_shader_parameter("rising", 1.0 - smoothstep(0.8, 1.1, clock))
	m.set_shader_parameter("open", smoothstep(-0.12, 0.10, since)); m.set_shader_parameter("fade", smoothstep(_frames - 10.0, _frames + 6.0, at))
	var high := lerpf(0.25, 0.66, smoothstep(0.1, 1.5, clock)) + 0.50 * (1.0 - exp(-maxf(since, 0.0) * 3.2)) + 0.03 * maxf(since, 0.0)
	var rims: Vector3 = (from[0] + from[1]) * 0.5
	_film.transform = Transform3D(Basis.from_scale(Vector3.ONE * high), (rims + Vector3(0, high * 0.5 - 0.02, 0.0)).lerp(MID + Vector3(0, 0, -0.05), smoothstep(0.5, 2.0, clock)))
	for q in _parts:
		var n: MeshInstance3D = q[0]; var home: Vector3 = q[1]; var mat: ShaderMaterial = n.material_override; var w: float = q[3]
		mat.set_shader_parameter("since", maxf(since, 0.0))
		if q[4]:                                             # the plate: a pool that spreads behind the letters, and draws together again at the end
			n.visible = (since > 0.10 and gone < 0.99) or clock < 0.0
			mat.set_shader_parameter("pool", 1.0 if clock < 0.0 else smoothstep(0.10, 1.25, since) * (1.0 - smoothstep(0.15, 1.0, gone)))
			n.transform = Transform3D(Basis(), MID + home); continue
		var t := clampf((since - w) / 0.85, 0.0, 1.0); var out := 1.0 - pow(1.0 - t, 3.0)
		var shape := clampf((since - w - 0.30) / 0.75, 0.0, 1.0); var melt := smoothstep(w, w + 0.55, gone)
		var spring := 1.0 + 0.16 * exp(-shape * 4.0) * sin(shape * 13.0) * smoothstep(0.0, 0.15, shape)          # it overshoots and settles like jelly
		mat.set_shader_parameter("wet", maxf(1.0 - smoothstep(0.65, 1.55, since - w), smoothstep(0.0, 0.4, melt)))
		var arc := Vector3(home.x * 0.25, 0.10 * (1.0 if int(q[5]) % 2 == 0 else -0.8), 0.14) * sin(out * PI)          # each drop swings out on its own bow
		var hover := Vector3(0, sin(maxf(since, 0.0) * 1.3 + w * 9.0) * 0.0025, 0)
		var grown := smoothstep(0.0, 0.55, shape) * (1.0 - smoothstep(0.35, 0.9, melt)); var size := 0.052 * maxf(smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.10, 0.60, shape)), smoothstep(0.2, 0.6, melt) * (1.0 - smoothstep(0.6, 1.0, melt)))
		n.visible = (since > w and grown > 0.01) or clock < 0.0
		n.transform = Transform3D(Basis.from_scale(Vector3(1.0 / sqrt(spring), spring, 1.0) * (maxf(grown, 0.001) if clock >= 0.0 else 1.0)), MID + home * out + arc + hover + Vector3(0, 0.10 * melt * melt, 0.02))
		var ball: MeshInstance3D = q[2]; ball.material_override.set_shader_parameter("since", maxf(since, 0.0) + w * 5.0)
		ball.visible = size > 0.001 or clock < 0.0; var flat := smoothstep(0.0, 0.5, shape) * (1.0 - melt)          # the drop lands, spreads, and the letter rises out of it
		ball.transform = Transform3D(Basis.from_scale(Vector3(1.0 + 0.7 * flat, 1.0 + 0.5 * flat, 1.0 - 0.5 * flat) * maxf(size, 0.001)), n.position + Vector3(0, 0, 0.004))
