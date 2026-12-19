class_name Rig extends XROrigin3D
## The guest. Real headset through OpenXR when there is one, otherwise a desktop simulation.
## Desktop: click = capture mouse, mouse = look, WASD = walk, hold E = hands do what the scene asks, Esc = free the mouse.
signal headset_on
signal headset_off
signal webxr_ready(supported: bool)      # browser build: is there a headset to enter?
var xr := false
var web := OS.has_feature("web") or "--web" in OS.get_cmdline_user_args()     # --web = try the browser behaviour on PC
var webxr: WebXRInterface
var head := Vector3(0, 1.66, 0)     # simulated head, in origin space
var yaw := 0.0
var pitch := 0.0
var bot := false
var helping := false                # desktop E key or the on-screen button
var turn := false                   # flat screen: turning round to the river by itself, until the guest looks around
var settle := false                 # flat screen: finishing the walk to the guest's spot by itself
var guided := false                 # flat screen: the toast is running, the guest is led to the table
var outside := false                # on the square, before the walk to the lift: no hall or cabin walls yet
var lead := NAN                     # flat screen: the way the walk is heading (yaw), followed until the guest looks around
var lead_pitch := 0.0               # and how far up the guest is led to look
var act_button := false             # on-screen button held
var walk_to := Vector3.INF          # where "helping" walks to (global), INF = stay
const EYE := 1.66                   # headset: everybody's eyes are this high above the ground, seated or standing. The 360 pictures were taken from here
var up := 0.0                       # how far the floor is moved for that
var ground := 0.0                   # height of the floor the guest stands on
var _tall := PackedFloat32Array()   # the real height of the head, last 1.2 s
var _body := 0.0                    # which way the shoulders face (they follow the head slowly)
var chosen := [false, false]        # headset: that hand pinched or pulled the trigger just now
var acted := false                  # headset: trigger pulled, fingers pinched or stick pushed since the last look. The director reads and clears it
var _pulled := [false, false]
var _centre_in := 0                 # frames until the pending headset recentre
var hand_goal := {}                 # side -> [palm goal (global): a point, or a full Transform3D, curl, pointing]
var _last_step := Vector3.ZERO
@onready var cam: XRCamera3D = $Camera
@onready var hands: Array[Hand] = [$HandL, $HandR]
@onready var ctrl: Array[XRController3D] = [$CtrlL, $CtrlR]
@onready var veil: MeshInstance3D = $Camera/Veil


func _ready() -> void:
	var i := XRServer.find_interface("OpenXR")
	if i and i.is_initialized():
		xr = true
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		for a in Director.args():                             # test switches for the Quest app, see tests_quest/look.py
			if a.begins_with("--fov="): i.foveation_dynamic = a.ends_with("d"); i.foveation_level = int(a.get_slice("=", 1).left(1))
			elif a.begins_with("--msaa="): get_viewport().msaa_3d = [0, 1, 2][int(a.get_slice("=", 1)) / 2] as Viewport.MSAA
			elif a.begins_with("--size="): i.render_target_size_multiplier = float(a.get_slice("=", 1))
		i.session_focussed.connect(func(): headset_on.emit())
		i.session_visible.connect(func(): headset_off.emit())
		i.pose_recentered.connect(_system_recentre)
	set_veil(1.0)
	if web: _setup_webxr()


func _setup_webxr() -> void:
	webxr = XRServer.find_interface("WebXR")
	if webxr == null: return
	webxr.session_supported.connect(func(mode, ok): if mode == "immersive-vr": webxr_ready.emit(ok))
	webxr.session_started.connect(func(): xr = true; get_viewport().use_xr = true; headset_on.emit())
	webxr.session_ended.connect(func(): xr = false; get_viewport().use_xr = false; headset_off.emit())
	webxr.selectstart.connect(func(_id): acted = true)          # trigger or pinch
	webxr.session_failed.connect(func(m): push_warning("WebXR: " + str(m)); webxr_ready.emit(false))
	webxr.is_session_supported("immersive-vr")


## Must be called straight from a click.
func enter_webxr() -> void:
	webxr.session_mode = "immersive-vr"
	webxr.requested_reference_space_types = "local-floor, local"
	webxr.required_features = "local-floor"
	webxr.optional_features = "hand-tracking"
	if not webxr.initialize(): webxr_ready.emit(false)


## Put the guest exactly on the origin, facing forward. Only used at the start of a run.
func recentre(facing := 0.0) -> void:
	ground = global_position.y
	if xr:
		_centre_in = 8      # the first frames of a session carry no head position yet
	else:
		head = Vector3(0, 1.66, 0); yaw = facing; pitch = 0.0
		cam.transform = Transform3D(Basis(Vector3.UP, yaw), head)
	_last_step = cam.position


## The guest held the Meta button mid-run: turn them forward but keep them where they stand in the cabin.
func _system_recentre() -> void:
	var p := cam.global_position
	XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)
	global_position = Vector3(p.x, global_position.y, p.z)


func set_veil(a: float) -> void:
	veil.visible = a > 0.003
	(veil.material_override as StandardMaterial3D).albedo_color = Color(0.02, 0.012, 0.012, a)


func _unhandled_input(e: InputEvent) -> void:
	if xr or bot: return
	if web:                                # browser: drag to look, works for mouse and touch
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: _look(-e.relative * (900.0 / get_viewport().get_visible_rect().size.y))      # pulls the picture along, like a map
		return
	if e is InputEventMouseButton and e.pressed: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _look(e.relative)


func _look(d: Vector2) -> void:
	turn = false
	yaw -= d.x * 0.0022
	pitch = clampf(pitch - d.y * 0.0022, -1.5, 1.5)


func _key(k: Key) -> float: return 1.0 if Input.is_key_pressed(k) else 0.0


func tick(dt: float, lift: Lift) -> void:
	if not xr: _simulate(dt, lift)
	elif _centre_in > 0:
		_centre_in -= 1
		if _centre_in == 0:
			XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)
			up = _lift_eyes(); global_position.y = ground + up
			print("[eyes] %.2f m above the ground (really %.2f m)" % [cam.position.y + up, cam.position.y])
			_last_step = cam.position
	if xr and cam.position.y > 0.2: _tall.append(cam.position.y)
	if _tall.size() > 86: _tall.remove_at(0)
	var y := cam.global_rotation.y; var off := angle_difference(_body, y); _body += off * (1.0 - exp(-dt * 1.5)) if absf(off) < 1.0 else off - signf(off) * 1.0
	for s in 2:
		hands[s].shoulder = cam.global_position + Basis(Vector3.UP, _body) * Vector3(0.19 * (s * 2 - 1), -0.25, 0.07)
		hands[s].update(xr, ctrl[s], dt)
	if xr: _watch_controllers(); _stick_move(dt, lift)
	var d := cam.position - _last_step
	d.y = 0
	if d.length() > 0.6:
		_last_step = cam.position
		Sfx.play("step_wood" if lift.contains(cam.global_position) else "step_stone", -11, cam.global_position - Vector3(0, 1.5, 0))      # from the feet


## OpenXR calls the stick "primary", the browser "thumbstick".
func _watch_controllers() -> void:
	for s in 2:
		var on := ctrl[s].get_is_active() and (ctrl[s].get_float("trigger") > 0.6 or ctrl[s].is_button_pressed("ax_button") or ctrl[s].is_button_pressed("by_button"))      # the sticks walk and turn now, they no longer count as "do it"
		on = on or hands[s].pinched; chosen[s] = on and not _pulled[s]
		if chosen[s]: acted = true
		_pulled[s] = on


## Headset: turn and shift the world so the guest, wherever they are in their room, stands at this spot facing this way. Only behind black.
func stand_at(spot: Vector3, facing: float) -> void:
	_centre_in = 0
	var f := -cam.transform.basis.z; var b := Basis(Vector3.UP, facing - atan2(-f.x, -f.z))
	var p := b * cam.position
	global_transform = Transform3D(b, Vector3(spot.x - p.x, spot.y + _lift_eyes(), spot.z - p.z))
	up = _lift_eyes(); print("[eyes] %.2f m above the ground (really %.2f m)" % [cam.position.y + up, cam.position.y])
	ground = spot.y; _stand = spot
	_last_step = cam.position


## Headset: walk with the left stick (where the head looks, 1.1 m/s), turn in 30 degree steps with the right stick. The same walls as on the PC keep the guest in.
var _stand := Vector3.INF
var _snapped := false
const WALK := 1.1
func _stick_move(dt: float, lift: Lift) -> void:
	if _centre_in > 0 or guided: return
	var l: Vector2 = ctrl[0].get_vector2("primary") if ctrl[0].get_is_active() else Vector2.ZERO
	var r: Vector2 = ctrl[1].get_vector2("primary") if ctrl[1].get_is_active() else Vector2.ZERO
	if absf(r.x) > 0.75 and not _snapped:
		_snapped = true; var p := cam.global_position
		rotate_y(-signf(r.x) * PI / 6.0); global_position += p - cam.global_position
	elif absf(r.x) < 0.3: _snapped = false
	if l.length() < 0.18 and absf(r.y) > 0.5 and absf(r.x) < 0.5: l = Vector2(0, r.y)      # the right stick walks forward and back too (the hint shows the right controller)
	if l.length() < 0.18: return
	var dir := Basis(Vector3.UP, cam.global_rotation.y) * Vector3(l.x, 0, -l.y)
	global_position += dir.limit_length(1.0) * WALK * dt
	var g := cam.global_position; var want := g
	if outside and _stand != Vector3.INF:
		var f := Vector2(g.x - _stand.x, g.z - _stand.z).limit_length(3.0); want = Vector3(_stand.x + f.x, g.y, _stand.z + f.y)
	elif not outside:
		head = cam.position; _collide(lift); want = global_transform * Vector3(head.x, cam.position.y, head.z)
	global_position += Vector3(want.x - g.x, 0, want.z - g.z)


## How far the floor has to move so that the eyes are EYE above it. Middle value of the last second, so a nod or a bow does not count.
func _lift_eyes() -> float:
	if _tall.is_empty(): return 0.0
	var h := _tall.duplicate(); h.sort(); return EYE - h[h.size() / 2]


func tracks_hands() -> bool: return hands[0].source == "tracking" or hands[1].source == "tracking"


func _simulate(dt: float, lift: Lift) -> void:
	var facing := Basis(Vector3.UP, yaw)
	if not bot:
		var v := Vector3(_key(KEY_D) - _key(KEY_A), 0, _key(KEY_S) - _key(KEY_W))
		if guided: v = Vector3.ZERO          # the toast leads the guest to the table; a held key must not push them away from it
		head += facing * v.limit_length() * dt * 1.2
		if v != Vector3.ZERO: settle = false
		helping = act_button or Input.is_key_pressed(KEY_E)
		if (helping or settle or guided) and walk_to != Vector3.INF:
			var to := global_transform.affine_inverse() * walk_to - head
			to.y = 0
			head += to.limit_length(dt * 0.9)
			if to.length() < 0.03: settle = false
			if to.length() > 0.3 and not turn and not guided: yaw = lerp_angle(yaw, atan2(-to.x, -to.z), 1.0 - exp(-dt * 2.0))
		if not is_nan(lead):
			if turn: yaw = lerp_angle(yaw, lead, 1.0 - exp(-dt * 2.0)); pitch = lerpf(pitch, lead_pitch, 1.0 - exp(-dt * 1.1))
		elif turn or guided or (helping and not hand_goal.is_empty()):
			yaw = lerp_angle(yaw, 0.0, 1.0 - exp(-dt * 1.6))
			if absf(angle_difference(yaw, 0.0)) < 0.03: turn = false
		if guided or (helping and not hand_goal.is_empty()): pitch = lerpf(pitch, -0.24 if guided else -0.3, 1.0 - exp(-dt * 2.5))     # look at what the hands are doing
		_collide(lift)
	cam.transform = Transform3D(facing * Basis(Vector3.RIGHT, pitch), head)
	for s in 2:
		var side := -1.0 if s == 0 else 1.0
		var h := hands[s]
		var goal := Transform3D(facing * Basis(Vector3.RIGHT, -0.5), head + facing * Vector3(0.24 * side, -0.62, -0.18))
		var curl := 0.3
		var point := false
		if hand_goal.has(s):
			var g: Array = hand_goal[s]
			curl = g[1]
			point = g[2]
			if g[0] is Transform3D: goal = global_transform.affine_inverse() * (g[0] as Transform3D)
			else:
				var p: Vector3 = global_transform.affine_inverse() * (g[0] as Vector3)
				var flat := p - head
				flat.y = 0
				var b := Basis.looking_at(flat.normalized() if flat.length() > 0.05 else Vector3.FORWARD)
				goal = Transform3D(b if point else b * Basis(Vector3.FORWARD, side * 1.35), p)   # palms face each other
		var k := 1.0 - exp(-dt * 5.0)
		h.sim_frame = Transform3D(Basis(h.sim_frame.basis.get_rotation_quaternion().slerp(goal.basis.get_rotation_quaternion(), k)), h.sim_frame.origin.lerp(goal.origin, k))
		h.sim_curl = lerpf(h.sim_curl, curl, k)
		h.sim_point = point


## Desktop only: keep the simulated guest out of the cabin walls and the hall fittings.
func _collide(lift: Lift) -> void:
	if outside:                            # a few steps either way on the square
		var f := Vector2(head.x, head.z).limit_length(3.0)
		head.x = f.x; head.z = f.y
		return
	var c := lift.uw(lift.to_local(global_transform * head)); var w := lift.WALL
	var shut := lift.gate_openness < 0.5
	if lift.riding or lift.arrived or (shut and c.y < 2.0):
		c = c.clamp(w.position + Vector2(0.35, 0.35), w.end - Vector2(0.35, 0.35))
	elif c.y > 1.75 or not w.has_point(c):
		if c.y < 2.75:
			if shut or (c.y > 2.5 and absf(c.x - lift.DOOR_U) > 0.45): c.y = 2.75
			else: c.x = clampf(c.x, lift.DOOR_U - 0.45, lift.DOOR_U + 0.45)
		c.x = clampf(c.x, 1.2, 5.6); c.y = minf(c.y, 5.2)
	else: c = c.clamp(w.position + Vector2(0.35, 0.35), w.end - Vector2(0.35, 0.0))
	var back := global_transform.affine_inverse() * lift.to_global(lift.from_uw(c))
	head.x = back.x
	head.z = back.z
