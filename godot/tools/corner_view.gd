extends "res://tools/lift_view.gd"
## Front + left point cloud with the painted corner, seen from the lift.
## V = front from the Magi 2 video / front from the picture,  C = cloud on/off,  1-4 = height.
const FILES := {"VIDEO, CORRECTED": "res://tools/cloud_test/clip_cloud.bin", "VIDEO, RAW": "res://tools/cloud_test/clip_cloud_raw.bin", "PICTURE": "res://tools/cloud_test/corner_cloud.bin"}
const CHUNK := 100000
var clouds := {}
var now := "VIDEO, CORRECTED"
var hud := Label.new()
func _ready() -> void:
	var mat := ShaderMaterial.new(); mat.shader = load("res://tools/cloud_test/points_front.gdshader")
	for k in FILES: clouds[k] = _load(FILES[k], mat)
	var l := CanvasLayer.new(); add_child(l); l.add_child(hud); hud.position = Vector2(16, 12); hud.add_theme_font_size_override("font_size", 22)
	hud.add_theme_constant_override("outline_size", 6); hud.add_theme_color_override("font_outline_color", Color.BLACK)
	_show(now)
	super()

func _prepare() -> void: main.get_node("City").visible = false      # the clouds replace the 3D city

func _load(file: String, mat: Material) -> Node3D:
	var node := Node3D.new(); add_child(node)
	var f := FileAccess.open(file, FileAccess.READ)
	var total := f.get_32()
	var pos := f.get_buffer(total * 12).to_vector3_array()
	var buf := f.get_buffer(total * 4)
	for a in range(0, total, CHUNK):
		var b := mini(a + CHUNK, total); var n := b - a
		var rows := ceili(n / 1000.0); var part := buf.slice(a * 4, b * 4); part.resize(rows * 4000)
		var im := Image.create_from_data(1000, rows, false, Image.FORMAT_RGBA8, part); im.convert(Image.FORMAT_RGBAF)
		var arr := []; arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pos.slice(a, b); arr[Mesh.ARRAY_COLOR] = im.get_data().to_color_array().slice(0, n)
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arr)
		var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; node.add_child(i)
	return node

func _show(k: String) -> void:
	now = k
	for c in clouds: clouds[c].visible = c == k
	hud.text = "FRONT FROM THE %s     V: switch   C: cloud on/off   1-4: height" % k

func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.echo and e.keycode == KEY_V: _show(FILES.keys()[(FILES.keys().find(now) + 1) % FILES.size()])
	if e.pressed and not e.echo and e.keycode == KEY_C: 
		clouds[now].visible = not clouds[now].visible
	super(e)

func _stills(out: String) -> void:
	main.rig.bot = true; hud.visible = false
	main.get_node("Tower").visible = false; main.lift.visible = false       # nothing in front: the honest look
	for s in [["d_down", -0.1, -0.45, 1.0], ["j_top", 0.785, -0.12, 1.0], ["j_middle", 0.785, -0.08, 0.55], ["j_low", 0.785, -0.03, 0.36], ["a_top", 0.0, -0.12, 1.0], ["b_middle", 0.0, -0.08, 0.55], ["c_low", 0.0, -0.03, 0.36]]:
		_go(s[3]); main.rig.yaw = s[1]; main.rig.pitch = s[2]
		for k in clouds:
			_show(k)
			for w in 12: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, s[0], k])
	get_tree().quit()
