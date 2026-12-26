class_name RoadMesh
extends RefCounted
## Chaussée posée sur le relief du sol, pavée à la façon de chaque camp.

const MATERIAL: ShaderMaterial = preload("res://game/roads/road.tres")
## Rang de chaque revêtement dans `assets/roads/paving.webp`.
const PAVINGS: Dictionary[int, int] = {
	Faction.FRENCH: 0, Faction.SPANISH: 1, Faction.PIRATE: 2, Faction.ENGLISH: 0,
}
## Le milieu de la chaussée est un peu bombé.
const CAMBER: float = 0.05

static var _materials: Dictionary[int, ShaderMaterial] = {}


## `ground` donne la hauteur du sol en un point de la carte.
static func build(network: RoadNetwork, ground: Callable, faction: int) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ranks: Dictionary[Vector2i, int] = {}
	for corner: Vector2i in network.corners():
		var square: Array[Vector2i] = [
			corner, corner + Vector2i(1, 0), corner + Vector2i(0, 1), corner + Vector2i(1, 1),
		]
		if square.all(
			func(point: Vector2i) -> bool: return network.edge_of(point) >= RoadNetwork.SHOULDER
		):
			continue
		for point: Vector2i in square:
			if point not in ranks:
				ranks[point] = ranks.size()
				_add_point(tool, point, network.edge_of(point), ground)
		for index: int in [0, 1, 2, 1, 3, 2]:
			tool.add_index(ranks[square[index]])
	tool.generate_normals()
	var surface := MeshInstance3D.new()
	surface.mesh = tool.commit()
	surface.material_override = material_of(faction)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return surface


static func _add_point(tool: SurfaceTool, corner: Vector2i, edge: float, ground: Callable) -> void:
	var point: Vector2 = Vector2(corner) * RoadNetwork.CELL
	var height: float = maxf(ground.call(point) as float, 0.0)
	height += CAMBER * smoothstep(0.0, -RoadNetwork.HALF_WIDTH, edge)
	tool.set_uv(Vector2(edge, 0.0))
	tool.add_vertex(MapSpace.to_scene(point) + Vector3.UP * height)


static func material_of(faction: int) -> ShaderMaterial:
	var paving: int = PAVINGS[faction]
	if not _materials.has(paving):
		_materials[paving] = MATERIAL.duplicate()
		_materials[paving].set_shader_parameter(&"paving", paving)
	return _materials[paving]
