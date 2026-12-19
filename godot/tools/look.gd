extends Node3D
## Still pictures of the world (tower included) to judge light and sky.  godot --path . --xr-mode off --resolution 1280x720 res://tools/look.tscn -- --out=DIR
const VIEWS := {"1_lift_front": [Vector3(0, 116, -45), 0.0, -2.0], "2_lift_glow": [Vector3(-30, 116, -30), -35.0, 0.0], "3_lift_right": [Vector3(45, 116, 0), 90.0, -2.0],
	"4_lift_back": [Vector3(0, 116, 45), 180.0, -2.0], "5_ground": [Vector3(0, 1.7, 175), 0.0, 24.0], "6_aerial": [Vector3(260, 330, 420), -32.0, -22.0]}
func _ready() -> void:
	var out := "."
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.trim_prefix("--out=")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	for n in ["Environment", "City", "Tower"]: var c := main.get_node(n); main.remove_child(c); add_child(c)
	main.free()
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.far = 20000.0; cam.near = 0.3; cam.keep_aspect = Camera3D.KEEP_WIDTH; cam.fov = 90.0
	for k in VIEWS:
		var v: Array = VIEWS[k]
		cam.global_transform = Transform3D(Basis(Vector3.UP, -deg_to_rad(v[1])) * Basis(Vector3.RIGHT, deg_to_rad(v[2])), v[0])
		for w in 8: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, k])
	get_tree().quit()
