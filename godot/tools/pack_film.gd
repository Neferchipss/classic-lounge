extends Node
## Frames of the filmed splash (scripts/splash_film.py) -> assets/props/splash/film_dxt.bin (PC) and film_etc.bin (headset): one picture the chip reads by itself per frame, zstd round it.   -- --in=DIR
func _ready() -> void:
	var d := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--in="): d = a.trim_prefix("--in=")
	var files := Array(DirAccess.get_files_at(d)).filter(func(f): return f.ends_with(".png")); files.sort()
	for kind in [["dxt", Image.COMPRESS_S3TC], ["etc", Image.COMPRESS_ETC2]]:
		var all := PackedByteArray(); var w := 0; var h := 0; var fmt := 0
		for f in files:
			var im := Image.load_from_file(d + "/" + f); im.convert(Image.FORMAT_RGB8); w = im.get_width(); h = im.get_height()
			assert(im.compress_from_channels(kind[1], Image.USED_CHANNELS_RGB) == OK); fmt = im.get_format(); all.append_array(im.get_data())
		var out := FileAccess.open("res://assets/props/splash/film_%s.bin" % kind[0], FileAccess.WRITE)
		for v in [w, h, files.size(), fmt, all.size()]: out.store_32(v)
		var z := all.compress(FileAccess.COMPRESSION_ZSTD); out.store_buffer(z); out.close()
		print("film ", kind[0], " ", w, "x", h, " x", files.size(), " format ", fmt, "  ", all.size() / 1000000.0, " MB on the chip, ", z.size() / 1000000.0, " MB to download")
	get_tree().quit()
