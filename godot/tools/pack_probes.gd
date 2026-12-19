extends Node
## DIR/<name>.mips (from scripts/probes.py) -> assets/world/probes/<name>.res, a picture whose smaller sizes are the rougher reflections.   -- --out=DIR
func _ready() -> void:
	var d := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): d = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute("res://assets/world/probes")
	for n in ["hall", "cabin", "tower"]:
		var im := Image.create_from_data(512, 256, true, Image.FORMAT_RGBH, FileAccess.get_file_as_bytes("%s/%s.mips" % [d, n])); var t := ImageTexture.create_from_image(im); assert(ResourceSaver.save(t, "res://assets/world/probes/%s.res" % n, ResourceSaver.FLAG_COMPRESS) == OK); print("probe ", n, " ", im.has_mipmaps())
	get_tree().quit()
