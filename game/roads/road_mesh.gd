class_name RoadMesh
extends RefCounted
## Ruban de terre qui suit le relief du sol.

const MATERIAL: ShaderMaterial = preload("res://game/roads/road.tres")
const HALF_WIDTH: float = 1.5
## Distance entre deux rangées de points, et points d'un bord à l'autre.
const STEP: float = 0.75
const ACROSS: int = 5


## `ground` donne la hauteur du sol en un point de la carte.
static func build(road: PackedVector2Array, ground: Callable) -> MeshInstance3D:
	var points: PackedVector2Array = spread(road, STEP)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in points.size():
		var ahead: Vector2 = (
			points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]
		).normalized()
		for column: int in ACROSS:
			var share: float = column * 2.0 / (ACROSS - 1) - 1.0
			var point: Vector2 = points[index] + ahead.orthogonal() * share * HALF_WIDTH
			tool.set_uv(Vector2(share, index * STEP))
			tool.add_vertex(
				MapSpace.to_scene(point) + Vector3.UP * maxf(ground.call(point) as float, 0.0)
			)
	for index: int in points.size() - 1:
		for column: int in ACROSS - 1:
			var corner: int = index * ACROSS + column
			for offset: int in [0, 1, ACROSS, 1, ACROSS + 1, ACROSS]:
				tool.add_index(corner + offset)
	tool.generate_normals()
	var ribbon := MeshInstance3D.new()
	ribbon.mesh = tool.commit()
	ribbon.material_override = MATERIAL
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ribbon


## La même route, avec un point tous les `step`.
static func spread(road: PackedVector2Array, step: float) -> PackedVector2Array:
	var points: PackedVector2Array = [road[0]]
	for index: int in range(1, road.size()):
		while points[-1].distance_to(road[index]) > step:
			points.append(points[-1].move_toward(road[index], step))
	points.append(road[-1])
	return points
