class_name XrMenu extends Node3D
## Headset: the main menu, floating in front of the guest over Paris from the air. Start and Exit. Choose by pointing and pinching, with the trigger, or by touching it with a finger.
signal start
signal leave
const FAR := 1.35                          # metres in front of the eyes
const CREAM := Color(1.0, 0.95, 0.86)
const SIZE := Vector2(0.46, 0.125)
const PLATE := "shader_type spatial; render_mode unshaded, cull_disabled, depth_test_disabled, fog_disabled, shadows_disabled, blend_mix;
uniform vec2 size = vec2(1.0); uniform float round_ = 0.03; uniform vec4 fill : source_color = vec4(0.05, 0.02, 0.025, 0.72); uniform vec4 rim : source_color = vec4(0.93, 0.70, 0.36, 1.0); uniform float lit = 0.0; uniform float there = 1.0;
void fragment() { vec2 p = (UV - 0.5) * size; vec2 q = abs(p) - size * 0.5 + round_ + 0.004; float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_; float w = fwidth(d);
	float edge = 1.0 - smoothstep(0.0013, 0.0013 + w, abs(d + 0.0016)); float in_ = 1.0 - smoothstep(-w, 0.0, d); vec4 f = mix(fill, vec4(rim.rgb * 0.42, 0.92), lit);
	ALBEDO = mix(f.rgb, rim.rgb, edge); ALPHA = max(in_ * f.a, edge * rim.a) * there; }"
const DOT := "shader_type spatial; render_mode unshaded, cull_disabled, depth_test_disabled, fog_disabled, shadows_disabled, blend_mix; uniform float there = 1.0; uniform float beam = 0.0;
void fragment() { float r = length(UV - 0.5) * 2.0; ALBEDO = vec3(1.0, 0.93, 0.80); ALPHA = there * mix(1.0 - smoothstep(0.55, 1.0, r), 0.55 * smoothstep(0.0, 0.35, UV.y) * (1.0 - abs(UV.x - 0.5) * 2.0), beam); }"
var rig: Rig
var open := false
var there := 0.0
var hover := [-1, -1]                      # per hand: 0 = Start, 1 = Exit
var _since := 0.0
var _all: Array[ShaderMaterial] = []
var _labels: Array[Label3D] = []
var _buttons: Array[MeshInstance3D] = []
var _lit := [0.0, 0.0]
var _dots: Array[MeshInstance3D] = []
var _beams: Array[MeshInstance3D] = []
var _aim := [Vector3.ZERO, Vector3.ZERO]
var _touched := [false, false]
var _hint: Label3D


func _ready() -> void:
	top_level = true; hide()
	_plate(Vector2(0.94, 0.70), Vector3(0, 0, -0.004), 0.045, Color(0.05, 0.02, 0.025, 0.66), 110)
	_text("An Evening Above Paris", 96, Vector3(0, 0.215, 0), 0.00068)
	_hint = _text("", 46, Vector3(0, 0.130, 0), 0.00062)
	for k in 2:
		var at := Vector3(0, 0.005 - 0.165 * k, 0.004)
		_buttons.append(_plate(SIZE, at, 0.030, Color(0.42, 0.14, 0.07, 0.85) if k == 0 else Color(0.10, 0.05, 0.05, 0.80), 112))
		_text(["Start", "Exit"][k], 84, at + Vector3(0, 0, 0.002), 0.00062)
	for s in 2:
		_dots.append(_quad(Vector2(0.016, 0.016), DOT, 120)); _beams.append(_quad(Vector2(0.004, 1.0), DOT, 119)); (_beams[s].material_override as ShaderMaterial).set_shader_parameter("beam", 1.0)


func _quad(size: Vector2, code: String, order: int) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = size; var i := MeshInstance3D.new(); i.mesh = q; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = code; m.render_priority = order; i.material_override = m; add_child(i); _all.append(m); return i


func _plate(size: Vector2, at: Vector3, round_: float, fill: Color, order: int) -> MeshInstance3D:
	var i := _quad(size, PLATE, order); i.position = at; var m: ShaderMaterial = i.material_override
	m.set_shader_parameter("size", size); m.set_shader_parameter("round_", round_); m.set_shader_parameter("fill", fill); return i


func _text(s: String, size: int, at: Vector3, px: float) -> Label3D:
	var l := Label3D.new(); l.text = s; l.font = load("res://assets/fonts/PlayfairDisplay.ttf"); l.font_size = size; l.pixel_size = px; l.position = at; l.modulate = CREAM; l.outline_size = 0
	l.no_depth_test = true; l.render_priority = 115; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; add_child(l); _labels.append(l); return l


func show_up() -> void: open = true; there = 0.0; _since = 0.0; _touched = [true, true]; place(); show()


## In front of the guest, straight up, a little below the eyes.
func place() -> void:
	var c := rig.cam.global_transform; var f := -c.basis.z; f.y = 0.0
	if f.length() < 0.1: f = -rig.global_basis.z
	f = f.normalized(); global_transform = Transform3D(Basis.looking_at(f), c.origin + f * FAR + Vector3(0, -0.06, 0))


func tick(dt: float) -> void:
	_since += dt; there = move_toward(there, 1.0 if open else 0.0, dt / 0.5); visible = there > 0.0
	if not visible: return
	if _since < 0.5: place()               # the headset finds its place in the first moments
	var to := global_position - rig.cam.global_position; var f := -rig.cam.global_basis.z; to.y = 0.0; f.y = 0.0
	if open and (absf(f.signed_angle_to(to, Vector3.UP)) > 1.2 or absf(to.length() - FAR) > 0.7): place(); there = 0.0      # turned away or walked off: it comes along
	var by_hand := false
	for s in 2:
		var h := rig.hands[s]; var hit := Vector3.INF; hover[s] = -1; var o := Vector3.ZERO; var d := Vector3.ZERO
		if h.active and open:
			if h.source == "tracking": by_hand = true; o = h.pinch(); d = (o - h.shoulder - Vector3(0, 0.06, 0)).normalized()
			else:
				o = rig.ctrl[s].global_position; d = -(rig.ctrl[s].global_basis * Basis(Vector3.RIGHT, -0.6)).z
				var k := XRServer.get_tracker("left_hand" if s == 0 else "right_hand") as XRPositionalTracker
				if k and k.has_pose("aim") and k.get_pose("aim").has_tracking_data: var p := rig.global_transform * k.get_pose("aim").get_adjusted_transform(); o = p.origin; d = -p.basis.z
			_aim[s] = d if _aim[s] == Vector3.ZERO else (_aim[s] as Vector3).slerp(d, 1.0 - exp(-dt * 14.0)).normalized(); d = _aim[s]
			var a := to_local(o); var b := global_basis.inverse() * d
			if b.z < -0.05 and a.z > 0.0: hit = a - b * (a.z / b.z)
			var tip := to_local(h.tip()); var near := tip.z < 0.012 and tip.z > -0.08 and _on(tip, 0.0) >= 0
			if near: hit = Vector3(tip.x, tip.y, 0.0)
			if hit.is_finite(): hover[s] = _on(hit, 0.012)
			if hover[s] >= 0 and _since > 0.8 and (rig.chosen[s] or (near and not _touched[s])): _choose(hover[s])
			_touched[s] = near
		else: _aim[s] = Vector3.ZERO
		var on := hit.is_finite() and absf(hit.x) < 0.7 and absf(hit.y) < 0.6
		_dots[s].visible = on; _beams[s].visible = on
		if on:
			_dots[s].position = hit + Vector3(0, 0, 0.006); var e := to_global(hit); var from := o + (e - o).normalized() * 0.05; var up := e - from
			var x := up.cross(rig.cam.global_position - from).normalized(); _beams[s].global_transform = Transform3D(Basis(x, -up, x.cross(-up).normalized()), (e + from) * 0.5)
	_hint.text = "Point and pinch to choose" if by_hand else "Point and pull the trigger to choose"
	for k in 2: _lit[k] = move_toward(_lit[k], 1.0 if k in hover else 0.0, dt / 0.12); (_buttons[k].material_override as ShaderMaterial).set_shader_parameter("lit", _lit[k]); _buttons[k].scale = Vector3.ONE * (1.0 + 0.03 * _lit[k])
	for m in _all: m.set_shader_parameter("there", there)
	for l in _labels: l.modulate.a = there


func _on(p: Vector3, grow: float) -> int:
	for k in 2: if Rect2(Vector2(_buttons[k].position.x, _buttons[k].position.y) - SIZE * 0.5, SIZE).grow(grow).has_point(Vector2(p.x, p.y)): return k
	return -1


func _choose(k: int) -> void:
	open = false; Sfx.play("button_press", -6, global_position)
	if k == 0: start.emit()
	else: leave.emit()
