class_name Sea
extends MeshInstance3D
## La mer. Purement visuelle : toute la zone hors des terres est navigable.


func show_shore(shore: ShoreMap) -> void:
	var material: ShaderMaterial = mesh.surface_get_material(0)
	material.set_shader_parameter(&"shore", shore.texture())
	material.set_shader_parameter(&"shore_area", Vector4(
		shore.area.position.x, shore.area.position.y, shore.area.size.x, shore.area.size.y
	))
	material.set_shader_parameter(&"shore_reach", ShoreMap.REACH)
	material.set_shader_parameter(&"shore_cell", ShoreMap.CELL_SIZE)
