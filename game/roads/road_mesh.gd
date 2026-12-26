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
## Au-dessus du sol, qui ne perce donc pas la chaussée là où il change de pente.
const THICKNESS: float = 0.04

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
	surface.material_override = _material_of(PAVINGS[faction])
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return surface


static func _add_point(tool: SurfaceTool, corner: Vector2i, edge: float, ground: Callable) -> void:
	var point: Vector2 = Vector2(corner) * RoadNetwork.CELL
	tool.set_uv(Vector2(edge, 0.0))
	tool.add_vertex(MapSpace.to_scene(point) + Vector3.UP * _height_of(corner, edge, ground))


static func _height_of(corner: Vector2i, edge: float, ground: Callable) -> float:
	var height: float = maxf(ground.call(Vector2(corner) * RoadNetwork.CELL) as float, 0.0)
	return height + THICKNESS + CAMBER * smoothstep(0.0, -RoadNetwork.HALF_WIDTH, edge)


## Hauteur de la chaussée en ce point, ou -INF à côté.
static func height_at(network: RoadNetwork, ground: Callable, point: Vector2) -> float:
	var place: Vector2 = point / RoadNetwork.CELL
	var corner := Vector2i(place.floor())
	var edges: Array[float] = []
	for index: int in 4:
		edges.append(network.edge_of(corner + Vector2i(index % 2, index / 2)))
	if edges.min() >= RoadNetwork.SHOULDER:
		return -INF
	var heights: Array[float] = []
	for index: int in 4:
		heights.append(_height_of(corner + Vector2i(index % 2, index / 2), edges[index], ground))
	return IslandMesh.triangle_height(
		heights[0], heights[1], heights[2], heights[3], place - Vector2(corner)
	)


static func _material_of(paving: int) -> ShaderMaterial:
	if not _materials.has(paving):
		_materials[paving] = MATERIAL.duplicate()
		_materials[paving].set_shader_parameter(&"paving", paving)
	return _materials[paving]
