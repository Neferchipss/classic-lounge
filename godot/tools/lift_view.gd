extends Node3D
## Stand in the lift and look around, no timeline. Keys 1-4: ground, 1/3 up, 2/3 up, top.   -- --out=DIR saves stills and quits.
const STOPS := [0.0, 0.33, 0.66, 1.0]
var main: Director
func _ready() -> void: await _start_lift()

func _start_lift() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_prepare()
	for k in 20: await get_tree().process_frame
	main.waiting_for_guest = true              # the story stays paused, looking and walking still work
	main.rig.global_position += main.lift.to_global(Vector3(0, 0, 0.05)) - Vector3(main.rig.cam.global_position.x, main.lift.global_position.y, main.rig.cam.global_position.z)
	Sfx.silence()
	_go(_top())
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): _stills(a.trim_prefix("--out="))

func _prepare() -> void: pass

func _top() -> float: return main.lift.toast_at / main.lift.length      # the last stop, eyes at 107 m

func _process(_d: float) -> void:
	if main: main.veil = 0.0      # no fade from black here

func _go(f: float) -> void:
	var l := main.lift
	var d := l.curve.sample_baked(l.length * f, true) - l.global_position
	l._place(l.global_position + d)
	l.arrived = true
	main.rig.global_position += d

func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and e.keycode >= KEY_1 and e.keycode <= KEY_4: _go(STOPS[e.keycode - KEY_1] * _top())

func _stills(out: String) -> void:
	main.rig.bot = true
	for s in [["1_front", 0.0, -0.06, 1.0], ["2_glow", 0.61, -0.04, 1.0], ["3_left", 1.57, -0.06, 1.0], ["4_right", -1.57, -0.06, 1.0], ["5_back", 3.14, -0.06, 1.0], ["6_two_thirds", 0.3, -0.06, 0.66]]:
		_go(s[3]); main.rig.yaw = s[1]; main.rig.pitch = s[2]
		for w in 12: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, s[0]])
	get_tree().quit()
