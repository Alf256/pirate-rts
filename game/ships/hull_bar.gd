class_name HullBar
extends MeshInstance3D

var _max_hull: float = Balance.new().max_hull


func show_hull(hull: float) -> void:
	visible = hull > 0.0
	set_instance_shader_parameter(&"ratio", clampf(hull / _max_hull, 0.0, 1.0))
