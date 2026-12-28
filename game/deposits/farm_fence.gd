class_name FarmFence
extends Node3D
## La clôture d'un domaine, posée travée par travée autour de ce que le joueur y a bâti. Elle suit
## le sol, s'ouvre là où passe une route, et s'arrête à l'eau ou au pied d'une paroi.

const PANELS: Array[PackedScene] = [
	preload("res://assets/models/farm_fence_panel_1.glb"),
	preload("res://assets/models/farm_fence_panel_2.glb"),
	preload("res://assets/models/farm_fence_panel_3.glb"),
	preload("res://assets/models/farm_fence_panel_4.glb"),
]
## Longueur d'une travée dans tools/models/farms.js.
const LENGTH: float = 1.92
## Demi-largeur d'une ouverture.
const HALF_GATE: float = 1.4
## Pas où l'on cherche les routes et l'eau.
const STEP: float = 0.35
## Une travée ne se pose pas plus près du milieu d'une route.
const ROAD_ROOM: float = RoadGround.VERGE + 0.25
## Plus court, un reste de clôture ne tient pas debout.
const SHORTEST: float = 0.5
const DRY: float = 0.12
const STEEPEST: float = 1.1

var _shown: Array = []


## `outline` : le tracé, voir `FarmDomain.outline`. `ways` : les routes et les entrées qui le
## traversent. `ground` donne la hauteur du sol.
func show_around(
	outline: PackedVector2Array, ways: Array[PackedVector2Array], ground: Callable
) -> void:
	# Le sol de chaque angle : il a pu être aplani depuis.
	var shown: Array = [outline, ways] + Array(outline).map(ground)
	if shown == _shown:
		return
	_shown = shown
	var index: int = 0
	for run: PackedVector2Array in _runs_of(outline, ways, ground):
		var length: float = run[0].distance_to(run[1])
		var count: int = maxi(roundi(length / LENGTH), 1)
		for step: int in count:
			_add_panel(
				run[0].lerp(run[1], float(step) / count),
				run[0].lerp(run[1], float(step + 1) / count), index, ground
			)
			index += 1
	# Les travées de trop : elle suit la souris, donc les autres resservent.
	while get_child_count() > index:
		var spare: Node = get_child(-1)
		remove_child(spare)
		spare.queue_free()


## Les bouts droits, d'un angle à l'autre ou jusqu'à une ouverture.
func _runs_of(
	outline: PackedVector2Array, ways: Array[PackedVector2Array], ground: Callable
) -> Array[PackedVector2Array]:
	var runs: Array[PackedVector2Array] = []
	for index: int in outline.size():
		var from: Vector2 = outline[index]
		var to: Vector2 = outline[(index + 1) % outline.size()]
		var gaps: Array[Vector2] = _crossings(from, to, ways)
		var roads: Array[PackedVector2Array] = _beside(from, to, ways)
		var steps: int = maxi(ceili(from.distance_to(to) / STEP), 1)
		var start: int = -1
		for step: int in steps + 1:
			var is_open: bool = step == steps or _is_open(
				from.lerp(to, float(step) / steps), from.lerp(to, float(step + 1) / steps),
				gaps, ground
			) or _is_on_road(from.lerp(to, (step + 0.5) / steps), roads)
			if not is_open and start < 0:
				start = step
			elif is_open and start >= 0:
				var run := PackedVector2Array([
					from.lerp(to, float(start) / steps), from.lerp(to, float(step) / steps)
				])
				if run[0].distance_to(run[1]) >= SHORTEST:
					runs.append(run)
				start = -1
	return runs


func _is_open(from: Vector2, to: Vector2, gaps: Array[Vector2], ground: Callable) -> bool:
	var middle: Vector2 = (from + to) / 2.0
	for gap: Vector2 in gaps:
		if gap.distance_to(middle) < HALF_GATE:
			return true
	var low: float = ground.call(from)
	var high: float = ground.call(to)
	return minf(low, high) < DRY or absf(high - low) > from.distance_to(to) * STEEPEST


## Les bouts de route assez près de cette travée pour qu'elle morde dessus.
static func _beside(
	from: Vector2, to: Vector2, ways: Array[PackedVector2Array]
) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	for way: PackedVector2Array in ways:
		for index: int in way.size() - 1:
			var nearest: PackedVector2Array = Geometry2D.get_closest_points_between_segments(
				from, to, way[index], way[index + 1]
			)
			if nearest[0].distance_to(nearest[1]) < ROAD_ROOM:
				found.append(PackedVector2Array([way[index], way[index + 1]]))
	return found


static func _is_on_road(point: Vector2, roads: Array[PackedVector2Array]) -> bool:
	for road: PackedVector2Array in roads:
		var foot: Vector2 = Geometry2D.get_closest_point_to_segment(point, road[0], road[1])
		if foot.distance_to(point) < ROAD_ROOM:
			return true
	return false


static func _crossings(
	from: Vector2, to: Vector2, ways: Array[PackedVector2Array]
) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for way: PackedVector2Array in ways:
		for index: int in way.size() - 1:
			var spot: Variant = Geometry2D.segment_intersects_segment(
				from, to, way[index], way[index + 1]
			)
			if spot != null:
				found.append(spot as Vector2)
	return found


## Une travée penche avec le terrain, entre ses deux bouts. Le tracé tourne dans le sens qui met
## ses jambes de force dehors.
func _add_panel(to: Vector2, from: Vector2, index: int, ground: Callable) -> void:
	var start: Vector3 = MapSpace.to_scene(from) + Vector3.UP * (ground.call(from) as float)
	var end: Vector3 = MapSpace.to_scene(to) + Vector3.UP * (ground.call(to) as float)
	if index == get_child_count():
		add_child(FactionModels.create(PANELS[index * 7 % PANELS.size()]))
	var panel: Node3D = get_child(index)
	var side: Vector3 = (end - start).cross(Vector3.UP).normalized()
	panel.global_transform = Transform3D(
		# Ses poteaux restent droits.
		Basis((end - start) / LENGTH, Vector3.UP, side), start
	)
