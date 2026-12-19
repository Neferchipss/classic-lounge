extends Node3D
## The guest's glass with the wrist turned in different ways: top row as the wrist is, bottom row as the guest sees it.   godot --path godot res://tools/hold_look.tscn -- --out=FILE.png
func _ready() -> void:
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.30, 0.27, 0.30); add_child(e)
	var cam := Camera3D.new(); cam.position = Vector3(0, 0, 1.25); cam.fov = 50.0; add_child(cam)
	var turns := {"palm down": Vector3(0, 0, 0), "palm in": Vector3(0, 0, 1.57), "fingers down": Vector3(-1.4, 0, 0.8), "palm up": Vector3(0, 0, 3.0), "controller": Vector3(-0.6, 0.3, 0.5)}; var bad := 0
	for row in 2:
		var x := -0.72
		for n: String in turns:
			for left in [false]:
				var h := Hand.new(); h.left = left; add_child(h); h.wanted = true; h.there = 1.0; h.holding = true; h.grip = 1.0; h.most_lean = -1.0 if row == 0 else 0.02
				h.sim_frame = Transform3D(Basis.from_euler(turns[n]), Vector3(x, 0.22 - 0.46 * row, 0)); h.update(false, null, 1.0)
				var g: DrinkGlass = load("res://scenes/props/glass_gold.tscn").instantiate()
				var t := h.palm() * h.glass_offset(DrinkGlass.BOWL_START); var lean := rad_to_deg(t.basis.y.angle_to(Vector3.UP))
				print("[hold] %s %s: glass leans %.1f degrees" % [["wrist", "guest"][row], n, lean]); bad += int(row == 1 and lean > 2.0)
				add_child(g); g.global_transform = t; g.fill()
			x += 0.36
	print("[hold] too far: %d" % bad)
	for w in 30: await RenderingServer.frame_post_draw
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): get_viewport().get_texture().get_image().save_png(a.trim_prefix("--out="))
	get_tree().quit()
