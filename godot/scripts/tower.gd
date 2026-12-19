class_name Tower extends Node3D
## PC: the whole textured tower. Headset browser and phones: only what can be seen from the lift, with its light stored in the corners (tools/pack_ride_tower); from the square it is a picture (backdrop.gd).
const RIDE := "res://assets/world/ride_tower.scn"


func _ready() -> void:
	if not Director.small() or "--fullshade" in Director.args() or not ResourceLoader.exists(RIDE): add_child(load("res://scenes/world/tower_pbr.tscn").instantiate()); return
	var t: Node3D = load(RIDE).instantiate(); var made := {}
	for p: MeshInstance3D in t.get_children():
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var near: bool = p.get_meta("near"); var key: String = p.get_meta("mat") + str(near)
		if not made.has(key):
			var m: ShaderMaterial = load(p.get_meta("mat")).duplicate()
			if p.get_meta("baked"): m = Director.lighter(m)
			else: m.shader = load("res://shaders/tower_ride.gdshader"); m.render_priority = -20; m.set_shader_parameter("stay", float(near))
			made[key] = m
		p.material_override = made[key]
	add_child(t)
