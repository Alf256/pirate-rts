class_name HullBar
extends MeshInstance3D


func show_ratio(ratio: float) -> void:
	visible = ratio > 0.0
	set_instance_shader_parameter(&"ratio", clampf(ratio, 0.0, 1.0))
