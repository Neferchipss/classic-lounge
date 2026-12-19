class_name Opening extends Node3D
## Storyboard 01 and 02: Paris from the air with the title, then the Terms & Conditions on black. Placed by the director, hidden for the rest of the evening.
## Wording of the second screen: res://data/terms.txt (plain text, long lines wrap by themselves).
const FROM := Vector3(-575, 166, -312)     # the guest's eyes: over the Seine, downstream of the tower
const TO := Vector3(-505, 156, -272)
const LOOK := 103.0                        # degrees clockwise from the river view; the tower stands right of the middle
const PITCH := -0.075
const FOV := 45.0                          # flat screen only
const SUN_TURN := 140.0                    # the sunset is moved behind the tower for this one picture
const XR_DRIFT := 0.35                     # headset: only this part of the glide
const CREAM := Color(1.0, 0.97, 0.91)
const BUILDINGS := "res://scenes/world/city.tscn"      # real buildings under the dots: from out here the dots alone have gaps. Not in the browser build.
var title := _text("STEP INTO THE\nWORLD OF LOUNGE", 138)
var head := _text("TERMS & CONDITIONS", 130)
var body := _text("", 86)
var buildings: Node3D


func _ready() -> void:
	body.text = FileAccess.get_file_as_string("res://data/terms.txt").strip_edges()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; body.width = 1350
	head.render_priority = 127; body.render_priority = 127      # in front of the black
	for l in [title, head, body]: add_child(l); _alpha(0.0, l)
	if not ResourceLoader.exists(BUILDINGS): return
	buildings = load(BUILDINGS).instantiate(); buildings.position.y = -0.6; buildings.hide()
	add_child(buildings); buildings.top_level = true


func _text(s: String, size: int) -> Label3D:
	var l := Label3D.new(); l.text = s; l.font = load("res://assets/fonts/PlayfairDisplay.ttf"); l.font_size = size; l.pixel_size = 0.0016
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.vertical_alignment = VERTICAL_ALIGNMENT_TOP; l.modulate = CREAM
	l.outline_size = 0; l.no_depth_test = true; l.render_priority = 20; l.double_sided = false; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return l


func _alpha(a: float, l: Label3D) -> void: l.modulate.a = a; l.visible = a > 0.004


static func yaw() -> float: return -deg_to_rad(LOOK)


## Where the guest's feet are, k = 0..1 along the glide.
static func feet(k: float, xr: bool) -> Vector3: return FROM.lerp(TO, k * (XR_DRIFT if xr else 1.0)) - Vector3(0, 1.66, 0)


const CLOUD := "res://assets/world/cloud_aerial"      # PC only: Paris of the first shot as coloured dots (aerial_cloud/DESIGN_NOTE.md)
var cloud: CityCloud


func set_air(on: bool) -> void:
	if on: load_cloud()
	if cloud: cloud.visible = on
	if buildings: buildings.visible = on and cloud == null


func load_cloud() -> void:
	if cloud or Director.small() or OS.has_feature("web") or not FileAccess.file_exists(CLOUD + "/city_index.json"): return
	cloud = CityCloud.new(); cloud.folder = CLOUD; add_child(cloud); cloud.top_level = true; cloud.global_transform = Transform3D.IDENTITY


func drop_cloud() -> void:
	if cloud: cloud.queue_free(); cloud = null


## Hangs the words in front of the guest: 3 m away, turned to the eyes. Places are degrees left and up from straight ahead, for the top left corner.
func follow(eye: Vector3) -> void:
	global_position = eye; global_rotation = Vector3(0, yaw(), 0)
	_hang(title, 30.0, 4.5); _hang(head, 21.0, 8.0); _hang(body, 21.0, 1.6)


func _hang(l: Label3D, left: float, up: float) -> void:
	l.position = Vector3(-tan(deg_to_rad(left)), tan(deg_to_rad(up)), -1.0) * 3.0


func show_title(a: float) -> void: _alpha(a, title)
func show_terms(a: float) -> void: _alpha(a, head); _alpha(a, body)
