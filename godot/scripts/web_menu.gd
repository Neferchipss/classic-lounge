class_name WebMenu extends CanvasLayer
## Browser build only: start screen (browsers need a click before sound or VR) and one "hold to act" button for mouse and touch.
signal begin
signal enter_vr
signal again
const ACT := {"step_inside": "Hold to step inside", "ascend": "Hold to press the button", "toast": "Hold to make the toast"}
const CREAM := Color(1.0, 0.95, 0.86)
var start := VBoxContainer.new()
var shade := ColorRect.new()
var vr := Button.new()
var go := Button.new()
var retry := Button.new()
var note := Label.new()
var act := Button.new()
var holding := false
var headset := false                       # there is one to enter
var busy := true                           # still loading: no way in yet, else the guest stands in a half-loaded Paris


func _ready() -> void:
	var font: Font = load("res://assets/fonts/PlayfairDisplay.ttf")
	shade.color = Color(0.08, 0.03, 0.03, 0.62)
	add_child(shade)
	start.alignment = BoxContainer.ALIGNMENT_CENTER
	start.add_theme_constant_override("separation", 18)
	add_child(start)
	var title := Label.new()
	title.text = "An Evening Above Paris"
	_style(title, font, 54)
	start.add_child(title)
	note.text = "Drag to look around. Sound on."
	_style(note, font, 24)
	start.add_child(note)
	for b in [go, vr, retry]:
		_style(b, font, 30)
		b.custom_minimum_size = Vector2(320, 66)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		start.add_child(b)
	go.text = "Begin"
	vr.text = "Enter VR"
	vr.visible = false
	retry.text = "Try again"; retry.visible = false
	retry.pressed.connect(func(): retry.hide(); note.text = "Preparing your evening..."; again.emit())
	go.pressed.connect(func(): begin.emit())
	vr.pressed.connect(func(): enter_vr.emit())
	_style(act, font, 28)
	act.custom_minimum_size = Vector2(400, 70)
	act.visible = false
	act.button_down.connect(func(): holding = true)
	act.button_up.connect(func(): holding = false)
	add_child(act)
	get_viewport().size_changed.connect(_fit)
	_fit()
	await get_tree().process_frame       # label heights are only known after the first layout
	_fit()


func _style(c: Control, font: Font, size: int) -> void:
	c.add_theme_font_override("font", font)
	c.add_theme_font_size_override("font_size", size)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: c.add_theme_color_override(k, CREAM)
	if c is Label:
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c.custom_minimum_size.x = 640
	else:
		for e in [["normal", 0.75], ["hover", 0.95], ["pressed", 1.0], ["focus", 0.0]]:
			var s := StyleBoxFlat.new()
			s.bg_color = Color(0.42, 0.14, 0.07, e[1])
			s.set_corner_radius_all(10)
			s.set_content_margin_all(12)
			c.add_theme_stylebox_override(e[0], s)


func _fit() -> void:
	var px := Vector2(get_viewport().get_visible_rect().size)
	var k := maxf(minf(px.x / 720.0, px.y / 640.0), 0.2)
	scale = Vector2(k, k)
	var v := px / k
	shade.size = v
	start.position = Vector2(v.x * 0.5 - 330, 0)
	start.size = Vector2(660, v.y)
	act.position = Vector2(v.x * 0.5 - 200, v.y - 100)


func show_start(on: bool) -> void:
	start.visible = on
	shade.visible = on
	holding = false


func preparing(on: bool) -> void:
	note.text = "Preparing your evening..." if on else "Drag to look around. Sound on."
	busy = on; go.visible = not on; vr.visible = headset and not on
	shade.color.a = 1.0 if on else 0.62


## The connection dropped while loading.
func trouble() -> void:
	note.text = "The connection dropped. Please check the Wi-Fi."
	retry.show()


func show_act(id: String) -> void:
	act.visible = ACT.has(id)
	if act.visible: act.text = ACT[id]
	else: holding = false
