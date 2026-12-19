extends "res://tools/corner_view.gd"
## The whole city as points: four sides and four corners, no 3D city.   T = tower and lift on/off,  1-4 = height.
var mat := ShaderMaterial.new()
var look := ""
func _ready() -> void:
	mat.shader = load("res://tools/cloud_test/points_city.gdshader")
	_load("res://tools/cloud_test/city_cloud.bin", mat)
	var fm := CylinderMesh.new(); fm.top_radius = 6000.0; fm.bottom_radius = 6000.0; fm.height = 0.1; fm.radial_segments = 96 # dark floor under the dots: a gap between dots shows shade, not blue sky
	var dark := StandardMaterial3D.new(); dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; dark.albedo_color = Color8(20, 21, 26); fm.material = dark
	var floor_ := MeshInstance3D.new(); floor_.mesh = fm; floor_.position.y = -16.0; add_child(floor_)
	var l := CanvasLayer.new(); add_child(l); l.add_child(hud); hud.position = Vector2(16, 12); hud.add_theme_font_size_override("font_size", 22)
	hud.add_theme_constant_override("outline_size", 6); hud.add_theme_color_override("font_outline_color", Color.BLACK)
	_look("ACES UNDONE + SKY MATCH")
	await _start_lift()

const LOOKS := {"AS IT WAS": [0.0, 0.0], "ACES UNDONE": [1.0, 0.0], "ACES UNDONE + SKY MATCH": [1.0, 1.0]}
func _look(k: String) -> void:
	look = k; mat.set_shader_parameter("undo_aces", LOOKS[k][0]); mat.set_shader_parameter("sky_match", LOOKS[k][1])
	hud.text = "COLOUR: %s     G: switch   T: tower and lift   1-4: height" % k

func _tower(on: bool) -> void: main.get_node("Tower").visible = on; main.lift.visible = on

func _unhandled_key_input(e: InputEvent) -> void:
	if not main or not e.pressed or e.echo: return
	if e.keycode == KEY_G: _look(LOOKS.keys()[(LOOKS.keys().find(look) + 1) % 3])
	if e.keycode == KEY_T: _tower(not main.lift.visible)
	if e.keycode >= KEY_1 and e.keycode <= KEY_4: _go(STOPS[e.keycode - KEY_1])

func _stills(out: String) -> void:
	main.rig.bot = true; hud.visible = false; _tower(false)
	for h in [["top", 1.0, -0.16], ["mid", 0.55, -0.12], ["low", 0.33, -0.08]]:
		_go(h[1])
		for a in range(0, 360, 45):
			main.rig.yaw = -deg_to_rad(a); main.rig.pitch = h[2]
			for w in 8: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [out, h[0], a])
	for h in [["d_top", 1.0], ["d_mid", 0.55], ["d_low", 0.2], ["d_ground", 0.06]]:
		_go(h[1])
		for a in [0, 90, 180, 270]: # "down"
			main.rig.yaw = -deg_to_rad(a); main.rig.pitch = -0.75 if h[1] > 0.1 else -0.2
			for w in 8: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [out, h[0], a])
	_go(1.0)
	for k in LOOKS.size():
		_look(LOOKS.keys()[k])
		for a in [0, 90, 180, 270]:
			main.rig.yaw = -deg_to_rad(a); main.rig.pitch = -0.2
			for w in 8: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/g%d_%03d.png" % [out, k, a])
	mat.set_shader_parameter("sky_match", 0.0); mat.set_shader_parameter("undo_aces", 0.0); var env: Environment = main.get_node("Environment").environment; env.tonemap_mode = Environment.TONE_MAPPER_LINEAR # the photo untouched, to check the sums
	main.rig.yaw = 0.0
	for w in 8: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/g9_000.png" % out)
	print("fps ", Engine.get_frames_per_second())
	get_tree().quit()
