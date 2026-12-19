extends Node
## Sound by file name: res://assets/audio/<name>.wav . Swap a file, keep the name.
var log := "--cues" in OS.get_cmdline_user_args()      # -- --cues : prints every sound and screen event with its time, for the audio cue sheet
var now := 0.0                             # seconds into the evening, kept by the director
func cue(kind: String, what: String, info := "") -> void: if log: print("[cue] %.3f|%d|%s|%s|%s" % [now, Engine.get_process_frames(), kind, what, info])
var loops := {}
const BED_DB := 4.0                        # the audio team's mixes are soft
var _bed: AudioStreamPlayer
var _bed_loops: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/beds.json"))      # name -> [from, to] in seconds: this part repeats until the next bed
const SETS := {"step_stone": 2, "step_wood": 4}      # several takes, picked at random
var vo: AudioStreamPlayer
var lowpass: AudioEffectLowPassFilter
var _vo_queue: Array[String] = []


func _ready() -> void:
	for b in ["City", "Music", "SFX", "VO"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	lowpass = AudioEffectLowPassFilter.new()
	lowpass.cutoff_hz = 18000.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("City"), lowpass)
	vo = AudioStreamPlayer.new()
	vo.bus = "VO"
	add_child(vo)
	vo.finished.connect(func(): if not _vo_queue.is_empty(): _speak(_vo_queue.pop_front()))


var _ready_made := {}
func _stream(n: String) -> AudioStream:
	if not _ready_made.has(n):
		var s: AudioStreamWAV = load("res://assets/audio/%s.wav" % n)
		if _bed_loops.has(n):
			s = s.duplicate(); s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = int(float(_bed_loops[n][0]) * s.mix_rate); s.loop_end = mini(int(float(_bed_loops[n][1]) * s.mix_rate), int(s.get_length() * s.mix_rate) - 1)
		_ready_made[n] = s
	return _ready_made[n]


## A browser unpacks a whole sound the first time it plays, which can freeze the picture for seconds. Done here, one after the other, while the page loads.
const PLAYED := ["bed_aerial", "bed_square", "bed_walk", "bed_cabin", "bed_ride", "bed_toast", "bed_end", "door_open", "door_close", "button_press", "cheers", "glass_cue", "burst", "ride_start", "ride_rumble", "ride_exit", "ride_tie_1", "ride_tie_2", "ride_tie_3", "ride_shaft", "ride_reveal", "ride_beam_1", "ride_beam_2", "ride_creak_1", "ride_creak_2", "ride_creak_3", "ride_wind", "ride_stop", "ride_arrive", "step_stone_1", "step_stone_2", "step_wood_1", "step_wood_2", "step_wood_3", "step_wood_4", "vo_01", "vo_02", "vo_03", "vo_04", "vo_05", "vo_06", "vo_07a", "vo_07b", "vo_09"]
func unpack_all() -> void:
	if not OS.has_feature("web"): return
	for n in PLAYED:
		var s := _stream(n)
		if not AudioServer.is_stream_registered_as_sample(s): AudioServer.register_stream_as_sample(s)
		await get_tree().process_frame
	print("[sound] all unpacked")


## The audio team's beds (music and surroundings in one): one at a time, the old one fades out under the new one.
func bed(n: String, fade := 0.5, out := 1.0) -> void:
	cue("bed", n)
	var was := _bed
	if was and is_instance_valid(was):
		var off := was.create_tween(); off.tween_property(was, "volume_db", -50.0, out).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); off.tween_callback(was.queue_free)
	_bed = AudioStreamPlayer.new()
	_bed.stream = _stream(n); _bed.bus = "Music"; _bed.volume_db = -30.0; _bed.name = n; add_child(_bed); _bed.play()
	_bed.create_tween().tween_property(_bed, "volume_db", BED_DB, fade).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func play(n: String, db := 0.0, at := Vector3.INF) -> void:
	if SETS.has(n): n = "%s_%d" % [n, randi_range(1, SETS[n])]
	cue("sfx", n, "%.0f dB %s" % [db, "in place" if at != Vector3.INF else "everywhere"])
	if at == Vector3.INF:
		var p := AudioStreamPlayer.new()
		p.stream = _stream(n); p.volume_db = db; p.bus = "SFX"
		add_child(p)
		p.finished.connect(p.queue_free)
		p.play()
	else:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 4.0; p.stream = _stream(n); p.volume_db = db; p.bus = "SFX"
		add_child(p)
		p.global_position = at
		p.finished.connect(p.queue_free)
		p.play()


## Voice lines never talk over each other: a new one waits for the current one.
func say(n: String) -> void:
	if vo.playing: _vo_queue.append(n)
	else: _speak(n)


func _speak(n: String) -> void:
	cue("vo", n)
	vo.stream = _stream(n)
	vo.play()


func loop(n: String, db: float, fade := 1.0) -> void:
	cue("loop", n, "to %.0f dB over %.1f s" % [db, fade])
	var p: AudioStreamPlayer = loops.get(n)
	if p == null:
		p = AudioStreamPlayer.new()
		var s: AudioStreamWAV = _stream(n).duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate) - 1
		p.stream = s; p.volume_db = -60.0
		p.bus = "City" if n == "amb_city" else ("Music" if n.begins_with("music") else "SFX")
		add_child(p)
		p.play()
		loops[n] = p
	if p.has_meta("tw"): (p.get_meta("tw") as Tween).kill()
	var tw := p.create_tween()
	tw.tween_property(p, "volume_db", db, maxf(fade, 0.01))
	p.set_meta("tw", tw)


func silence() -> void:
	_vo_queue.clear()
	vo.stop()
	lowpass.cutoff_hz = 18000.0
	for p in get_children(): if p.name.begins_with("bed_"): p.queue_free()
	_bed = null
	for p in loops.values(): p.queue_free()
	loops.clear()
