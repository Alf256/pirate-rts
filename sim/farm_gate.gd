class_name FarmGate
extends RefCounted
## L'ouverture dans la clôture d'un champ, d'une plantation ou d'un camp de trappeurs. Le modèle
## tourne d'un quart de tour à la fois pour la présenter au port, et la route y finit.

## Moitié de la clôture dans tools/models/farms.js. L'ouverture est dans son côté +y.
const FENCE: Vector2 = Vector2(6.2, 5.2)
## Du milieu du gisement au milieu de l'ouverture.
const OPENING: Vector2 = Vector2(1.8, 5.2)
## La petite place où finit une route touche l'ouverture sans mordre sur la clôture.
const ROOM: float = 1.2
## Ce qui reste libre devant l'ouverture, pour les manœuvres d'une charrette.
const APPROACH: float = 6.0
const BLOCKED: float = 10.0


## Quart de tour du modèle : son ouverture regarde le port, ou un côté voisin si le sol
## manque de ce côté-là, ou si la cour ou le blé le prend, `taken`. `SeaMap.gate_turn` le retient.
static func find_turn(
	map: SeaMap, deposit: Deposit, port: Vector2, taken: PackedVector2Array = []
) -> float:
	var to_port: float = deposit.position.angle_to_point(port)
	var best: float = 0.0
	var least: float = INF
	for quarter: int in 4:
		var turn: float = quarter * PI / 2.0
		var cost: float = absf(angle_difference(turn + PI / 2.0, to_port))
		if _is_blocked(map, _door(deposit, turn)):
			cost += BLOCKED
		if _is_taken(Vector2.DOWN.rotated(turn), taken):
			cost += BLOCKED * 2.0
		if cost < least:
			least = cost
			best = turn
	return best


## L'ouverture, puis les côtés libres, au cas où rien ne mène à elle : la route s'arrête
## alors au pied de la clôture.
static func doors(deposit: Deposit, turn: float, taken: PackedVector2Array) -> Array[Doorway]:
	var found: Array[Doorway] = [_door(deposit, turn)]
	for side: float in [PI / 2.0, -PI / 2.0, PI]:
		var outward: Vector2 = Vector2.DOWN.rotated(side)
		if _is_taken(outward.rotated(turn), taken):
			continue
		var reach: float = absf(outward.dot(FENCE)) + ROOM
		found.append(Doorway.create(deposit.position, outward.rotated(turn), reach))
	return found


static func _is_taken(side: Vector2, taken: PackedVector2Array) -> bool:
	for other: Vector2 in taken:
		if side.dot(other) > 0.7:
			return true
	return false


## Ce qu'une route contourne : x et y, puis le rayon.
static func walls(deposit: Deposit, turn: float) -> PackedVector3Array:
	var center: Vector2 = deposit.position
	var found: PackedVector3Array = [Vector3(center.x, center.y, FENCE.x + RoadGround.VERGE)]
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		var place: Vector2 = center + (corner * (FENCE - Vector2.ONE * ROOM)).rotated(turn)
		found.append(Vector3(place.x, place.y, ROOM * sqrt(2.0) + RoadGround.VERGE))
	return found


static func _door(deposit: Deposit, turn: float) -> Doorway:
	var door := Doorway.new()
	door.outward = Vector2.DOWN.rotated(turn)
	door.place = deposit.position + OPENING.rotated(turn) + door.outward * ROOM
	return door


static func _is_blocked(map: SeaMap, door: Doorway) -> bool:
	if map.islands.is_empty():
		return false
	var before: float = map.height_at(door.place)
	for step: int in range(1, int(APPROACH) + 1):
		var height: float = map.height_at(door.step_out(step))
		if height <= 0.0 or absf(height - before) > RoadGround.STEEPEST:
			return true
		before = height
	return false
