extends Node3D
## The headset menu from start to start, with a pretended headset.   godot --path godot res://tools/menu_test.tscn -- --headset
var bad := 0
func _ok(n: String, v: bool) -> void: print("[menu] %s %s" % ["ok  " if v else "BAD ", n]); bad += int(not v)
func _wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	var m: Director = load("res://scenes/main.tscn").instantiate(); add_child(m); m.rig.xr = true; m.waiting_for_guest = true
	for high: float in [1.15, 1.80]:            # a seated guest, then a tall one
		m.rig.cam.position = Vector3(0.1, high, 0.1); m.rig._tall.clear()
		if high < 1.5: m._on_headset_on()
		while not m.lobby.open: await get_tree().process_frame
		await _wait(3.0)
		_ok("menu is up, story waits", m.lobby.visible and m.waiting_for_guest and m.id() == "aerial" and m.t == 0.0); _ok("no black in front of it", m.veil < 0.02)
		var off := m.lobby.global_position - m.rig.cam.global_position; _ok("menu is %.2f m away, in view" % off.length(), off.length() < 1.5 and off.normalized().dot(-m.rig.cam.global_basis.z) > 0.9)
		m.lobby._choose(0); await _wait(3.0)
		_ok("Start begins the evening", not m.waiting_for_guest and m.id() == "aerial" and m.t > 1.0 and not m.lobby.visible)
		for k in m.beats.size():
			await _wait(0.6); var feet: float = m.rig.global_position.y
			if m.id() in ["aerial", "welcome", "approach"]: await _wait(0.6); var gl := clampf(m.t / (float(m.beats[0].dur) + 0.5), 0.0, 1.0); var g := Opening.feet(gl * (1.4 - 0.4 * gl), true).y if m.id() == "aerial" else 0.0; var h: float = m.rig.cam.global_position.y - g; _ok("%s: eyes %.2f m" % [m.id(), h], absf(h - 1.66) < 0.03)
			if m.id() == "step_inside": var h: float = m.rig.cam.global_position.y - m.lift.global_position.y; _ok("at the lift: eyes %.2f m" % h, absf(h - 1.66) < 0.07)
			if m.done: break
			m._go(m.i + 1)
		await _wait(0.2); m._back_to_lobby() if not m.done else null
	while not m.lobby.open: await get_tree().process_frame
	_ok("after the goodbye the menu is back", m.lobby.open and m.waiting_for_guest); print("[menu] wrong: %d" % bad); get_tree().quit(bad)
