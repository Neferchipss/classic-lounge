extends Node3D
## Stand-in trees, two draw calls. Positions from the Paris tree register (x, y, z, height).

@export var material: Material
@export var keep_clear := Vector3(45, 0, -43)     # no trees around the boarding point
@export var clear_radius := 32.0
@export var detail_radius := 450.0                # rounder trees inside this distance from the tower


func _ready() -> void:
	var f := FileAccess.get_file_as_bytes("res://assets/world/trees.bin").to_float32_array()
	var near: Array[Transform3D] = []
	var far: Array[Transform3D] = []
	for i in f.size() / 4:
		var p := Vector3(f[i * 4], f[i * 4 + 1], f[i * 4 + 2])
		var h := f[i * 4 + 3]
		if Vector2(p.x - keep_clear.x, p.z - keep_clear.z).length() < clear_radius: continue
		var x := Transform3D(Basis(Vector3.UP, i * 2.4) * Basis.from_scale(Vector3(h * 0.72, h * 0.95, h * 0.72)), p + Vector3(0, h * 0.58, 0))
		if Vector2(p.x, p.z).length() < detail_radius: near.append(x)
		else: far.append(x)
	_spawn(near, _blob(6, [0.0, 0.36, 0.5, 0.0], [0.45, 0.24, -0.12, -0.42]))
	_spawn(far, _blob(5, [0.0, 0.5, 0.0], [0.45, -0.05, -0.4]))


func _spawn(list: Array[Transform3D], mesh: Mesh) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size(): mm.set_instance_transform(i, list[i])
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Rings of a rounded crown, top to bottom. First and last radius must be 0.
func _blob(seg: int, radius: Array, height: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	var rings := radius.size()
	v.append(Vector3(0, height[0], 0))
	for r in range(1, rings - 1):
		for s in seg: v.append(Vector3(cos(TAU * s / seg) * radius[r], height[r], sin(TAU * s / seg) * radius[r]))
	v.append(Vector3(0, height[rings - 1], 0))
	var last := v.size() - 1
	for s in seg:
		var n := (s + 1) % seg
		idx.append_array([0, 1 + s, 1 + n])
		for r in rings - 3:
			var a := 1 + r * seg
			idx.append_array([a + s, a + seg + s, a + n, a + n, a + seg + s, a + seg + n])
		idx.append_array([last, last - seg + n, last - seg + s])
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	for p in v:
		nrm.append((p * Vector3(1, 1.2, 1)).normalized())
		uv.append(Vector2(0, 0.5 - p.y))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nrm; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
