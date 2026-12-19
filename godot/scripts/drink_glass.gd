class_name DrinkGlass extends Node3D
## Martini glass with a drink that stays level and swings when the hand moves.
const SIZE := 1.15             # 1 = the real IKEA glass (17 cm). The grip in hand.json is solved for this size
const BOWL_START := 0.092 * SIZE      # height where the stem opens into the bowl: what the fingers hold on to
const LEVEL := 0.1555          # surface of the drink when still
const MOST := 0.17             # steepest slosh (slope), keeps it inside the rim
@export var stain := Color(0.95, 0.80, 0.30)
var _drink: ShaderMaterial
var _swing := Vector2.ZERO     # slope of the surface, world x and z
var _speed := Vector2.ZERO
var _was := Vector3.ZERO
var _vel := Vector3.ZERO
var _fresh := true


func _ready() -> void:
	var env: Texture2D = load("res://assets/world/probes/cabin.res")
	var m: Node3D = (load("res://assets/glass/martini.glb") as PackedScene).instantiate()
	m.scale = Vector3.ONE * SIZE
	add_child(m)
	var glass: MeshInstance3D = m.find_child("Glass"); var drink: MeshInstance3D = m.find_child("Drink")
	glass.material_override = _mat("drink_glass", env, {"bowl_from": 0.1135, "bowl_to": 0.1717}, 2)
	_drink = _mat("drink", env, {"stain": stain, "level": LEVEL, "own_light": 0.10}, 0)
	drink.material_override = _drink
	for i in [glass, drink]: i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _mat(shader: String, env: Texture2D, par: Dictionary, order: int) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % shader); m.render_priority = order
	m.set_shader_parameter("env", env)
	for k in par: m.set_shader_parameter(k, par[k])
	return m


## The toast: some of the drink has jumped out, the rest swings hard. fill() puts it back.
func spill() -> void:
	_speed += Vector2(-2.4 if stain.g > 0.5 else 2.4, 0.6)
	create_tween().tween_method(func(l): _drink.set_shader_parameter("level", l), LEVEL, LEVEL - 0.011, 0.35)
func fill() -> void: _drink.set_shader_parameter("level", LEVEL)


## A damped pendulum pushed by how the glass is accelerated. pos is measured inside the lift (room = how the lift is turned), so the ride itself does not stir it.
func slosh(dt: float, pos: Vector3, room := Basis()) -> void:
	dt = clampf(dt, 0.001, 0.034)
	if _fresh: _was = pos; _vel = Vector3.ZERO; _fresh = false
	var v := (pos - _was) / dt
	if v.length() > 6.0: v = Vector3.ZERO          # jumped, not moved
	var push := (v - _vel) / dt
	_was = pos; _vel = v
	_speed += (Vector2(push.x, push.z).limit_length(12.0) * 4.0 - _swing * 190.0 - _speed * 3.2) * dt
	_swing += _speed * dt
	if _swing.length() > MOST: _swing = _swing.limit_length(MOST); _speed *= 0.6
	var up := global_basis.orthonormalized().inverse() * (room * Vector3(_swing.x, 1.0, _swing.y)).normalized()
	_drink.set_shader_parameter("surface_up", up)
