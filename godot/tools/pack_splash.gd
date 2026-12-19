extends Node
## source/splash/splash.bin (scripts/splash_pack.py) -> assets/props/splash/splash.res, one mesh per moment.   Run the scene once, it quits by itself.
func _ready() -> void:
	for n in ["splash", "boom"]: if FileAccess.file_exists(ProjectSettings.globalize_path("res://") + "../source/splash/%s.bin" % n): _pack(n)
	get_tree().quit()


func _pack(n_: String) -> void:
	var f := FileAccess.open(ProjectSettings.globalize_path("res://") + "../source/splash/%s.bin" % n_, FileAccess.READ); var lib := MeshLibrary.new()
	for k in f.get_32():
		var n := f.get_32(); var t := f.get_32()
		var v := f.get_buffer(n * 12).to_vector3_array(); var nn := f.get_buffer(n * 12).to_vector3_array(); var w := f.get_buffer(n * 12).to_vector3_array(); var c := f.get_buffer(n * 4).to_float32_array(); var ix := f.get_buffer(t * 4).to_int32_array()
		var b := PackedByteArray(); b.resize(n * 8)
		for i in n:
			for a in 3: b.encode_half(i * 8 + a * 2, w[i][a])
			b.encode_half(i * 8 + 6, c[i])
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_CUSTOM0] = b; arr[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); m.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
		lib.create_item(k); lib.set_item_mesh(k, m)
	print("SPLASH ", lib.get_item_list().size(), " moments, error ", ResourceSaver.save(lib, "res://assets/props/splash/%s.res" % n_, ResourceSaver.FLAG_COMPRESS))
