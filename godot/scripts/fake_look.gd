class_name FakeLook extends Node
## Test switch --look (Quest app): the headset lies on the table and the view looks around by itself, however the headset lies. Never worn: the world would turn against the wearer's head.
## Steer it from the PC: a file user://look.txt with "yaw pitch" in degrees (left and up are positive). Delete the file and it goes back to looking around by itself.
## The turn is put on after everything else has run and taken off again before the next picture, so the story never notices it.
var d: Director
var _yaw := 0.0
var _pitch := 0.0
var _was := Transform3D.IDENTITY
var _put := Transform3D.IDENTITY
var _on := false
var _file := 0.0
var _steer := []


func _ready() -> void:
	process_priority = 100                     # after the director
	var first := Before.new(); first.f = self; first.process_priority = -100; add_child(first)


class Before extends Node:
	var f: FakeLook
	func _process(_dt: float) -> void: f.take_off()


func take_off() -> void:
	if _on and d.rig.global_transform.is_equal_approx(_put): d.rig.global_transform = _was      # else the story has just put the guest somewhere new
	_on = false


func _process(dt: float) -> void:
	var r := d.rig
	if not r.xr or r.cam.position.length() < 0.01: return
	_file -= dt
	if _file <= 0.0:
		_file = 0.2; _steer = []
		if FileAccess.file_exists("user://look.txt"):
			var w := FileAccess.get_file_as_string("user://look.txt").strip_edges().split(" ", false)
			if w.size() == 2: _steer = [deg_to_rad(float(w[0])), deg_to_rad(float(w[1]))]
	var want := _path(d.id(), d.t)
	if _steer.size() == 2: want = Vector2(_steer[0], _steer[1])
	var k := 1.0 - exp(-minf(dt, 0.05) * 2.2)
	_yaw = lerpf(_yaw, want.x, k); _pitch = lerpf(_pitch, want.y, k)
	var c := r.cam.transform; var eye := r.cam.global_position; var ahead := -r.cam.global_basis.z
	_was = r.global_transform
	var b := Basis(Vector3.UP, atan2(-ahead.x, -ahead.z) + _yaw) * Basis(Vector3.RIGHT, _pitch) * c.basis.orthonormalized().inverse()
	r.global_transform = Transform3D(b, eye - b * c.origin)
	_put = r.global_transform; _on = true


## Where a guest would look: sideways, up (radians).
func _path(b: String, t: float) -> Vector2:
	match b:
		"aerial": return Vector2(sin(t * 0.55) * 0.5, -0.12)
		"welcome": return Vector2(sin(t * 0.8) * 0.35, 0.16)
		"look_up": return Vector2(sin(t * 0.7) * 0.25, 0.75 * smoothstep(0.0, 3.0, t))
		"approach": return Vector2(0.0, 0.04)
		"step_inside": return Vector2(sin(t * 0.7) * 0.35, 0.0)
		"ascend": return Vector2(-0.15, -0.28)                          # at the button
		"paris_unfolds": return Vector2(sin(t * TAU / 27.0) * 2.4, -0.08)  # far enough round to see the tower behind the cabin
		"sundown": return Vector2(sin(t * 0.42) * 0.6, -0.1)
		"toast": return Vector2(0.0, -0.26)
		"farewell": return Vector2(sin(t * 0.6) * 0.35, 0.0)
	return Vector2.ZERO
