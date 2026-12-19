extends Node
## Raw meshes from scripts/centre_mesh.py, grow_trees.py, centre_lamp.py -> compact .res files + scenes/world/centre.tscn
##   godot --headless --path . res://tools/build_centre.tscn
const A := "res://assets/world/centre/"
func _ready() -> void:
	var src := ProjectSettings.globalize_path("res://").path_join("../source/centre/out/")
	for f in DirAccess.get_files_at(src):
		if not f.ends_with(".bin"): continue
		var b := FileAccess.get_file_as_bytes(src + f); var n := b.decode_s32(0); var m := b.decode_s32(4); var o := 8
		var v := b.slice(o, o + n * 12).to_vector3_array(); o += n * 12
		var nn := b.slice(o, o + n * 12).to_vector3_array(); o += n * 12
		var uv := b.slice(o, o + n * 8).to_vector2_array(); o += n * 8
		var c := b.slice(o, o + n * 16).to_color_array(); o += n * 16
		var i := b.slice(o, o + m * 4).to_int32_array()
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = i
		if f.begins_with("tree"):                 # the instance colour is multiplied into COLOR, so the mesh keeps its own values in UV2 and alpha
			var u2 := PackedVector2Array(); u2.resize(n)
			for k in n: u2[k] = Vector2(c[k].r, c[k].b); c[k] = Color(1, 1, 1, c[k].g)
			arr[Mesh.ARRAY_TEX_UV2] = u2
		if not f.begins_with("ground"): arr[Mesh.ARRAY_COLOR] = c
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mesh := im.get_mesh()
		if f.begins_with("lamp"):
			var st := SurfaceTool.new(); st.create_from(mesh, 0); st.index(); mesh = st.commit()
		var e := ResourceSaver.save(mesh, A + f.get_basename() + ".res", ResourceSaver.FLAG_COMPRESS); print(f, " ", n, " points ", m / 3, " triangles ", error_string(e))
	get_tree().quit()
