class_name RoadMesh
extends RefCounted
## Chaussée posée sur le relief du sol, pavée à la façon de chaque camp.

const MATERIAL: ShaderMaterial = preload("res://game/roads/road.tres")
## Le sentier des Indigènes n'est pas pavé.
const TRAIL: ShaderMaterial = preload("res://game/roads/trail.tres")
## Rang de chaque revêtement dans `assets/roads/paving.webp`.
const PAVINGS: Dictionary[int, int] = {
	Faction.FRENCH: 0, Faction.SPANISH: 1, Faction.PIRATE: 2, Faction.ENGLISH: 0,
}
## Le milieu de la chaussée est un peu bombé, sauf chez les pirates et les Indigènes.
const CAMBER: float = 0.05
## Ce que ces planches, presque enfoncées dans la terre, ajoutent sous une roue.
const PLANK: float = 0.015
## Au-dessus du sol, qui ne perce donc pas la chaussée là où il change de pente. Rien n'est
## rapproché de la caméra : ce qui roule ou marche dessus reste entier.
const THICKNESS: float = 0.04

static var _trail: ShaderMaterial
static var _materials: Dictionary[int, ShaderMaterial] = {}


## `ground` donne la hauteur du sol en un point de la carte.
static func build(network: RoadNetwork, ground: Callable) -> MeshInstance3D:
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
				_add_point(tool, point, network, ground)
		for index: int in [0, 1, 2, 1, 3, 2]:
			tool.add_index(ranks[square[index]])
	tool.generate_normals()
	var surface := MeshInstance3D.new()
	surface.mesh = tool.commit()
	surface.material_override = (
		trail_material() if network is TrailNetwork
		else TRAIL if network.faction == Faction.ISLANDER
		else _material_of(PAVINGS[network.faction])
	)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return surface


static func _add_point(
	tool: SurfaceTool, corner: Vector2i, network: RoadNetwork, ground: Callable
) -> void:
	var point: Vector2 = Vector2(corner) * RoadNetwork.CELL
	tool.set_uv(Vector2(network.edge_of(corner), 0.0))
	tool.add_vertex(MapSpace.to_scene(point) + Vector3.UP * _height_of(corner, network, ground))


static func _height_of(corner: Vector2i, network: RoadNetwork, ground: Callable) -> float:
	var height: float = maxf(ground.call(Vector2(corner) * RoadNetwork.CELL) as float, 0.0) + THICKNESS
	if network.faction in [Faction.PIRATE, Faction.ISLANDER]:
		return height
	return height + CAMBER * smoothstep(0.0, -RoadNetwork.HALF_WIDTH, network.edge_of(corner))


## Hauteur de la chaussée en ce point, sous ses planches, ou -INF à côté.
static func height_at(network: RoadNetwork, ground: Callable, point: Vector2) -> float:
	var place: Vector2 = point / RoadNetwork.CELL
	var corner := Vector2i(place.floor())
	var is_beside: bool = true
	for index: int in 4:
		var edge: float = network.edge_of(corner + Vector2i(index % 2, index / 2))
		is_beside = is_beside and edge >= RoadNetwork.SHOULDER
	if is_beside:
		return -INF
	var heights: Array[float] = []
	for index: int in 4:
		heights.append(_height_of(corner + Vector2i(index % 2, index / 2), network, ground))
	return IslandMesh.triangle_height(
		heights[0], heights[1], heights[2], heights[3], place - Vector2(corner)
	)


## Hauteur où une roue ou un pied se pose, ou -INF à côté.
static func tread_at(network: RoadNetwork, ground: Callable, point: Vector2) -> float:
	return height_at(network, ground, point) + (PLANK if network.faction == Faction.PIRATE else 0.0)


static func trail_material() -> ShaderMaterial:
	if _trail == null:
		_trail = MATERIAL.duplicate()
		_trail.set_shader_parameter(&"paving", PAVINGS[Faction.PIRATE])
		_trail.set_shader_parameter(&"is_trail", true)
		# Dessiné avant la route : les pavés restent dessus là où ils se croisent.
		_trail.render_priority = -1
	return _trail


static func _material_of(paving: int) -> ShaderMaterial:
	if not _materials.has(paving):
		_materials[paving] = MATERIAL.duplicate()
		_materials[paving].set_shader_parameter(&"paving", paving)
	return _materials[paving]
