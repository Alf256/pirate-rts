class_name Sea
extends MeshInstance3D
## La mer. Purement visuelle : toute la zone hors des terres est navigable.


func show_shore(shore: ShoreMap) -> void:
	var material: ShaderMaterial = mesh.surface_get_material(0)
	shore.show_on(material)
	material.set_shader_parameter(&"shore_cell", ShoreMap.CELL_SIZE)
