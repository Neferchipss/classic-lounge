class_name Toast extends Node3D
## A toast for two: the guest has one glass in their hand, a woman beside them reaches in from the left with hers. Nobody can fail: she comes to the guest's glass.
## Lives in the lift. Places below are measured from where the guest's head is, so it fits tall, small and seated guests.
signal state_changed(state: String)      # "offered" -> "taken" -> "raised" -> "toasted" -> "lowering" -> "idle"
const BOWL := Vector3(0, 0.168 * DrinkGlass.SIZE, 0)        # middle of the rim
const TOUCH := 0.121 * DrinkGlass.SIZE                      # rims meet at this distance (a rim is 0.113 wide)
const READ_TIME := 1.6                    # each prompt stays at least this long before the next step counts
const HERS := 0
const GUESTS := 1
const AWAY := Vector3(-0.95, -0.50, -0.30)       # middles of the rims, from the guest's eyes
const WAIT := Vector3(-0.17, -0.185, -0.56)
const READY := Vector3(0.18, -0.31, -0.50)
const UP := Vector3(0.085, -0.165, -0.53)
const HER_SHOULDER := Vector3(-0.60, -0.30, 0.24)   # she stands close on the guest's left, half a step behind: the end of the sleeve is out of sight
const REST := Vector3(0.20, -0.235, -0.53)        # after the clink, until the evening ends
@onready var glasses: Array[DrinkGlass] = [$GlassHers, $GlassGuests]
var her := Hand.new()
var mine := 1                             # which hand of the guest holds the glass
var state := "idle"
var eager := false                        # flat screen: the guest's hand goes through the toast by itself
var _auto := false                        # nobody managed it in time
var _held := false
var _offset := Transform3D()
var _since := 0.0                         # seconds in the current state
var _clock := 0.0
var _came := 0.0                          # when the glasses were offered
var _at := AWAY                           # her glass now
var _speed := Vector3.ZERO
var _lean := 0.0
var _eyes := Vector3(0, 1.66, 0)          # guest's head, lift space
var _there := 0.0                         # how far the guest's glass has appeared


func _ready() -> void:
	position = Vector3.ZERO
	her.left = true; her.hers = true; add_child(her)
	reset()


## The toast comes to the guest: wherever they stand in the cabin and whichever way they face, she reaches in from their left (18 Dec; it was fixed to the cabin).
func _face_guest() -> void:
	var cam := get_viewport().get_camera_3d(); var p := get_parent() as Node3D
	if cam == null or p == null: return
	var h := p.to_local(cam.global_position); var f := p.global_basis.inverse() * -cam.global_basis.z
	var yaw := atan2(-f.x, -f.z) if Vector2(f.x, f.z).length() > 0.2 else 0.0
	transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(h.x, 0.0, h.z))
	_eyes = Vector3(0, clampf(h.y, 0.95, 1.95), 0)


func reset() -> void:
	state = "idle"; _auto = false; _held = false; eager = false; visible = false
	_at = AWAY; _speed = Vector3.ZERO; _lean = 0.0; _there = 0.0; _since = 0.0
	her.wanted = false; her.there = 0.0; her.arm.hide()
	for g in glasses: g.fill()


func appear() -> void:
	reset()
	_face_guest()
	visible = true
	her.wanted = true; _came = _clock
	_set_state("offered")


func finish() -> void:
	if state == "toasted": _set_state("lowering")


func leave() -> void:
	if state not in ["idle", "lowering"]: _set_state("lowering")


func bowl(i: int) -> Vector3: return glasses[i].global_transform * BOWL


## Nobody managed it in time: she comes to the guest's glass wherever it is.
func assist() -> void:
	if state in ["toasted", "lowering", "idle"]: return
	_auto = true
	if state != "raised": _set_state("raised")


func _set_state(s: String) -> void:
	if state != s:
		state = s
		_since = 0.0
		state_changed.emit(s)


## How a glass stands: foot at the bottom, leaning to the side (lean > 0: to the left).
func _stand(rim: Vector3, lean: float) -> Transform3D:
	var b := Basis(Vector3.BACK, lean)
	return Transform3D(b, rim - b * BOWL)


## Flat screen: where the guest's palm should be (global).
func guest_goal(h: Hand) -> Transform3D:
	var rim := READY; var lean := 0.0
	if state == "raised" or (state == "taken" and (eager or _auto) and _since > READ_TIME * 0.7): rim = UP; lean = 0.10
	elif state == "toasted":                                     # clink, then both glasses sink a little and stay in the hands, under the swirl and the logo
		rim = (UP + (Vector3.ZERO if _since < 0.18 else Vector3(0.055, 0.02, 0.02))).lerp(REST, smoothstep(0.9, 3.0, _since)); lean = 0.26 if _since < 0.18 else 0.04
	elif state == "lowering": rim = Vector3(0.40, -0.75, -0.30)
	var f := global_transform * _stand(_eyes + rim, lean)
	return h.palm_for(f.origin, DrinkGlass.BOWL_START, f.basis.orthonormalized(), 0.30)


func tick(dt: float, hands: Array[Hand], head: Vector3, xr: bool) -> void:
	for s in 2: hands[s].holding = _held and s == mine and state != "idle"; hands[s].most_lean = lerpf(0.02, 0.30, smoothstep(1.0, 3.0, _clock - _came))      # it comes in standing, then follows the wrist a little
	if not visible: return
	var e := to_local(head)
	_eyes = _eyes.lerp(Vector3(clampf(e.x, -0.45, 0.45), clampf(e.y, 0.95, 1.95), clampf(e.z, -0.35, 0.45)), 1.0 - exp(-dt * (3.0 if state != "offered" else 12.0)))
	_since += dt; _clock += dt
	_guest(dt, hands, xr)
	_her(dt)
	for g in glasses: g.slosh(dt, to_local(g.global_position), global_basis)
	match state:
		"offered": if _since > 1.7: _set_state("taken")
		"taken":
			var r := to_local(bowl(GUESTS)) - _eyes
			if _since > READ_TIME and (r.y > -0.27 or to_local(bowl(GUESTS)).distance_to(_at) < 0.26): _set_state("raised")
		"raised": if _since > 0.35 and bowl(0).distance_to(bowl(1)) < TOUCH: _set_state("toasted")
		"lowering": if _since > 1.5: state = "idle"; visible = false; _held = false


func _guest(dt: float, hands: Array[Hand], xr: bool) -> void:
	var g := glasses[GUESTS]; var was := _held      # the hand turns the glass upright from the next picture on
	if not _held and state in ["offered", "taken", "raised"]:
		if xr and state == "offered":      # the hand they hold higher, the right one when in doubt
			mine = 1 if hands[1].active or not hands[0].active else 0
			if hands[0].active and hands[1].active and hands[0].palm().origin.y > hands[1].palm().origin.y + 0.22: mine = 0
		if hands[mine].active: _held = true
	_there = move_toward(_there, 0.0 if state == "lowering" and (xr or _since > 0.7) else (1.0 if state != "offered" or _since > 0.35 else 0.0), dt / 0.45)
	if was:
		_offset = hands[mine].glass_offset(DrinkGlass.BOWL_START)
		if hands[mine].active: g.global_transform = hands[mine].palm() * _offset      # lost tracking: the glass waits in the air
	else: g.transform = _stand(_eyes + UP, 0.0)
	g.scale = Vector3.ONE * maxf(ease(_there, 0.5), 0.01)


func _her(dt: float) -> void:
	var want := _eyes + WAIT + Vector3(sin(_clock * 1.1) * 0.003, sin(_clock * 1.7) * 0.005, 0); var lean := -0.05; var soft := 3.6
	var guest := to_local(bowl(GUESTS))
	match state:
		"raised":
			var side := _at - guest; side.y *= 0.3; side = (side.normalized() + Vector3(-1.2, 0, 0)).normalized()
			var to := guest + side * TOUCH * 0.90
			want = (_eyes + WAIT) + (to - _eyes - WAIT).limit_length(1.0 if _auto else 0.55); lean = -0.24
			soft = 5.5 if _since > 0.5 else 1.5
		"toasted":
			if _since < 0.18: want = _at; lean = -0.30
			else: want = _eyes + (UP + Vector3(-0.235, 0.02, 0.01)).lerp(Vector3(-REST.x, REST.y, REST.z), smoothstep(0.9, 3.0, _since)); lean = -0.04
		"lowering": want = _eyes + AWAY; soft = 2.6; her.wanted = _since < 0.75
		"offered": soft = 2.9
	if state == "offered" and _since < dt * 1.5: _at = _eyes + AWAY
	_speed += ((want - _at) * soft * soft - _speed * 2.0 * soft) * dt      # settles without swinging
	_at += _speed * dt
	_lean = lerpf(_lean, lean, 1.0 - exp(-dt * 7.0))
	var f := _stand(_at, _lean)
	her.holding = true; her.grip = 1.0
	her.sim_frame = her.palm_for_local(f, DrinkGlass.BOWL_START, -1.05)
	her.shoulder = to_global(_eyes + HER_SHOULDER)
	her.update(false, null, dt)
	glasses[HERS].transform = her.frame * her.glass_offset(DrinkGlass.BOWL_START)
	glasses[HERS].scale = Vector3.ONE * maxf(her.there, 0.01)
