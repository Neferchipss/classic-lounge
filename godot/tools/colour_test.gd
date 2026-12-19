extends Node3D
## Which screen colour does a shader colour become? Patches of known brightness under the game's own environment.  -- --out=FILE
const V := [0.0, 0.01, 0.03, 0.08, 0.18, 0.35, 0.6, 1.0, 2.0]
func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate(); var env: Environment = main.get_node("Environment").environment; main.free()
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 10; add_child(c); c.current = true
	var im0 := Image.create(8, 8, false, Image.FORMAT_RGB8); im0.fill(Color(0.5, 0.5, 0.5)); im0.generate_mipmaps(); var tex := ImageTexture.create_from_image(im0)
	var code := ["to_screen(vec3(0.2140))", "to_screen(col.rgb)", "to_screen(texture(pic, UV).rgb)", "to_screen(texture(raw, UV).rgb * 0.4264)", "to_screen(COLOR.rgb)"]
	for i in code.size():
		var s := Shader.new(); s.code = "shader_type spatial; render_mode unshaded, fog_disabled;\n#include \"res://shaders/look.gdshaderinc\"\nuniform vec4 col : source_color; uniform sampler2D pic : source_color; uniform sampler2D raw;\nvoid fragment(){ ALBEDO = %s; }" % code[i]
		var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.4, 3); m.mesh = q; var sm := ShaderMaterial.new(); sm.shader = s; sm.set_shader_parameter("col", Color(0.5, 0.5, 0.5)); sm.set_shader_parameter("pic", tex); sm.set_shader_parameter("raw", tex); m.material_override = sm; add_child(m); m.position = Vector3((i - 4) * 1.6, 0, -3)
	for w in 20: await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); var u := im.get_height() / 10.0
	for i in code.size(): print("TONE ", code[i], "  %.3f" % im.get_pixel(int(im.get_width() / 2.0 + (i - 4) * 1.6 * u), im.get_height() / 2).g)
	get_tree().quit()
