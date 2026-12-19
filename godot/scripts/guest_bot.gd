class_name GuestBot extends Node
## Plays the experience without a headset, for testing.
##   -- --bot               a guest who does everything
##   -- --bot=passive       walks in, then never touches anything (tests the fallbacks)
##   -- --shots=<folder>    saves a picture in every beat
##   -- --bot=keys          presses the real desktop keys, and restarts once halfway up
##   -- --bot=menu          browser start screen: takes a picture and quits
##   -- --bot=film         the same guest with a calm camera, for videos (start Godot with --write-movie)
##   -- --twice             runs two guests in a row (tests the reset)
const SHOTS := {"aerial": [2.0, 6.0, 9.5], "terms": [3.0], "welcome": [1.5, 6.0], "look_up": [3.0, 6.8], "approach": [1.2, 5.0, 8.0, 11.0, 14.0, 16.5], "step_inside": [1.6, 6.0], "ascend": [1.1, 1.9, 5.0], "paris_unfolds": [4.0, 10.0, 16.0, 23.0], "sundown": [8.0], "toast": [1.1, 3.4], "signature": [0.15, 0.6, 1.5, 4.0, 6.0], "farewell": [3.0, 7.0]}
var director: Director
var mode := "guest"
var shots := ""
var runs := 1
var taken := {}
var worst := 0.0
var slow := 0
var frames := 0
var secs := 0.0
var max_off := 0.0             # furthest the guest drifts from the cabin floor while riding
var stats := {}
var keys := {}
var restarted := false
var _head := Vector3.ZERO
var _look := Vector2.ZERO
var _was := ""
var lost := 0                  # key presses dropped by a focus change


func _ready() -> void:
	for a in Director.args():
		if a.begins_with("--shots="): shots = a.trim_prefix("--shots=")
		if a == "--twice": runs = 2
	director.rig.bot = mode != "keys"
	director.finished.connect(_end)
	director.toast.state_changed.connect(func(s): _shot("toast_" + s))


func _process(dt: float) -> void:
	var d := director
	var r := d.rig
	var id := d.id()
	frames += 1
	secs += dt
	if frames > 120:
		worst = maxf(worst, dt)
		if dt > 1.0 / 60.0: slow += 1
	if d.lift.riding: max_off = maxf(max_off, absf(d.lift.to_local(r.global_position).y))
	if mode == "menu":
		if frames == 150:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(shots + "/menu.png")
			get_tree().quit()
		return
	if mode == "keys":
		_keys(d, id)
		return
	var yaw := 0.0
	var pitch := -0.02
	var in_spot := d.lift.from_uw(d.lift.SPOT) - d.lift.from_uw(d.START_UW) + Vector3(0, 1.66, 0)
	var goal := Vector3(0, 1.66, 0)
	match id:
		"aerial", "terms", "welcome", "look_up", "approach": yaw = r.lead if not is_nan(r.lead) else r.yaw; pitch = r.lead_pitch
		"step_inside":
			if d.met < 0: yaw = d.START_YAW
			if d.t > 2.2: goal = in_spot
		"ascend": pitch = -0.28
		"toast": pitch = -0.28 if d.toast.state in ["idle", "offered", "taken", "lowering"] else -0.22
		"paris_unfolds":
			yaw = sin(d.t * 0.45) * 1.1
			pitch = -0.12
			if mode == "film": yaw = sin(d.t * TAU / 27.0) * 1.35; pitch = -0.06
		"sundown":
			yaw = sin(d.t * 0.4) * 0.35
			pitch = -0.1
	if id not in ["aerial", "terms", "welcome", "look_up", "approach", "step_inside"]: goal = in_spot
	var k := 1.0 - exp(-dt * 3.0)
	if mode == "film":                                      # eased twice: no jerk when a new beat starts
		if d.total < 0.1 or d.id() != _was and d.id() in ["welcome", "approach"]: _head = r.head; _look = Vector2(r.yaw, r.pitch)
		_head = _head.move_toward(goal, dt * 0.75)
		_look = Vector2(lerp_angle(_look.x, yaw, 1.0 - exp(-dt * 2.2)), lerpf(_look.y, pitch, 1.0 - exp(-dt * 2.2)))
		_was = d.id()
		goal = r.head.lerp(_head, k); yaw = _look.x; pitch = _look.y
		r.head = goal
	else: r.head = r.head.move_toward(goal, dt * 0.8)
	r.yaw = lerp_angle(r.yaw, yaw, k)
	r.pitch = lerpf(r.pitch, pitch, k)
	r.hand_goal = d.hand_goals() if id in d.HOLDS or (mode in ["guest", "film"] and d.t > 1.2) else {}
	d.toast.eager = mode in ["guest", "film"]
	if SHOTS.has(id):
		for n in SHOTS[id].size():
			var key := "%s_%d" % [id, n]
			if d.t > SHOTS[id][n] and not taken.has(key): _shot(key)


func _keys(d: Director, id: String) -> void:
	_hold(KEY_W, true)                                     # leans on W the whole time: walls must stop the guest
	_hold(KEY_E, id in ["ascend", "toast"] and d.t > 1.0)
	if id == "paris_unfolds" and d.t > 6.0 and not restarted:
		restarted = true
		_hold(KEY_R, true)
		print("[bot] pressed R at height %.1f" % d.lift.global_position.y)
	elif restarted: _hold(KEY_R, false)
	var c := d.lift.uw(d.lift.to_local(d.rig.cam.global_position))
	if not d.rig.outside and d.lift.gate_openness < 0.1 and id in ["welcome", "look_up"] and c.y < 2.7: push_error("guest walked through the closed gate")
	if d.lift.riding and not d.lift.contains(d.rig.cam.global_position): push_error("guest left the moving cabin")


func _hold(k: Key, down: bool) -> void:
	if keys.get(k, false) == down:
		if down and not Input.is_key_pressed(k): lost += 1      # another window took the focus: Godot lets go of every key
		else: return
	keys[k] = down
	var e := InputEventKey.new()
	e.keycode = k; e.physical_keycode = k; e.pressed = down
	Input.parse_input_event(e)


func _shot(n: String) -> void:
	if taken.has(n): return
	taken[n] = true
	stats[n] = [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
	if shots == "": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [shots, taken.size(), n])


func _end() -> void:
	var l := director.lift
	print("[bot] mode=%s total=%.2f s  cabin height=%.2f m  settled=%s  floor drift=%.4f m" % [mode, director.total, l.global_position.y, l.arrived, max_off])
	if mode == "keys": print("[bot] keys pressed again after losing focus: %d" % lost)
	print("[bot] avg %.0f fps, worst frame %.1f ms, frames over 16.7 ms: %d of %d" % [frames / secs, worst * 1000.0, slow, frames])
	for k in stats: print("[bot]   %-18s draws %4d  tris %8d" % [k, stats[k][0], stats[k][1]])
	runs -= 1
	await get_tree().create_timer(0.5).timeout
	if runs > 0:
		print("[bot] ---- next guest ----")
		director.restart()
	else:
		get_tree().quit()
