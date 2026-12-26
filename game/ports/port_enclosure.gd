class_name PortEnclosure
extends RefCounted
## Tracé de ce qui relie une extension à son port : une cour, les remparts qui la ferment et,
## du côté de la mer, le quai. Tout part des murs du port : rien n'est à côté, rien ne se
## recouvre.

## Quai et rempart d'un port, vus de son centre : vers la mer, vers les terres, de côté.
const PORT_FRONT: float = 1.2
const PORT_BACK: float = 5.3
const PORT_SIDE: float = 4.8
## Dessus du quai d'un port.
const QUAY_HEIGHT: float = 1.36
## Cour d'un entrepôt : ses côtés, puis le mur du fond, vus du centre de l'entrepôt.
const YARD_SIDE: float = 3.5
const YARD_CORNER: float = 1.2
const YARD_BACK: float = 3.4
const YARD_BACK_SIDE: float = 1.7
## Cour d'un chantier naval, vue de son centre : vers la mer, vers les terres, du côté du
## port et de l'autre.
const DOCK_FRONT: float = 2.7
const DOCK_BACK: float = 3.2
const DOCK_NEAR: float = 1.9
const DOCK_FAR: float = 2.5


## Une cour pavée. Entre `from` et `to`, son sol descend du quai jusqu'au terrain ; sans eux,
## elle suit le terrain.
class Court:
	extends RefCounted
	var outline: PackedVector2Array
	var from: PackedVector2Array = []
	var to: PackedVector2Array = []


	static func create(
		p_outline: PackedVector2Array, p_from: PackedVector2Array = [],
		p_to: PackedVector2Array = []
	) -> Court:
		var court := Court.new()
		court.outline = p_outline
		court.from = p_from
		court.to = p_to
		return court


	func is_raised() -> bool:
		return not from.is_empty()


	## Distance au bord, négative dedans.
	func edge_at(point: Vector2) -> float:
		var nearest: float = INF
		for index: int in outline.size():
			nearest = minf(nearest, point.distance_to(Geometry2D.get_closest_point_to_segment(
				point, outline[index - 1], outline[index]
			)))
		return -nearest if Geometry2D.is_point_in_polygon(point, outline) else nearest


	## Hauteur du sol ici, où le terrain est à `ground`.
	func height_at(point: Vector2, ground: float) -> float:
		if not is_raised():
			return ground
		var start: float = _distance_to(point, from)
		var end: float = _distance_to(point, to)
		return maxf(ground, lerpf(QUAY_HEIGHT, ground, smoothstep(0.35, 1.0, start / (start + end))))


	static func _distance_to(point: Vector2, line: PackedVector2Array) -> float:
		return point.distance_to(Geometry2D.get_closest_point_to_segment(point, line[0], line[1]))


var courts: Array[Court] = []
## Remparts, du port vers le bout.
var ramparts: Array[PackedVector2Array] = []
## Bord de quai, l'eau à droite en s'éloignant de son premier point, ou à gauche.
var quay: PackedVector2Array = []


## `sea` et `front` : directions de la mer, au port puis au chantier naval.
static func create(
	building: int, port: Vector2, sea: Vector2, place: Vector2, front: Vector2
) -> PortEnclosure:
	if building == Building.SHIPYARD:
		return _along_the_shore(port, sea, place, front)
	return _inland(port, sea, place)


static func _inland(port: Vector2, sea: Vector2, place: Vector2) -> PortEnclosure:
	var enclosure := PortEnclosure.new()
	var out: Vector2 = (place - port).normalized()
	var across: Vector2 = out.orthogonal()
	var wall: PackedVector2Array = []
	for side: float in [1.0, -1.0]:
		# Les coins du rempart du port, du même côté.
		var corner: Vector2 = port - sea * PORT_BACK + (
			sea.orthogonal() * PORT_SIDE * signf(sea.orthogonal().dot(across) * side)
		)
		var points: PackedVector2Array = [
			corner,
			place + out * YARD_CORNER + across * side * YARD_SIDE,
			place + out * YARD_BACK + across * side * YARD_BACK_SIDE,
		]
		if side < 0.0:
			points.reverse()
		wall.append_array(points)
	enclosure.courts.append(Court.create(wall))
	enclosure.ramparts.append(wall)
	return enclosure


static func _along_the_shore(
	port: Vector2, sea: Vector2, place: Vector2, front: Vector2
) -> PortEnclosure:
	var enclosure := PortEnclosure.new()
	var flank: Vector2 = sea.orthogonal() * signf(sea.orthogonal().dot(place - port))
	var away: Vector2 = front.orthogonal() * signf(front.orthogonal().dot(place - port))
	var port_side: PackedVector2Array = [
		port + sea * PORT_FRONT + flank * PORT_SIDE, port - sea * PORT_BACK + flank * PORT_SIDE,
	]
	var near: PackedVector2Array = [
		place + front * DOCK_FRONT - away * DOCK_NEAR, place - front * DOCK_BACK - away * DOCK_NEAR,
	]
	var far: PackedVector2Array = [
		place + front * DOCK_FRONT + away * DOCK_FAR, place - front * DOCK_BACK + away * DOCK_FAR,
	]
	enclosure.courts.append(Court.create(
		[port_side[0], near[0], near[1], port_side[1]], port_side, near
	))
	enclosure.courts.append(Court.create([near[0], far[0], far[1], near[1]]))
	enclosure.quay = [port_side[0], near[0]]
	enclosure.ramparts.append(PackedVector2Array([port_side[1], near[1], far[1], far[0]]))
	return enclosure


func has_court_at(point: Vector2) -> bool:
	return courts.any(func(court: Court) -> bool: return court.edge_at(point) < 0.0)


## Hauteur du sol de la cour qui passe ici, ou le terrain.
func height_at(point: Vector2, ground: float) -> float:
	var height: float = ground
	for court: Court in courts:
		if court.is_raised() and court.edge_at(point) < 0.3:
			height = maxf(height, court.height_at(point, ground))
	return height
