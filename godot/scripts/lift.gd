class_name Lift extends Node3D
## The cabin: travel, doors, button. Origin = where the guest stands, -Z = towards the river. The front window (4.2 m) faces the river.
## uw() gives a place in cabin measures: x = towards the front window (walls at 1.75 and 4.85), y = to the right (walls at -2.1 and 2.1). In by the doors at 2.1, out by the ones at -2.1.
signal moved(delta: Vector3)
signal pressed
signal settled
const SPOT := Vector2(3.55, 0.0)
const DOOR_U := 3.25
const WALL := Rect2(1.75, -2.1, 3.1, 4.2)
const BUTTON_ON := "stand"
const CAP_FACE := 0.015                   # how far the button stands out of the plate
const CAP_TRAVEL := 0.009
const EASE_IN := 4.0
const EASE_OUT := 5.0
var curve := Curve3D.new()
var length := 0.0
var toast_at := 0.0                        # distance along the route of the last stop (toast, logo and goodbye happen there)
var riding := false
var arrived := false
var gate_openness := 0.0
var button_live := false
var _t := 0.0
var _time := 1.0
var _from := 0.0
var _to := 0.0
var at := 0.0                              # distance along the route now
var _cap_mat: ShaderMaterial
var _cap_rest: Vector3
var _gate_tw: Tween
var _glow_tw: Tween
@onready var cabin: Node3D = $Cabin
var doors := {}                            # 1: the two leaves of the boarding doors, -1: of the exit
var side := 1                              # the doors that move now
@onready var button: Node3D = $Button
var cap: MeshInstance3D
var feel := RideFeel.new()


func _ready() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lift_path.json"))
	for p in d.points: curve.add_point(Vector3(p[0], p[1], p[2]))
	length = curve.get_baked_length(); toast_at = float(d.toast)
	for s in [1, -1]: doors[s] = [cabin.find_child("DoorA" if s > 0 else "ExitA", true, false), cabin.find_child("DoorB" if s > 0 else "ExitB", true, false)]
	_build_button()
	add_child(feel); feel.setup([cabin, button] as Array[Node3D])
	reset()


## Plate, button and what they hang on, all from scripts/lift_button.py. "frame" = on the window frame (client storyboard), "stand" = brass stand where the old post was.
func _build_button() -> void:
	var on := BUTTON_ON
	for a in Director.args(): if a.begins_with("--button="): on = a.get_slice("=", 1)
	var parts: Node = load("res://assets/props/button/button.glb").instantiate()
	_cap_mat = load("res://assets/materials/M_button.tres").duplicate()
	var stand_mat: ShaderMaterial = _cap_mat.duplicate(); stand_mat.set_shader_parameter("face", 0.0)
	if on == "frame": button.position = Vector3(0.6925, 1.24, -1.235)
	else: button.transform = Transform3D(Basis(Vector3.UP, -0.38) * Basis(Vector3.RIGHT, -0.30), Vector3(0.66, 1.12, -0.85))
	for n in (["Head", "Cap", "WallMount"] if on == "frame" else ["Head", "Cap", "Box", "Pedestal"]):
		var p := parts.find_child(n, true, false) as MeshInstance3D
		p.get_parent().remove_child(p); p.owner = null; button.add_child(p)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.material_override = _cap_mat if n in ["Head", "Cap"] else stand_mat
		if n == "Pedestal": p.transform = Transform3D(button.basis.inverse() * Basis(Vector3.UP, -0.38), Vector3.ZERO)      # the stand stays upright, only the head leans back
		if n == "Cap": cap = p
	parts.free()
	_cap_rest = cap.position


func reset() -> void:
	if _gate_tw: _gate_tw.kill()
	if _glow_tw: _glow_tw.kill()
	riding = false; arrived = false; button_live = false; _t = 0.0; at = 0.0
	feel.reset()
	_place(curve.sample_baked(0))
	side = -1; set_gate(0.0); side = 1; set_gate(0.0)
	_glow(0.0)
	cap.position = _cap_rest


func _place(p: Vector3) -> void:
	global_position = p
	RenderingServer.global_shader_parameter_set("cabin_pos", p)     # the cabin lighting follows the cabin


func set_gate(o: float) -> void:
	gate_openness = o
	var out := Vector3(side, 0, 0) * 0.07 * smoothstep(0.0, 0.12, o)          # the leaves step out of the wall, then slide along it
	var along := Vector3(0, 0, -1) * 0.72 * smoothstep(0.08, 1.0, o)
	doors[side][0].position = out - along
	doors[side][1].position = out + along


## Cabin measures of a place given in this node's own space, and back.
func uw(l: Vector3) -> Vector2: return SPOT + Vector2(-l.z, l.x)
func from_uw(c: Vector2, y := 0.0) -> Vector3:
	var d := c - SPOT
	return Vector3(d.y, y, -d.x)
func door_spot() -> Vector3: return to_global(from_uw(Vector2(DOOR_U, 2.1 * side), 1.2))


func move_gate(open: bool) -> void:
	var spot := door_spot()
	if open: Sfx.play("door_open", 0, spot)
	else: Sfx.play("door_close", -1, spot); Sfx.bed("bed_cabin", 2.0, 1.2)      # from the door itself (spatial sound, 18 Dec; 3 dB less: placed sounds close by are up to 3 dB louder)
	if _gate_tw: _gate_tw.kill()
	_gate_tw = create_tween()
	_gate_tw.tween_method(set_gate, gate_openness, 1.0 if open else 0.0, 1.5).set_trans(Tween.TRANS_SINE)


func contains(p: Vector3) -> bool:
	var l := to_local(p)
	return WALL.has_point(uw(l)) and l.y > -0.5 and l.y < 2.3


func _glow(e: float) -> void: _cap_mat.set_shader_parameter("energy", e)


func arm_button() -> void:
	button_live = true
	_glow_tw = create_tween()
	_glow_tw.tween_method(_glow, 0.0, 1.6, 0.8)


## Fingertips in global space. The cap follows the finger in and fires at the bottom of its travel.
func check_press(tips: Array) -> void:
	if not button_live: return
	var depth := 0.0
	for t in tips:
		var l := button.to_local(t)             # +Z = out towards the guest
		if Vector2(l.x, l.y).length() < 0.05 and l.z < CAP_FACE + 0.006 and l.z > -0.12: depth = maxf(depth, CAP_FACE + 0.006 - l.z)      # 6 mm = the fingertip is round
	cap.position = _cap_rest - Vector3(0, 0, clampf(depth, 0.0, CAP_TRAVEL))
	if depth > CAP_TRAVEL - 0.001: press()


func press() -> void:
	if not button_live: return
	button_live = false
	Sfx.play("button_press", -4, button.global_position)
	if _glow_tw: _glow_tw.kill()
	_glow_tw = create_tween()
	_glow_tw.tween_method(_glow, 6.0, 3.0, 0.8)
	_glow_tw.parallel().tween_property(cap, "position", _cap_rest, 0.4)
	pressed.emit()


func ride(seconds: float, to: float) -> void:
	riding = true
	Sfx.cue("screen", "lift_moves", "%.2f s" % maxf(seconds, EASE_IN + EASE_OUT))
	arrived = false
	_from = at; _to = to
	_t = 0.0
	_time = maxf(seconds, EASE_IN + EASE_OUT)
	Sfx.bed("bed_ride", 0.2, 1.0)
	feel.start()


## Distance along the rail: smooth start, constant speed, smooth stop.
func distance_at(t: float) -> float:
	var way := _to - _from
	var v := way / (_time - EASE_IN * 0.5 - EASE_OUT * 0.5)
	if t < EASE_IN:
		var x := t / EASE_IN
		return v * EASE_IN * (x * x * x - 0.5 * x * x * x * x)
	if t > _time - EASE_OUT:
		var y := (_time - t) / EASE_OUT
		return way - v * EASE_OUT * (y * y * y - 0.5 * y * y * y * y)
	return v * EASE_IN * 0.5 + v * (t - EASE_IN)


func tick(dt: float) -> void:
	if not riding: feel.tick(dt, false, 0.0, 0.0, 0.0); return
	_t = minf(_t + dt, _time)
	at = _from + distance_at(_t)
	var d := curve.sample_baked(at, true) - global_position
	_place(global_position + d)
	moved.emit(d)
	feel.tick(dt, true, global_position.y, smoothstep(0.0, EASE_IN, _t) * smoothstep(0.0, EASE_OUT, _time - _t), _time - _t)
	if _t >= _time:
		riding = false
		arrived = true
		Sfx.cue("screen", "lift_stops")
		feel.arrive()
		settled.emit()
