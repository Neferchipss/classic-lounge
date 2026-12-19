class_name RideFeel extends Node
## Rumble, passing beams and a trembling cabin while the lift moves. Only the cabin and the button move, by millimetres: the guest's view is never touched, that would make them ill.
## Everything is set in data/ride_feel.json. Test switches: --calm (a quarter of the movement, no buzz), --nofeel (off).
signal buzz(strength: float, seconds: float)
var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/ride_feel.json"))
var off := "--nofeel" in Director.args()
var force: float = float(cfg.strength) * (0.25 if "--calm" in Director.args() else 1.0)
var shaken := Vector3.ZERO                 # where the cabin is pushed to right now, metres (for tests)
var _parts: Array[Node3D] = []
var _rest: Array[Vector3] = []
var _hit := 0.0                            # mm, the last jolt
var _since := 9.0                          # seconds since it
var _clock := 0.0
var _next := 0
var _stopping := false
var _take := {}
var _windy := false


func setup(parts: Array[Node3D]) -> void:
	_parts = parts
	for p in parts: _rest.append(p.position)


func reset() -> void:
	for k in _parts.size(): _parts[k].position = _rest[k]
	_hit = 0.0; _since = 9.0; _next = 0; _stopping = false; _windy = false; shaken = Vector3.ZERO


func start() -> void:
	if off: return
	_next = 0; _stopping = false; _windy = false
	_event(cfg.start)
	if cfg.sounds: Sfx.loop(cfg.rumble.sound, cfg.rumble.db, 3.0)


func arrive() -> void:
	if off: return
	_event(cfg.arrive)
	if _windy and cfg.sounds: Sfx.loop(cfg.wind.sound, -60.0, 3.0)


func _event(e: Dictionary) -> void:
	var s: String = e.sound
	if ResourceLoader.exists("res://assets/audio/%s_1.wav" % s):
		var n: int = _take.get(s, 0) + 1
		if not ResourceLoader.exists("res://assets/audio/%s_%d.wav" % [s, n]): n = 1
		_take[s] = n; s += "_%d" % n
	if cfg.sounds: Sfx.play(s, e.db)      # off: the sound team's ride track already has it all (17 Dec)
	_hit = e.shake; _since = 0.0
	if e.buzz > 0.0 and not "--calm" in Director.args(): buzz.emit(e.buzz, 0.12 + 0.25 * e.buzz)


## speed = share of full speed, left = seconds until the lift stands still
func tick(dt: float, riding: bool, height: float, speed: float, left: float) -> void:
	if off or (not riding and _since > 2.0): return
	_clock += dt; _since += dt
	if riding:
		while _next < cfg.passing.size() and height >= cfg.passing[_next].at: _event(cfg.passing[_next]); _next += 1
		if not _windy and height >= cfg.wind.from: _windy = true; if cfg.sounds: Sfx.loop(cfg.wind.sound, cfg.wind.db, 10.0)
		if not _stopping and left <= cfg.stop.before_end: _stopping = true; if cfg.sounds: Sfx.loop(cfg.rumble.sound, -60.0, left); Sfx.play(cfg.stop.sound, cfg.stop.db)
	var c := _clock * TAU
	var hum: float = (cfg.rumble.shake as float) * speed if riding else 0.0
	var ring := _hit * exp(-_since * 4.5) if _since < 2.0 else 0.0
	shaken = (Vector3(sin(c * 7.3) + 0.5 * sin(c * 12.1), 0.7 * sin(c * 9.7) + 0.5 * sin(c * 15.3), sin(c * 8.1 + 1.0) + 0.5 * sin(c * 13.7)) * hum * 0.5
		+ Vector3(0.45 * sin(_since * TAU * 6.0), -sin(_since * TAU * 4.5), 0.35 * sin(_since * TAU * 7.0)) * ring) * 0.001 * force
	if not riding and _since >= 2.0: shaken = Vector3.ZERO
	for k in _parts.size(): _parts[k].position = _rest[k] + shaken
