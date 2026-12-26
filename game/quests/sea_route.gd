class_name SeaRoute
extends MeshInstance3D
## Routes des quêtes maritimes du joueur, en tirets d'encre sur la mer et sur le parchemin.
## Une croix marque l'arrivée. Elles disent par où passent les navires, pas où ils sont.

const HEIGHT: float = 0.35
const WIDTH: float = 2.6
const DASH: float = 14.0
const GAP: float = 9.0
const CROSS: float = 11.0

var _shown: Array[PackedVector2Array] = []


func show_view(view: PlayerView) -> void:
	var routes: Array[PackedVector2Array] = routes_of(view)
	if routes == _shown:
		return
	_shown = routes
	var points := PackedVector3Array()
	for route: PackedVector2Array in routes:
		for dash: PackedVector2Array in dashes(route):
			_add_stroke(points, dash[0], dash[1])
		for arm: Vector2 in [Vector2.ONE, Vector2(1.0, -1.0)]:
			_add_stroke(points, route[-1] - arm * CROSS / 2.0, route[-1] + arm * CROSS / 2.0)
	mesh = null
	if points.is_empty():
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var drawn := ArrayMesh.new()
	drawn.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = drawn


static func routes_of(view: PlayerView) -> Array[PackedVector2Array]:
	var routes: Array[PackedVector2Array] = []
	for quest: Quest in view.players[view.player_id].quests:
		if quest.route.size() > 1:
			routes.append(quest.route)
	return routes


## Tirets le long de la route : début et fin de chacun. Un tiret s'arrête à chaque coude.
static func dashes(route: PackedVector2Array) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	for index: int in route.size() - 1:
		var length: float = route[index].distance_to(route[index + 1])
		var way: Vector2 = route[index].direction_to(route[index + 1])
		var from: float = 0.0
		while from < length:
			found.append(PackedVector2Array([
				route[index] + way * from, route[index] + way * minf(from + DASH, length)
			]))
			from += DASH + GAP
	return found


func _add_stroke(points: PackedVector3Array, from: Vector2, to: Vector2) -> void:
	var side: Vector2 = from.direction_to(to).orthogonal() * WIDTH / 2.0
	for corner: Vector2 in [from - side, from + side, to + side, from - side, to + side, to - side]:
		points.append(MapSpace.to_scene(corner) + Vector3.UP * HEIGHT)
