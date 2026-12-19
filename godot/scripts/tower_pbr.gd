extends Node3D
## Gives every surface of the textured tower its game material, by the material name that comes from Blender.
const DIR := "res://assets/materials/tower/"
@export var sub := ""                      # "Hall/" or "Cabin/": the baked versions
static var _cache := {}


func _ready() -> void:
	for m in find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in m.mesh.get_surface_count():
			if m.get_surface_override_material(s): Director.lighter(m.get_surface_override_material(s)); continue      # a part that brought its own (baked hall)
			var near := Director.small() and sub == "" and Backdrop.stays(m.name)      # stays real when the far world becomes a picture
			var n: String = sub + m.mesh.surface_get_material(s).resource_name
			var key := n + ("|near" if near else "")
			if not _cache.has(key):
				_cache[key] = Director.lighter(load(DIR + n + ".tres"))
				if near: _cache[key] = _cache[key].duplicate(); _cache[key].set_shader_parameter("stay", 1.0)
			m.set_surface_override_material(s, _cache[key])
