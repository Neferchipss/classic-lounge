class_name Centre extends Node3D
## The square under the tower as real geometry: ground, trees, lanterns, small buildings. Everything further away is dots (CityCloud).
## Each tree's detail level was chosen beforehand from the closest the guest ever gets to it. Made by scripts/centre_mesh.py.
const A := "res://assets/world/centre/"
var CELL := 190.0 if Director.small() else 95.0                         # trees are grouped in blocks this big, so blocks behind the guest are skipped
@export var coarser := 0                   # 1 or 2 = lighter trees (headset, phone)


func _tex(n: String) -> Texture2D: return load(A + n)


func _mat(shader: String, p: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % shader)
	for k in p: m.set_shader_parameter(k, p[k])
	return Director.lighter(m)


func _ready() -> void:
	if "--centre=dots" in Director.args(): return      # old look, for comparing
	if Director.small(): coarser = 2          # only seen from the ride there, the standing places are pictures (backdrop.gd)
	var ground := MeshInstance3D.new(); ground.mesh = load(A + "ground.res"); ground.name = "Ground"
	ground.material_override = _mat("centre_ground", {"photo": _tex("ground.jpg"), "kinds": _tex("kinds.png"), "d_paving": _tex("d_paving.png"), "d_grass": _tex("d_grass.png"), "d_asphalt": _tex("d_asphalt.png"), "d_gravel": _tex("d_gravel.png")}); add_child(ground)
	var k := MeshInstance3D.new(); k.mesh = load(A + "kiosks.res"); k.name = "Kiosks"; k.material_override = _mat("centre_props", {"mode": 1, "photo": _tex("ground.jpg")}); add_child(k)
	var place: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/centre_place.json"))
	var groups := {}
	for i in place.trees.size():               # x, y, z, height, shape, level, r, g, b, lamp direction x, y, z, lamp strength
		var t: Array = place.trees[i]
		var key := [int(t[4]), mini(int(t[5]) + coarser, 2), floori(t[0] / CELL), floori(t[2] / CELL)]
		if not groups.has(key): groups[key] = []
		groups[key].append([t, i])
	var bark := _mat("centre_tree", {"spray": _tex("spray.png"), "d_bark": _tex("d_bark.png")})
	for key in groups:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
		mm.mesh = load(A + "tree_%d_%d.res" % [key[0], key[1]]); mm.instance_count = groups[key].size()
		for j in groups[key].size():
			var t: Array = groups[key][j][0]; var s := float(t[3])
			mm.set_instance_transform(j, Transform3D(Basis(Vector3.UP, groups[key][j][1] * 2.4) * Basis.from_scale(Vector3(s, s, s)), Vector3(t[0], t[1], t[2])))
			mm.set_instance_color(j, Color8(int(t[6]), int(t[7]), int(t[8]))); mm.set_instance_custom_data(j, Color(t[9], t[10], t[11], t[12]))
		_show(mm, bark, "Trees_%d_%d_%d_%d" % key)
	var post := _mat("centre_props", {"mode": 0})
	for near in [true, false]:
		var l: Array = place.lamps.filter(func(p): return (Vector2(p[0] - 33.0, p[2] + 33.0).length() < 75.0) == near)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = load(A + "lamp_%d.res" % (0 if near and coarser == 0 else 1)); mm.instance_count = l.size()
		for j in l.size(): mm.set_instance_transform(j, Transform3D(Basis(Vector3.UP, j * 1.7) * Basis.from_scale(Vector3.ONE * 1.15), Vector3(l[j][0], l[j][1], l[j][2])))
		_show(mm, post, "Lamps")
	var q := QuadMesh.new(); q.size = Vector2.ONE * 3.4
	var glow := MultiMesh.new(); glow.transform_format = MultiMesh.TRANSFORM_3D; glow.mesh = q; glow.instance_count = place.lamps.size()
	for j in place.lamps.size(): var l: Array = place.lamps[j]; glow.set_instance_transform(j, Transform3D(Basis(), Vector3(l[0], l[1] + 3.85, l[2])))
	_show(glow, _mat("centre_glow", {}), "Glow")


func _show(mm: MultiMesh, m: Material, n: String) -> void:
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.name = n; add_child(i)
