extends "res://tools/corner_view.gd"
## ONLY the points from the Magi 2 clip, in the game: no 3D city, no corner painting, no left cloud.
## V = corrected / raw VGGT,  T = tower and lift on/off,  1-4 = height.
func _ready() -> void:
	var mat := ShaderMaterial.new(); mat.shader = load("res://tools/cloud_test/points_front.gdshader")
	clouds = {"CORRECTED": _load("res://tools/cloud_test/video_only.bin", mat), "RAW VGGT": _load("res://tools/cloud_test/video_raw.bin", mat)}
	var l := CanvasLayer.new(); add_child(l); l.add_child(hud); hud.position = Vector2(16, 12); hud.add_theme_font_size_override("font_size", 22)
	hud.add_theme_constant_override("outline_size", 6); hud.add_theme_color_override("font_outline_color", Color.BLACK)
	_show("RAW VGGT")
	await _start_lift()

func _prepare() -> void:
	main.get_node("City").visible = false
	_tower(false)

func _tower(on: bool) -> void:
	main.get_node("Tower").visible = on; main.lift.visible = on

func _show(k: String) -> void:
	now = k
	for c in clouds: clouds[c].visible = c == k
	hud.text = "VIDEO POINTS ONLY: %s     V: switch   T: tower and lift   1-4: height" % k

func _unhandled_key_input(e: InputEvent) -> void:
	if not main or not e.pressed or e.echo: return
	if e.keycode == KEY_V: _show("RAW VGGT" if now == "CORRECTED" else "CORRECTED")
	if e.keycode == KEY_T: _tower(not main.lift.visible)
	if e.keycode >= KEY_1 and e.keycode <= KEY_4: _go(STOPS[e.keycode - KEY_1])
