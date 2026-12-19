extends Node3D
## Which screen colour does a shader colour become? Patches of known brightness under the game's own environment.  -- --out=FILE
const V := [0.0, 0.01, 0.03, 0.08, 0.18, 0.35, 0.6, 1.0, 2.0]
func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate(); var env: Environment = main.get_node("Environment").environment; main.free()
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 10; add_child(c); c.current = true
	for raw in 2:
		for i in V.size():
			var s := Shader.new(); s.code = "shader_type spatial; render_mode unshaded, fog_disabled;\n#include \"res://shaders/look.gdshaderinc\"\nvoid fragment(){ ALBEDO = %s; }" % (("vec3(%f)" if raw == 0 else "to_screen(vec3(%f))") % V[i])
			var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.4, 3); m.mesh = q; var sm := ShaderMaterial.new(); sm.shader = s; m.material_override = sm; add_child(m); m.position = Vector3((i - 4) * 1.6, 2.0 - raw * 4.0, -3)
	for w in 20: await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); var h := im.get_height(); var u := h / 10.0
	for raw in 2:
		var r := []
		for i in V.size(): r.append("%.3f" % im.get_pixel(int(im.get_width() / 2.0 + (i - 4) * 1.6 * u), int(h / 2.0 - (2.0 - raw * 4.0) * u)).g)
		print("TONE ", "to_screen" if raw else "plain    ", " ", r)
	print("TONE mode ", env.tonemap_mode, " exposure ", env.tonemap_exposure, " white ", env.tonemap_white); get_tree().quit()
