class_name Probe extends Node
## Only with ?probe in the address: tells tests_quest/playtest.mjs where a guest would walk, look and reach, in the headset's own space.
var d: Director
var _n := 0
var _cb: JavaScriptObject


## window.__show("Tower", false): lets the tester see what each part of the world costs.
func _ready() -> void:
	_cb = JavaScriptBridge.create_callback(func(a: Array): for n in d.find_children(str(a[0]), "", true, false): if n is Node3D: n.visible = bool(a[1]))
	JavaScriptBridge.get_interface("window").set("__show", _cb)


func _process(_dt: float) -> void:
	_n += 1
	if not d.rig.xr or _n % 5: return
	var back := XRServer.get_reference_frame().affine_inverse() * d.rig.global_transform.affine_inverse()
	var eye := d.rig.cam.global_position; var out := {}; var b := d.id(); var l := d.lift
	if b == "step_inside" or l.riding or l.arrived or b in ["ascend", "toast"]:
		var w := back * l.global_position; out.walk = [w.x, w.z]
	var see := l.to_global(Vector3(0, 1.55, -1.2))
	if b == "ascend" and d.met < 0: see = l.button.global_position
	elif b == "step_inside" and d.met < 0: see = l.to_global(Vector3(0, 1.5, 0))
	elif b == "toast": see = l.to_global(Vector3(0, 1.42, -0.8))
	var v := back.basis * (see - eye); out.face = [rad_to_deg(atan2(-v.x, -v.z)), rad_to_deg(atan2(v.y, Vector2(v.x, v.z).length()))]
	var goals := d.hand_goals(); var h := []
	for s in 2:
		var side := -1.0 if s == 0 else 1.0; var face := Basis(Vector3.UP, d.rig.cam.global_rotation.y)
		var t := Transform3D(face * Basis(Vector3.RIGHT, -0.5), eye + face * Vector3(0.24 * side, -0.55, -0.22)); var curl := 0.3; var point := false
		if goals.has(s):
			curl = goals[s][1]; point = goals[s][2]
			if goals[s][0] is Transform3D: t = goals[s][0]
			else:
				var f: Vector3 = goals[s][0] - eye; f.y = 0; t = Transform3D(Basis.looking_at(f.normalized()), goals[s][0])
		var p := back * t; h.append([_a(p.origin), _a(-p.basis.z), _a(p.basis.y), curl, point])
	out.hands = h
	JavaScriptBridge.eval("window.__goal=" + JSON.stringify(out), true)


func _a(v: Vector3) -> Array: return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)]
