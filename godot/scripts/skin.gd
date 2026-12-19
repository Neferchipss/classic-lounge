extends Node3D
## Puts one material on every mesh below this node (imported GLBs carry no materials of their own).
@export var material: Material


func _ready() -> void:
	for m in find_children("*", "MeshInstance3D", true, false):
		m.material_override = material
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
