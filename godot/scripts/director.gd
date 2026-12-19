class_name Director extends Node3D
## Runs the storyboard from data/timeline.json.  Host keys: N = skip this beat, R = restart for the next guest.
signal beat_started(id: String)
signal finished
const START_UW := Vector2(3.25, 3.4)       # where the guest starts, in cabin measures: in the hall, 1.3 m from the doors
const SQUARE := Vector3(7, 0, 90)          # storyboard 03: before the tower, sunset through the arch
const SQUARE_YAW := 0.075
const ARRIVE_YAW := -1.50                  # storyboard 04: towards the lift's leg
const LOOKS := {"aerial": [3.4, 0.5], "welcome": [1.7, 0.80], "approach": [1.0, 0.80], "ride": [0.0, 1.0]}      # [gold light on the tower, brightness of the sky]
## The walk to the lift: from the paving under the tower, through the stone entrance, round the lift pit to the doors (the last point is start_spot()).
const WAY := [Vector3(25, 0, -47.6), Vector3(33, 0, -49.2), Vector3(39.5, 0, -50.7), Vector3(43.4, 0, -51.7), Vector3(46.9, 0.05, -54.0), Vector3(51, 0.05, -54.6), Vector3(54.4, 0.05, -53.2), Vector3(55.0, 0.05, -51.2)]
const START_YAW := 1.5708                 # facing the doors
const LIFT_YAW := -0.6                    # in the lift: about 35 degrees right of the Trocadero, the Palais is found by turning (18 Dec)
const HOLDS := ["toast", "signature", "farewell"]      # the guest keeps the glass from the toast to the goodbye
const HELP_AFTER := 7.0                    # flat screen: seconds before the toast starts without E
const PROMPT_FAR := 1.25                   # words float this far from the guest and drift round to where they look
const BRAND := "res://assets/brand_signature_PLACEHOLDER.png"       # left out of the public web build
const BRAND_NEUTRAL := "res://assets/brand_neutral.png"
@onready var rig: Rig = $Rig
@onready var lift: Lift = $Lift
@onready var toast: Toast = $Lift/Toast
@onready var prompt: Label3D = $Lift/Prompt
@onready var brand: MeshInstance3D = $Lift/Brand
var cfg: Dictionary
var beats: Array
var i := 0
var t := 0.0                               # seconds in this beat
var total := 0.0
var fired := {}
var met := -1.0                            # when the guest did what the beat waits for
var nudges := 0
var assisted := false
var inside_for := 0.0
var done := false
var way := Curve3D.new()
var opening := Opening.new()
var burst := Burst.new()
var backdrop := Backdrop.new()
var life: Life
var gold := 0.0:
	set(v): gold = v; RenderingServer.global_shader_parameter_set("tower_gold", v)
var sky := 1.0:
	set(v): sky = v; RenderingServer.global_shader_parameter_set("sky_light", v)
var _veil_tw: Tween
var walked := -1.0                         # seconds into the walk, -1 = not walking
var _steps := 0.0
const COME_IN := 7.0                       # headset: seconds at the doors before the guest is taken inside without walking
const COME_IN_WALKING := 22.0              # ... when they have started to walk themselves
var _door_from := Vector3.ZERO
var _coming_in := false
var toasting := false                      # flat screen: the toast runs by itself once E was pressed (or nobody did anything for a while)
var glow := 0.0:                           # gold light from the left, ruby from the right
	set(v):
		glow = v
		RenderingServer.global_shader_parameter_set("toast_glow", v)
var warming := 14                          # first frames: draw everything once so nothing freezes later
var waiting_for_guest := false             # headset: until it is put on. Browser: until "Begin"
var menu: WebMenu                          # browser only
var lobby: XrMenu                          # headset: Start and Exit, before and after every evening
var veil := 1.0
var _prompt_yaw := 0.0
var _prompt_turning := false
var _prompt_text := ""
var _tws: Array[Tween] = []
var _prompt_tw: Tween


func _ready() -> void:
	for f in (["sky_dusk_small.hdr", "sky_dusk.hdr"] if small() else ["sky_dusk.hdr"]):        # the slim download for headsets has only the small one
		if ResourceLoader.exists("res://assets/world/" + f): load("res://assets/materials/M_sky.tres").set_shader_parameter("pano", load("res://assets/world/" + f)); break
	if small(): Engine.physics_ticks_per_second = 20
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/timeline.json"))
	_style_prompt()
	beats = cfg.beats
	add_child(opening)
	backdrop.d = self; add_child(backdrop)
	var pts := WAY.duplicate(); pts.append(start_spot())
	for k in pts.size():
		var tan: Vector3 = (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]) / 6.0
		way.add_point(pts[k], -tan, tan)
	lift.moved.connect(func(d): rig.global_position += d)     # the guest rides with the floor
	lift.pressed.connect(_on_pressed)
	lift.feel.buzz.connect(func(s, sec): if rig.xr: for c in rig.ctrl: if c.get_is_active(): c.trigger_haptic_pulse("haptic", 0.0, s, sec, 0.0))
	lift.settled.connect(func(): backdrop.settle_at("top", 2.5))
	toast.state_changed.connect(_on_toast)
	(brand.material_override as StandardMaterial3D).albedo_texture = load(BRAND if ResourceLoader.exists(BRAND) else BRAND_NEUTRAL)
	lift.add_child(burst); burst.build()
	waiting_for_guest = rig.xr or rig.web
	rig.headset_on.connect(_on_headset_on)
	rig.headset_off.connect(_on_headset_off)
	if rig.web: _setup_menu()
	lobby = XrMenu.new(); lobby.rig = rig; add_child(lobby)
	lobby.start.connect(_start_evening)
	lobby.leave.connect(_leave)
	finished.connect(_back_to_lobby)
	for a in args():
		if a.begins_with("--bot"):
			if not "--menu" in args(): waiting_for_guest = false; if menu: menu.show_start(false)
			var b := GuestBot.new()
			b.mode = a.get_slice("=", 1) if "=" in a else "guest"
			b.director = self
			add_child(b)
	if "--look" in args() and rig.xr: var fl := FakeLook.new(); fl.d = self; add_child(fl)
	RenderingServer.global_shader_parameter_set("new_look", 0.0 if "--nolife" in args() else 1.0)      # --nolife: the evening as it was before 18 Dec, for comparing
	if not "--nolife" in args(): life = Life.new(); life.d = self; life.name = "Life"; add_child(life)      # cars, people, boats, birds, lit windows, fountain, the other lift, the sparkle
	if "probe" in args(): var pr := Probe.new(); pr.d = self; add_child(pr)
	restart()


## Test switches: command line on PC, "?--bot&--twice" in the browser address.
static var _test := PackedStringArray()
static var _test_read := false
static func args() -> PackedStringArray:
	if OS.has_feature("android") and OS.is_debug_build():      # an installed app gets no launch words: tests_quest/look.py leaves them in a file
		if not _test_read: _test_read = true; _test = FileAccess.get_file_as_string("user://test_args.txt").strip_edges().split(" ", false) if FileAccess.file_exists("user://test_args.txt") else PackedStringArray()
		return _test
	if not OS.has_feature("web"): return OS.get_cmdline_user_args()
	return str(JavaScriptBridge.eval("location.search.slice(1)", true)).split("&", false)


## A headset or phone: lighter city and trees. The Quest browser calls itself "X11; Linux x86_64; Quest 3", NOT Android, so asking Godot for "web_android" is not enough.
static var _small := -1
static func small() -> bool:
	if _small < 0:
		var s := "--headset" in args() or OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
		if OS.has_feature("web"): s = bool(JavaScriptBridge.eval("!!window.__light", true))      # decided in scripts/web_head.js, which also picks the matching download
		_small = int(s)
	return _small == 1


const NEAR_FIRST := ["cabin", "tower_baked", "tower_pbr", "centre_ground", "centre_props", "centre_tree", "city_dots"]      # drawn in this order: what the walls cover is never worked out
## The cheaper version of a surface, where there is one and the device needs it (shaders/*_light.gdshader).
static func lighter(m: Material) -> Material:
	if small() and m is ShaderMaterial and not "--fullshade" in args():
		var l := (m as ShaderMaterial).shader.resource_path.replace(".gdshader", "_light.gdshader")
		if not l.contains("_light_light") and ResourceLoader.exists(l): m.shader = load(l)
		for k in NEAR_FIRST.size(): if not l.contains("glass") and not l.contains("clear") and l.contains(NEAR_FIRST[k]): m.render_priority = k * 10 - 40
	return m


func _setup_menu() -> void:
	menu = WebMenu.new()
	add_child(menu)
	menu.begin.connect(_begin)
	menu.enter_vr.connect(rig.enter_webxr)
	rig.webxr_ready.connect(func(ok): menu.headset = ok; menu.vr.visible = ok and not menu.busy)
	$City.trouble.connect(menu.trouble); menu.again.connect(func(): $City.again.emit())
	finished.connect(func(): if not rig.xr: get_tree().create_timer(6.0).timeout.connect(func(): if done: restart(); waiting_for_guest = true; menu.show_start(true)))


func _on_headset_on() -> void:
	if not waiting_for_guest: return
	if lobby.open: lobby.place(); return
	if rig.web: await _warm_up_vr(); _begin(); return      # they have just pressed "Enter VR"
	if "--auto" in args() or "--jump" in args(): _begin(); return
	_open_lobby()


## Paris from the air behind the menu; the story waits in its first scene until somebody presses Start.
func _open_lobby() -> void:
	waiting_for_guest = true
	while warming > 0: await get_tree().process_frame
	restart(); lobby.show_up()
	_fade(0.0, 1.5)


func _start_evening() -> void:
	await _curtain()
	_begin()


func _leave() -> void:
	await _curtain()
	if rig.web: rig.webxr.uninitialize()
	else: get_tree().quit()


func _curtain() -> void:
	_fade(1.0, 0.6)
	await get_tree().create_timer(0.65).timeout


## The goodbye stays for a moment, then black, then the menu for the next guest.
func _back_to_lobby() -> void:
	if not rig.xr or "--auto" in args() or "--jump" in args(): return
	await get_tree().create_timer(3.0).timeout
	if not done: return
	await _curtain()
	if done: _open_lobby()


## Browser headset: every surface is prepared a second time, now for two eyes. Done behind black, a little per picture, so the view never hangs in the middle of the evening.
func _warm_up_vr() -> void:
	set_process(false); _fade(1.0, 0.0); backdrop.show_at("")
	var world: Array[Node3D] = []
	for top in [$City, $Centre, $Tower, $Lift]:
		for n in top.find_children("*", "GeometryInstance3D", true, false): if n.visible: world.append(n)
	var margins := {}
	for n in world: n.hide(); margins[n] = n.extra_cull_margin; n.extra_cull_margin = 16000.0      # draw it even when it is behind the guest
	$City.hide()
	opening.show_title(0.0); opening.show_terms(0.0)
	prompt.text = "One moment..."; _prompt_alpha(1.0)
	var seen := {}
	for n in [prompt] + world:
		n.show()
		var k: String = str(n.material_override) if n.material_override else (str(n.get_surface_override_material(0)) if n is MeshInstance3D and n.mesh and n.get_surface_override_material_count() > 0 else n.get_class())
		if seen.has(k): continue
		seen[k] = true
		_float_prompt(0.014)
		await get_tree().process_frame
	$City.show(); toast.visible = true; burst.warm(true); _brand_alpha(0.02); brand.extra_cull_margin = 16000.0
	for k in 6: _float_prompt(0.014); await get_tree().process_frame
	toast.visible = false; burst.warm(false); _prompt_alpha(0.0); _brand_alpha(0.0)
	for n in backdrop.views:               # every picture once, so none has to be sent to the graphics chip later
		backdrop.show_at(n)
		for k in 2: await get_tree().process_frame
	for n in margins: n.extra_cull_margin = margins[n]
	set_process(true)


func _begin() -> void:
	waiting_for_guest = false
	if menu: menu.show_start(false)
	restart()


func _on_headset_off() -> void:
	if rig.web: JavaScriptBridge.eval("location.reload()")      # left VR: a fresh page is the only clean way back to the flat screen
	elif done and not lobby.open: waiting_for_guest = true


func _tween() -> Tween:
	var tw := create_tween()
	_tws.append(tw)
	return tw


func restart() -> void:
	if life: life.sparkle = 0.0
	for tw in _tws: tw.kill()
	_tws.clear()
	if _prompt_tw: _prompt_tw.kill()
	Sfx.silence()
	lift.reset()
	toast.reset()
	burst.stop()
	_prompt_text = ""
	_prompt_alpha(0.0)
	_brand_alpha(0.0)
	glow = 0.0
	rig.hand_goal.clear()
	rig.turn = false
	rig.settle = false
	walked = -1.0; _steps = 0.0
	opening.show_title(0.0); opening.show_terms(0.0)
	rig.outside = true
	rig.set_veil(1.0)
	total = 0.0; done = false; inside_for = 0.0
	_go(0)


## Puts the guest somewhere, behind black. up = how far up a flat screen looks at first.
func _stand(at: Vector3, yaw: float, up := 0.0) -> void:
	_fade(1.0, 0.0)
	rig.global_transform = Transform3D(Basis(Vector3.UP, yaw) if rig.xr else Basis(), at)
	rig.recentre(yaw)
	rig.pitch = up; rig.lead = yaw; rig.lead_pitch = up; rig.turn = not rig.xr and not rig.bot
	_prompt_yaw = yaw


func _look(n: String) -> void: gold = LOOKS[n][0]; sky = LOOKS[n][1]


## The scene belonging to each beat of the opening. Also right after a skip (N) or a restart (R).
func _enter(n: String) -> void:
	var air := n in ["aerial", "terms"]
	opening.set_air(air); $City.set_air(air)
	if n != "terms": backdrop.show_at(n if n in ["aerial", "welcome", "approach"] else "welcome" if n == "look_up" else "top" if lift.arrived else "")
	if air and opening.cloud: $City.hide()      # this shot has its own dots
	if not rig.xr: rig.cam.fov = Opening.FOV if air else 75.0
	RenderingServer.global_shader_parameter_set("sky_turn", deg_to_rad(Opening.SUN_TURN) if air else 0.0)
	match n:
		"aerial": _look("aerial"); _stand(Opening.feet(0.0, rig.xr), Opening.yaw(), Opening.PITCH)
		"terms": _fade(1.0, 0.0); opening.show_title(0.0)
		"welcome": opening.show_terms(0.0); _look("welcome"); _stand(SQUARE, SQUARE_YAW, 0.16)
		"approach": _look("approach"); _stand(WAY[0], ARRIVE_YAW, 0.04)


func _glide() -> void:
	if id() == "aerial":
		var k := clampf(t / (float(beats[i].dur) + 0.5), 0.0, 1.0)
		rig.global_position = Opening.feet(k * (1.4 - 0.4 * k), rig.xr) + Vector3(0, rig.up if rig.xr else 0.0, 0)      # slows down gently
	opening.follow(rig.global_position + Vector3(0, 1.66 - (rig.up if rig.xr else 0.0), 0))


func _fade(to: float, time: float) -> void:
	if _veil_tw: _veil_tw.kill()
	if time <= 0.0: veil = to; rig.set_veil(to); return
	_veil_tw = _tween(); _veil_tw.tween_property(self, "veil", to, time)


## The walk to the lift. Flat screen: one smooth glide, the guest may look around. Headset: never glides; sees the lift waiting, then fades to black and stands at the doors.
func _set_off() -> void:
	_fade(0.0, 0.9)
	if not rig.xr: walked = 0.0; return
	var tw := _tween()
	tw.tween_interval(4.5)
	tw.tween_property(self, "veil", 1.0, 0.6)
	tw.tween_callback(_at_doors)
	tw.tween_property(self, "veil", 0.0, 0.9)
	tw.tween_callback(func(): if not done: t = float(beats[i].dur))


func _at_doors() -> void:
	backdrop.show_at(""); opening.drop_cloud()
	walked = -1.0; rig.lead_pitch = 0.0; _look("ride"); _fade(0.0, 0.5)
	if lift.gate_openness < 0.05: lift.move_gate(true)
	rig.outside = false; rig.lead = NAN; rig.turn = false
	if rig.xr: rig.stand_at(start_spot(), START_YAW); _door_from = rig.cam.global_position
	else: rig.global_position = start_spot(); rig.head.x = 0.0; rig.head.z = 0.0
	_prompt_yaw = START_YAW


func _walk(dt: float) -> void:
	walked += dt
	var time := float(beats[i].dur) - 1.0
	var u := clampf(walked / time, 0.0, 1.0); var e := 0.16                  # soft start and stop, steady in between
	var f := (u * u / (2.0 * e) if u < e else (u - e * 0.5 if u < 1.0 - e else 1.0 - e - (1.0 - u) * (1.0 - u) / (2.0 * e))) / (1.0 - e)
	var far := way.get_baked_length()
	rig.global_position = way.sample_baked(far * f, true)
	rig.head.x = lerpf(rig.head.x, 0.0, 1.0 - exp(-dt * 1.5)); rig.head.z = lerpf(rig.head.z, 0.0, 1.0 - exp(-dt * 1.5))
	rig.lead = way_yaw(far * f)
	var in_hall := smoothstep(0.45, 0.85, f)                                # the ride has its own, plainer light: change over where the stone hides it
	gold = lerpf(LOOKS.approach[0], LOOKS.ride[0], in_hall); sky = lerpf(LOOKS.approach[1], LOOKS.ride[1], in_hall)
	if far * f > _steps + 0.8 and u < 0.98: _steps = far * f; Sfx.play("step_stone", -11, rig.cam.global_position - Vector3(0, 1.5, 0))


## Where to look while walking: a few steps ahead, at the end at the doors.
func way_yaw(s: float) -> float:
	var far := way.get_baked_length()
	var d := way.sample_baked(minf(s + 4.5, far), true) - way.sample_baked(s, true)
	var y := atan2(-d.x, -d.z) if Vector2(d.x, d.z).length() > 0.3 else START_YAW
	var c := lift.global_position - way.sample_baked(s, true)
	y = lerp_angle(y, atan2(-c.x, -c.z), 0.5 * smoothstep(far * 0.52, far * 0.64, s))       # inside the hall the lit cabin draws the eye
	return lerp_angle(y, START_YAW, smoothstep(far - 6.0, far - 1.5, s))


func start_spot() -> Vector3: return lift.to_global(lift.from_uw(START_UW))


func _go(n: int) -> void:
	if n > 0 and i < beats.size() and beats[i].id == "approach": _at_doors()
	if n < beats.size(): _enter(beats[n].id)
	_coming_in = false; rig.acted = false
	i = n; t = 0.0; fired = {}; met = -1.0; nudges = 0; assisted = false; toasting = false; rig.guided = false
	if i >= beats.size():
		done = true
		_note("complete")
		finished.emit()
		return
	_note(beats[i].id)
	beat_started.emit(beats[i].id)


func _note(s: String) -> void: Sfx.cue("beat", s.strip_edges()); print("[beat] %7.2f  %s" % [total, s])


func id() -> String: return beats[i].id if i < beats.size() else "complete"


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo: return
	if e.keycode == KEY_R: restart()
	elif e.keycode == KEY_N and not done: _skip()


func _skip() -> void:
	match id():
		"step_inside":
			if met < 0:
				var c := rig.cam.global_position
				rig.global_position += lift.global_position - Vector3(c.x, lift.global_position.y, c.z)
		"ascend": lift.press()
		"toast": toast.assist()
		_: t = float(beats[i].dur)


## Test switch --jump (Quest app): straight to the lift ride, looking level at the river however the headset lies.
func _jump() -> void:
	if id() == "aerial" and t > 0.5:
		_at_doors(); lift.move_gate(false)
		for k in beats.size(): if beats[k].id == "ascend": _go(k); break
		for tw in _tws: tw.kill()
		_fade(0.0, 0.0); rig._centre_in = 0
		rig.global_basis = Basis(Vector3.RIGHT, -0.12) * rig.cam.transform.basis.inverse()
		rig.global_position = lift.global_position + Vector3(0, 1.62, 0) - rig.global_basis * rig.cam.position
		print("[test] at the button, msaa %d" % get_viewport().msaa_3d)
	elif id() == "ascend" and met < 0.0 and t > 2.0 and lift.button_live: lift.press(); print("[test] ride")
	for a in args(): if a.begins_with("--sweep=") and lift.riding: _sweep(a.get_slice("=", 1))


## Test switch --sweep=all or fov: holds the lift at two heights and changes one thing every 4 s, so the headset's own log shows what each part costs.
var _sweep_t := 0.0
var _sweep_n := -1
func _sweep(what: String) -> void:
	var s := ["base", "no City", "no Centre", "no Tower", "no Lift", "nothing", "msaa 2", "msaa 0", "size 0.8", "old shader", "base"] if what == "all" else ["base", "fov 1", "fov 3", "fov 3 msaa 2", "fov 3 msaa 0", "fov 3 no City", "fov 3 no Tower", "fov 3 no Centre", "fov 3 no Lift"]
	_sweep_t += get_process_delta_time()
	var n := int(_sweep_t / 4.0)
	lift._t = lift._time * (0.28 if n < s.size() else 0.80); lift._from = minf(lift._from, lift.at)
	for p in ["City", "Centre", "Tower", "Lift"]: get_node(p).visible = not (s[n % s.size()].contains("no " + p) or s[n % s.size()] == "nothing")
	if n == _sweep_n: return
	_sweep_n = n
	if n >= s.size() * 2: print("[sweep] end"); get_tree().quit(); return
	var l: String = s[n % s.size()]; var x := XRServer.primary_interface
	$City.mat.shader = load("res://shaders/city_dots%s.gdshader" % ("" if l == "old shader" else "_ride"))
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if l.contains("msaa 0") else Viewport.MSAA_2X if l.contains("msaa 2") else Viewport.MSAA_4X
	x.foveation_dynamic = false; x.foveation_level = 3 if l.contains("fov 3") else 1 if l.contains("fov 1") else 0
	x.render_target_size_multiplier = 0.8 if l == "size 0.8" else 1.0
	print("[sweep] %s @ %.0f m" % [l, lift.global_position.y])


func _process(dt: float) -> void:
	if warming > 0:
		_warm_up()
		return
	dt = minf(dt, 0.05)
	lift.tick(dt)
	rig.tick(dt, lift)
	toast.tick(dt, rig.hands, rig.cam.global_position, rig.xr)
	_show_hands()
	if not rig.xr and not rig.bot: 
		if id() == "toast" and (rig.helping or t > HELP_AFTER): toasting = true
		rig.guided = toasting and toast.state not in ["idle", "toasted"]
		toast.eager = toasting
		rig.hand_goal = hand_goals() if rig.helping or id() in HOLDS else {}
		rig.walk_to = lift.global_position if rig.guided or rig.settle or (id() == "step_inside" and met < 0) else Vector3.INF
	if rig.outside: _glide()
	_wall_veil()
	_float_prompt(dt)
	if menu: _update_menu()
	if rig.xr or "--lobby" in args(): lobby.tick(dt)
	if waiting_for_guest or done: return
	if walked >= 0.0: _walk(dt)
	total += dt; Sfx.now = total
	t += dt
	if "--jump" in args() and rig.xr:
		_jump()
		if _sweep_n >= 0: return
	var b: Dictionary = beats[i]
	for k in b.events.size():
		if not fired.has(k) and t >= float(b.events[k].at):
			fired[k] = true
			_do(b.events[k])
	_watch(dt)
	if rig.xr: _stand_still()
	if not b.has("gate"):
		if t >= float(b.dur): _go(i + 1)
	elif met >= 0:
		if t >= maxf(float(b.dur), met + float(b.after)): _go(i + 1)
	else:
		if b.nudge > 0 and t > float(b.nudge) * (nudges + 1):
			nudges += 1
			_nudge()
		if b.assist > 0 and t > float(b.assist) and not assisted: _assist()


func _warm_up() -> void:
	if warming == 5 and not $City.started: return      # browser: the rough city is still on its way
	if warming == 13: backdrop.show_at(""); Sfx.unpack_all()
	warming -= 1
	var on := warming > 0
	if menu:                               # first show "Preparing", then load the heavy world behind it
		menu.preparing(on)
		for n in [$City, $Tower, $Lift]: n.visible = warming < 11
	if not on: _enter(id())      # after the line above: this hides the rough city again where a picture stands in for it
	toast.visible = on
	burst.warm(on)
	_brand_alpha(0.02 if on else 0.0)
	prompt.text = "."
	_prompt_alpha(0.02 if on else 0.0)
	for h in rig.hands + [toast.her]:
		h.wanted = on; h.there = 1.0 if on else 0.0
		h.update(false, null)


func _update_menu() -> void:
	menu.visible = not rig.xr
	menu.show_act(id() if met < 0 and not waiting_for_guest and not done and not rig.bot and t > 0.8 else "")
	rig.act_button = menu.holding
	if waiting_for_guest: rig.set_veil(0.0)    # the tower shows behind the start screen


## Guest leans through the cabin wall while in the air: dim the view instead of showing the void.
func _wall_veil() -> void:
	var a := veil
	if lift.riding or lift.arrived:
		var c := lift.uw(lift.to_local(rig.cam.global_position)); var w := lift.WALL
		var side := absf(c.y) - 2.0
		if c.y * lift.side > 0.0 and lift.gate_openness > 0.5 and absf(c.x - lift.DOOR_U) < 0.7: side = 0.0      # open doorway
		a = maxf(a, clampf(maxf(side, maxf(w.position.x + 0.1 - c.x, c.x - w.end.x + 0.1)) / 0.15, 0.0, 0.85))
	rig.set_veil(a)


func _watch(dt: float) -> void:
	match id():
		"step_inside":
			var c := lift.uw(lift.to_local(rig.cam.global_position))
			inside_for = inside_for + dt if lift.WALL.has_point(c) and c.y < 1.55 else 0.0
			if met < 0 and inside_for > 0.5:
				_show("")
				lift.move_gate(false)
				rig.turn = not rig.xr and not rig.bot          # flat screen: walk on to the spot and look round to the river
				rig.settle = rig.turn
				_meet()
		"ascend":
			var tips := []
			for h in rig.hands: if h.active: tips.append(h.tip())
			if lift.contains(rig.cam.global_position): lift.check_press(tips)


## Headset: the whole evening works on one spot, most rooms are too small to walk into the cabin. Walking in and pressing with a finger still work.
func _stand_still() -> void:
	var act := rig.acted and t > 0.8; rig.acted = false
	if id() == "step_inside" and met < 0 and not _coming_in and inside_for == 0.0:
		var far := rig.cam.global_position - _door_from; far.y = 0.0
		if act or t > (COME_IN_WALKING if far.length() > 0.7 else COME_IN): _come_in()
	elif id() == "ascend" and act and lift.contains(rig.cam.global_position): lift.press()


## Short black, then in the middle of the cabin, facing the river and the button.
func _come_in() -> void:
	_coming_in = true
	_note("  guest: taken inside")
	var tw := _tween()
	tw.tween_property(self, "veil", 1.0, 0.35)
	tw.tween_callback(func(): rig.stand_at(lift.global_position, LIFT_YAW); _prompt_yaw = LIFT_YAW)
	tw.tween_interval(0.15)
	tw.tween_property(self, "veil", 0.0, 0.6)


## What to do, in the words of what the guest has in their hands.
func _words(e: Dictionary) -> String:
	if rig.xr and e.has("xr"): return str(e.xr) % ("pinch your fingers" if rig.tracks_hands() else "pull the trigger")
	return e.arg + ("\n" + e.key if e.has("key") and not (rig.xr or rig.web or rig.bot) else "")


func _assist() -> void:
	if id() == "ascend":
		if not lift.contains(rig.cam.global_position): return     # never leave without the guest
		assisted = true
		_note("  assist: ascend")
		lift.press()
	else:
		assisted = true
		_note("  assist: toast")
		toast.assist()


func _meet() -> void:
	if done: return
	met = t
	_note("  guest: " + str(beats[i].gate))


func _on_pressed() -> void:
	_show("")
	_meet()
	var rest_of_beat := maxf(float(beats[i].after), float(beats[i].dur) - t)
	lift.ride(rest_of_beat + float(beats[i + 1].dur) + float(cfg.ride_settle), lift.toast_at)


func _on_toast(s: String) -> void:
	_note("  glasses " + s)
	match s:
		"taken":
			_show("Raise your glass.")
			Sfx.say("vo_07a")
		"raised": _show("")
		"toasted":
			_show("")
			_meet()
			Sfx.play("cheers", -1.0, (toast.bowl(0) + toast.bowl(1)) * 0.5)      # where the glasses meet
			Sfx.bed("bed_end", 0.15, 0.5)
			Sfx.say("vo_07b")
			var tw := _tween()
			tw.tween_property(self, "glow", 0.9, 0.8)      # no flare: the liquid does the work
			tw.tween_property(self, "glow", 0.5, 4.0)
			burst.start(toast.bowl(0), toast.bowl(1))
			for g in toast.glasses: g.spill()
			Sfx.play("burst", -9.0, (toast.bowl(0) + toast.bowl(1)) * 0.5)
			if life: life.start_sparkle()      # the tower starts to sparkle as the glasses meet


func _nudge() -> void:
	if _prompt_text == "": return
	var tw := _tween()
	tw.tween_property(prompt, "scale", Vector3.ONE * 1.18, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(prompt, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_SINE)
	match id():
		"step_inside": Sfx.say("vo_03")
		"ascend": Sfx.say("vo_04")


func _show(s: String) -> void:
	Sfx.cue("text", s.replace("\n", " "))
	_prompt_text = s
	if _prompt_tw: _prompt_tw.kill()
	_prompt_tw = create_tween()
	_prompt_tw.tween_method(_prompt_alpha, prompt.modulate.a, 0.0, 0.3)
	if s == "": return
	_prompt_tw.tween_callback(func():
		var lines := s.split("\n"); var main := lines[0].strip_edges().trim_suffix(".").trim_suffix(",")
		var rest := "\n".join(lines.slice(1)).strip_edges()
		prompt.text = main; if _hint: _hint.text = rest
		var want := ""
		if (rig.xr and not rig.tracks_hands() and (rig.ctrl[0].get_is_active() or rig.ctrl[1].get_is_active())) or "--hints" in args():      # --hints: show them on the PC too, to look at
			if id() == "step_inside": want = "stick"
			elif "trigger" in s: want = "trigger"
		_hint_on = want != "" and "--hints" in args()      # off in the headset: the video in a SubViewport glitched on the Quest (18 Dec); --hints shows it for testing
		if _hint_on and _clip.stream == null or (_hint_on and not _clip.stream.resource_path.ends_with(want + ".ogv")): _clip.stop(); _clip.stream = load("res://assets/hints/%s.ogv" % want)
		_prompt_yaw = rig.cam.global_rotation.y)
	_prompt_tw.tween_method(_prompt_alpha, 0.0, 1.0, 0.6)


func _float_prompt(dt: float) -> void:
	if not prompt.visible: return
	var y := rig.cam.global_rotation.y
	var off := absf(angle_difference(_prompt_yaw, y))
	if off > 0.75: _prompt_turning = true
	elif off < 0.1: _prompt_turning = false
	if _prompt_turning: _prompt_yaw = lerp_angle(_prompt_yaw, y, 1.0 - exp(-dt * 2.5))
	var c := rig.cam.global_position
	prompt.global_transform = Transform3D(Basis(Vector3.UP, _prompt_yaw).scaled(prompt.scale), Vector3(c.x, lift.global_position.y + 1.74, c.z) + Basis(Vector3.UP, _prompt_yaw) * Vector3(0, 0, -PROMPT_FAR))


func _prompt_alpha(a: float) -> void:
	prompt.modulate.a = a
	prompt.outline_modulate.a = a * 0.45
	prompt.visible = a > 0.01
	if _hint: _hint.modulate.a = a * 0.78; _hint.outline_modulate.a = a * 0.3
	if _plate: (_plate.material_override as ShaderMaterial).set_shader_parameter("a", a)
	if _hint_vid:
		var on := _hint_on and a > 0.01; _hint_vid.visible = on
		(_hint_vid.material_override as StandardMaterial3D).albedo_color = Color(a, a, a, 1)
		if on and not _clip.is_playing(): _clip.play()
		elif not on and _clip.is_playing(): _clip.stop()


## The words: one short line in wide-spaced capitals, and below it, smaller and quieter, the alternative or the rest ("or pull the trigger").
## A soft shadow behind instead of a hard outline, so they read over a bright sunset and still look printed, not stamped.
var _hint: Label3D
var _plate: MeshInstance3D
var _clip: VideoStreamPlayer
var _hint_vid: MeshInstance3D
var _hint_on := false
func _style_prompt() -> void:
	var f := FontVariation.new(); f.base_font = prompt.font; f.spacing_glyph = 5
	prompt.font = f; prompt.font_size = 66; prompt.outline_size = 14; prompt.uppercase = true; prompt.modulate = Color(1.0, 0.96, 0.89); prompt.outline_modulate = Color(0.08, 0.03, 0.02, 0.45)
	prompt.pixel_size = 0.00105; prompt.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	_hint = Label3D.new(); _hint.font = prompt.font.base_font; _hint.font_size = 46; _hint.pixel_size = 0.00105; _hint.no_depth_test = true; _hint.render_priority = 20; _hint.outline_render_priority = 19
	_hint.outline_size = 8; _hint.modulate = Color(1.0, 0.93, 0.84); _hint.outline_modulate = Color(0.08, 0.03, 0.02, 0.3); _hint.position = Vector3(0, -0.085, 0); _hint.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	prompt.add_child(_hint)
	var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;\nuniform float a = 0.0;\nvoid fragment() { vec2 q = (UV - 0.5) * vec2(2.0, 2.0); float r = length(q * vec2(1.0, 1.0)); ALBEDO = vec3(0.03, 0.015, 0.01); ALPHA = a * 0.42 * pow(max(1.0 - r, 0.0), 1.6); }"
	var m := ShaderMaterial.new(); m.shader = sh; m.render_priority = 18
	_plate = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.15, 0.34); _plate.mesh = q; _plate.material_override = m; _plate.position = Vector3(0, -0.04, -0.01)
	prompt.add_child(_plate)
	# the controller hint under the words: a small looping line drawing (assets/hints, scripts/controller_hint.py), shown only to guests holding controllers
	var vp := SubViewport.new(); vp.size = Vector2i(384, 384); vp.transparent_bg = false; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_clip = VideoStreamPlayer.new(); _clip.size = Vector2(384, 384); _clip.loop = true; _clip.expand = true; vp.add_child(_clip); add_child(vp)
	var hm := StandardMaterial3D.new(); hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; hm.no_depth_test = true; hm.render_priority = 21
	hm.albedo_texture = vp.get_texture(); hm.albedo_color = Color(1, 1, 1, 0)
	_hint_vid = MeshInstance3D.new(); var hq := QuadMesh.new(); hq.size = Vector2(0.24, 0.24); _hint_vid.mesh = hq; _hint_vid.material_override = hm; _hint_vid.position = Vector3(0, -0.27, 0); _hint_vid.visible = false
	prompt.add_child(_hint_vid)


func _brand_alpha(a: float) -> void:
	(brand.material_override as StandardMaterial3D).albedo_color.a = a
	brand.visible = a > 0.005


func _do(e: Dictionary) -> void:
	if not e.do in ["bed", "loop", "vo", "sfx", "prompt"]: Sfx.cue("screen", e.do, "%s %s" % [e.get("arg", ""), e.get("to", "")])
	match e.do:
		"fade_in": _fade(0.0, float(e.arg))
		"fade_out": _fade(1.0, float(e.arg))
		"title": _tween().tween_method(opening.show_title, opening.title.modulate.a, float(e.to), float(e.arg)).set_trans(Tween.TRANS_SINE)
		"terms": _tween().tween_method(opening.show_terms, opening.head.modulate.a, float(e.to), float(e.arg)).set_trans(Tween.TRANS_SINE)
		"gaze": rig.lead_pitch = float(e.arg)
		"loop": Sfx.loop(e.arg, e.db, e.fade)
		"bed": Sfx.bed(e.arg, e.get("fade", 0.5), e.get("out", 1.0))
		"vo": Sfx.say(e.arg)
		"prompt": _show(_words(e))
		"gate_open": lift.move_gate(true)
		"set_off": _set_off()
		"button_ready": lift.arm_button()
		"glasses_in": toast.appear()
		"glasses_out":
			_tween().tween_property(self, "glow", 0.0, 3.0)
		"brand_in": if not burst.has_logo: _tween().tween_method(_brand_alpha, 0.0, 1.0, 0.5)      # public web build: plain name instead of the client's logo
		"brand_out":
			if burst.has_logo: _tween().tween_property(burst, "gone", 1.0, float(e.arg))
			else: _tween().tween_method(_brand_alpha, 1.0, 0.0, float(e.arg))
		"sfx":
			var p := Vector3.INF
			if e.has("pos"): p = rig.global_position + Vector3(e.pos[0], e.pos[1], e.pos[2])
			elif e.get("at_node") == "gate": p = lift.door_spot()
			elif e.get("at_node") == "tray": p = toast.bowl(0)
			Sfx.play(e.arg, e.get("db", 0.0), p)
		_: push_error("timeline: unknown action " + str(e.do))


## The guest only sees their hands when there is something for them to do: the lift button and the toast.
func _show_hands() -> void:
	var press := id() == "ascend" and (lift.button_live or (met >= 0.0 and t < met + 0.7))
	var drink := id() in HOLDS and toast.state in ["offered", "taken", "raised", "toasted"]
	for s in 2:
		var h := rig.hands[s]
		h.wanted = (lobby.open and rig.xr) or (press and (rig.xr or (s == 1 and (rig.hand_goal.has(1) or met >= 0.0)))) or (drink and s == toast.mine)


## What the simulated hands should do right now (desktop E key and the test bot).
func hand_goals() -> Dictionary:
	if id() == "ascend" and lift.button_live:
		var h := rig.hands[1]
		var reach := h.palm().origin - h.tip()
		var aim := lift.button.global_transform * Vector3(0, 0, 0.09 if h.tip().distance_to(lift.button.global_position) > 0.13 else lift.CAP_FACE - 0.005)
		return {1: [aim + reach, 0.2, true]}
	if id() in HOLDS and toast.visible and toast.state != "idle": return {1: [toast.guest_goal(rig.hands[1]), 0.2, false]}
	return {}
