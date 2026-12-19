class_name Hand extends Node3D
## One hand: OpenXR hand tracking, else the controller, else simulated (desktop / test bot). Lives under the XROrigin3D.
## The mesh keeps its own finger lengths and only takes directions from the tracked joints. Holding a glass, the fingers settle into a solved grip.
enum {PALM, WRIST, TH0, TH1, TH2, TH3, I0, I1, I2, I3, I4, M0, M1, M2, M3, M4, R0, R1, R2, R3, R4, P0, P1, P2, P3, P4}
const FINGERS := ["index", "middle", "ring", "pinky"]
const SIZE := 0.102                    # wrist to middle knuckle of the mesh, metres
static var _data: Dictionary
@export var left := true
var hers := false              # the woman the guest toasts with: slimmer, painted nails, a bangle
var wanted := false            # hands only show when there is something to do; they fade in and out
var there := 0.0
var _mats: Array[ShaderMaterial] = []
var source := "sim"            # "tracking" | "controller" | "sim"
var active := false
var joints: Array[Vector3] = []
var frame := Transform3D()     # palm frame in origin space: -Z along the fingers, +Y out of the back of the hand
var sim_frame := Transform3D(Basis(), Vector3(0, 0.9, 0))
var sim_curl := 0.25           # 0 open .. 1 fist
var sim_point := false
var holding := false           # a glass is in this hand
var most_lean := -1.0          # holding a glass: the most it may lean, in radians, however the real wrist is turned (below 0: no limit)
var arm: Arm
var shoulder := Vector3.INF      # in the world: where the arm goes. INF = not known yet, no arm
var pinched := false           # real fingers only: thumb and index together
var grip := 0.0                # 0 free fingers .. 1 closed round the stem
var size := 1.0
var _m := 1.0                  # 1 left, -1 right: the data is for the left hand
var _names: Array[String] = []
var _parent: Array[int] = []
var _rest: Array[Vector3] = []
var _tip := {}
var _hinge := {}
var _hold := {}                # bone -> grip rotation
var _rot: Array[Quaternion] = []       # per bone, relative to its parent, rest = none
var _g: Array[Quaternion] = []
var _x: Array[Vector3] = []
var _model: Node3D
var _skel: Skeleton3D
var _bone: Array[int] = []
var _turned := Quaternion.IDENTITY      # the glb's root bone lies on its side


func _ready() -> void:
	if _data.is_empty(): _data = JSON.parse_string(FileAccess.get_file_as_string("res://data/hand.json"))
	var skin := _mat("skin", {"tint": Color(1.0, 0.955, 0.93), "bump": 1.1, "even": 1.0, "cut": 0.275, "wrist": 9.0} if hers else {"cut": 0.112, "wrist": 9.0})
	arm = Arm.new(hers); add_child(arm)
	for a in [["skin_colour", "BC"], ["skin_normal", "N"], ["skin_data", "SRMF"]]: skin.set_shader_parameter(a[0], load("res://assets/hands/T_Hand_%s.png" % a[1]))
	if hers: size = 0.95
	_m = 1.0 if left else -1.0
	joints.resize(26); joints.fill(Vector3.ZERO)
	for n: String in _data.joints:
		_names.append(n); _rest.append(_v(_data.joints[n]))
		var p := ""
		if n != "hand":
			var f := n.get_slice("_", 0); var k := n.get_slice("_", 1)
			p = "hand" if k == "metacarpal" or n == "thumb_01" else f + ("_metacarpal" if k == "01" else "_0" + str(int(k) - 1))
		_parent.append(_names.find(p) if p else -1)
	for f: String in _data.tips:
		_tip[f] = _v(_data.tips[f]); _hinge[f] = _v(_data.hinge[f]) * _m     # a mirrored axis turns the other way
	for n: String in _data.grip:
		var q: Array = _data.grip[n]; _hold[n] = Quaternion(q[0], q[1] * _m, q[2] * _m, q[3])
	_rot.resize(_names.size()); _g.resize(_names.size()); _x.resize(_names.size())
	_model = (load("res://assets/hands/hand_%s.glb" % ("her" if hers else "l" if left else "r")) as PackedScene).instantiate()
	add_child(_model)
	_skel = _model.find_children("*", "Skeleton3D", true, false)[0]
	for n in _names: _bone.append(_skel.find_bone(n))
	_turned = _skel.get_bone_rest(_bone[0]).basis.get_rotation_quaternion()
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		m.set_surface_override_material(0, skin)
		if hers:
			m.set_surface_override_material(1, _mat("lacquer", {"paint": Color(0.60, 0.012, 0.045), "rough": 0.07}))
			m.set_surface_override_material(2, _mat("lacquer", {"paint": Color(0.98, 0.78, 0.45), "rough": 0.16, "metal": 1.0}))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 0.2


func _mat(shader: String, par: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % shader)
	m.set_shader_parameter("env", load("res://assets/world/probes/cabin.res"))
	for k in par: m.set_shader_parameter(k, par[k])
	_mats.append(m)
	return m


func _v(a: Array) -> Vector3: return Vector3(a[0] * _m, a[1], a[2])


func update(xr: bool, controller: XRController3D, dt := 0.014) -> void:
	active = true
	source = "sim"
	if xr and not (XRServer.get_tracker("/user/hand_tracker/left" if left else "/user/hand_tracker/right") as XRHandTracker): pinched = false
	if not xr:
		_pose(sim_frame, sim_curl, sim_point)
	else:
		var t := XRServer.get_tracker("/user/hand_tracker/left" if left else "/user/hand_tracker/right") as XRHandTracker
		if t and t.has_tracking_data:
			source = "tracking"
			var ref := XRServer.get_reference_frame()          # joints arrive raw: apply the same recentring the headset pose gets
			for i in 26: joints[i] = ref * t.get_hand_joint_transform(i).origin
			var fwd := (joints[M1] - joints[WRIST]).normalized()
			var side := (joints[P1] - joints[I1]).normalized() * (-1.0 if left else 1.0)
			var up := side.cross(fwd).normalized()
			frame = Transform3D(Basis(fwd.cross(up), up, -fwd).orthonormalized(), joints[PALM])
			size = lerpf(size, clampf(joints[M1].distance_to(joints[WRIST]) / SIZE, 0.82, 1.15), 0.05)
			_follow()
			var gap := joints[TH3].distance_to(joints[I4]); pinched = gap < (0.032 if pinched else 0.017)
		elif controller.get_is_active():
			source = "controller"
			var g := maxf(controller.get_float("grip"), controller.get_float("trigger"))
			_pose(controller.transform * Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3(0, 0, 0.02)), 0.2 + 0.6 * g, g < 0.3)
		else:
			active = false
	there = move_toward(there, 1.0 if wanted else 0.0, dt / 0.3)
	visible = active and there > 0.01
	for m in _mats: m.set_shader_parameter("there", there)
	grip = move_toward(grip, 1.0 if holding else 0.0, dt / 0.28)
	if active and holding and most_lean >= 0.0: frame = _level(frame)
	if active: _show()
	if shoulder.is_finite(): arm.aim(palm(), size, shoulder, there if active else 0.0)
	else: arm.hide()


## Fingers from tracked joints: every bone points where the tracked one points.
func _follow() -> void:
	_rot.fill(Quaternion.IDENTITY)
	var inv := frame.affine_inverse()
	for f in 5:
		var name_: String = "thumb" if f == 4 else FINGERS[f]
		var first := TH0 if f == 4 else I1 + f * 5
		var g := Quaternion.IDENTITY
		for k in 3:
			var i := _names.find("%s_0%d" % [name_, k + 1])
			var rest: Vector3 = (_tip[name_] if k == 2 else _rest[i + 1]) - _rest[i]
			var want := inv.basis * (joints[first + k + 1] - joints[first + k])
			if want.length() < 0.002: continue
			var to := Quaternion((g * rest).normalized(), want.normalized()) * g
			_rot[i] = g.inverse() * to
			g = to


func _pose(f: Transform3D, curl: float, point: bool) -> void:
	frame = f
	_rot.fill(Quaternion.IDENTITY)
	for k in 4:
		var n: String = FINGERS[k]
		var c := curl
		if point: c = 0.0 if k == 0 else 0.85
		for j in 3: _turn("%s_0%d" % [n, j + 1], _hinge[n], lerpf([-0.22, -0.14, -0.1][j], [1.2, 1.5, 0.9][j], c))
	var tc := 0.7 if point else curl
	_turn("thumb_02", _hinge.thumb, lerpf(-0.1, 0.5, tc)); _turn("thumb_03", _hinge.thumb, lerpf(-0.2, 0.8, tc))


func _turn(bone: String, axis: Vector3, a: float) -> void: _rot[_names.find(bone)] = Quaternion(axis.normalized(), a)


func _show() -> void:
	var k := smoothstep(0.0, 1.0, grip)
	for i in _names.size():
		var n := _names[i]
		if k > 0.0 and _hold.has(n): _rot[i] = _rot[i].slerp(_hold[n], k)
		var p := _parent[i]
		_g[i] = _rot[i] if p < 0 else _g[p] * _rot[i]
		_x[i] = _rest[i] if p < 0 else _x[p] + _g[p] * (_rest[i] - _rest[p])
		_skel.set_bone_pose_rotation(_bone[i], _rot[i] * _turned if p < 0 else _turned.inverse() * _rot[i] * _turned)
	_model.transform = frame * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO)
	if source != "tracking":
		joints[PALM] = frame.origin; joints[WRIST] = frame * _x[0]
		joints[TH3] = frame * _end("thumb"); joints[I4] = frame * _end("index")


func _end(f: String) -> Vector3:
	var i := _names.find(f + "_03")
	return _x[i] + _g[i] * (_tip[f] - _rest[i])


## The hand turned about its grip so far that the glass in it stands. A small lean of the guest's wrist stays, a big one is held back softly.
func _level(f: Transform3D) -> Transform3D:
	var up := (get_parent_node_3d().global_basis.inverse() * Vector3.UP).normalized(); var now := (f.basis * _v(_data.stem_axis)).normalized(); var a := now.angle_to(up)
	if a < 0.001: return f
	var axis := now.cross(up)
	if axis.length() < 0.01: axis = f.basis.z      # upside down: round the fingers
	var r := Basis(axis.normalized(), a - most_lean * tanh(a / maxf(most_lean, 0.001))); var at := f * (_v(_data.stem_top) * size)
	var o := Transform3D(r * f.basis, at + r * (f.origin - at))
	if not shoulder.is_finite(): return o
	# the arm must come from the guest's own side: turn hand and glass about the upright stem until the forearm points back towards the shoulder, give or take 25 degrees
	var to := get_parent_node_3d().global_transform.affine_inverse() * shoulder - at; var back := o.basis.z - up * o.basis.z.dot(up); to -= up * to.dot(up)
	if back.length() < 0.15 or to.length() < 0.05: return o
	var off := back.signed_angle_to(to, up); var y := Basis(up, off - clampf(off, -0.44, 0.44))
	return Transform3D(y * o.basis, at + y * (o.origin - at))


## Where a glass sits in the closed hand, relative to palm(). stem = height of the glass where its bowl starts.
func glass_offset(stem: float) -> Transform3D:
	var y := _v(_data.stem_axis).normalized()
	var z := y.cross(Vector3(0, 1, 0)).normalized() * _m
	return Transform3D(Basis(y.cross(z), y, z), _v(_data.stem_top) * size - y * stem)



## Where the palm has to be (global) to hold a glass whose foot is at that point, upright. face = which way the guest looks. swing = forearm turned in from the side (0: elbow well out). Simulated hands only.
func palm_for(foot: Vector3, stem: float, face: Basis, swing := 0.0) -> Transform3D:
	var s := -_m
	var off := glass_offset(stem)
	var b := face * Basis(Vector3.UP, s * -swing) * Basis(Vector3(0, -s, 0), Vector3(s, 0, 0), Vector3(0, 0, 1))     # thumb side up, palms facing each other
	b = Basis(Quaternion((b * off.basis.y).normalized(), face.y)) * b
	return Transform3D(b, foot - b * off.origin)


## The same for a glass given as a place in this hand's own space.
func palm_for_local(glass: Transform3D, stem: float, swing: float) -> Transform3D: return palm_for(glass.origin, stem, glass.basis, swing)


func tip() -> Vector3: return get_parent_node_3d().global_transform * joints[I4]
func pinch() -> Vector3: return get_parent_node_3d().global_transform * ((joints[I4] + joints[TH3]) * 0.5)
func palm() -> Transform3D: return get_parent_node_3d().global_transform * frame
