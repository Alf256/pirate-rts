class_name TrapperCamp
extends RefCounted
## Un camp de trappeurs et ceux qui y vivent : le troupeau d'à côté, les places où ils
## s'occupent, et les chemins qui passent par l'ouverture de la clôture. Quand une bête est prise,
## deux d'entre eux vont la chercher (`Hunt`). C'est un décor.

## Ils longent la clôture d'aussi près, et tirent une bête au moins aussi loin d'elle.
const ASIDE: float = 0.8
const CLEAR_OF_FENCE: float = 1.6
## Devant l'ouverture.
const DOORSTEP: float = 0.8
## La charrette attend devant l'ouverture, la mule au bout de la route : la tête de la mule, ce
## que l'attelage tient de pas (`STEP`), sa demi-largeur, et d'où une route est bien celle du
## camp. On la contourne d'un peu plus loin, et on ne tire pas de bête contre elle.
const CART_HEAD: float = 0.35
const CART_STEPS: int = 6
const CART_HALF: float = 0.65
const ROAD_REACH: float = 4.0
const ROUND_CART: float = 0.3
const CLEAR_OF_CART: float = 1.6
## Le second reste en arrière du tireur, sur un côté, ou à sa hauteur si la charrette gêne.
const MATE_PLACES: Array[Vector2] = [
	Vector2(-0.9, 1.0), Vector2(-0.9, -1.0), Vector2(0.0, 1.1), Vector2(0.0, -1.1),
	Vector2(0.9, 1.1), Vector2(0.9, -1.1),
]
## Écart entre deux trappeurs occupés au camp, et place qu'il leur faut.
const POST_GAP: float = 1.25
const POST_ROOM: float = 0.4
const POST_REACH: int = 4
const DRY: float = 0.25
const STEP: float = 0.5
## Ils chassent deux par deux, chacun leur tour.
const PAIR: int = 2

## Le chemin de la maison, ou null.
var path: FarmPath
var herd: Herd
var hunt: Hunt

var _stage: Node3D
var _ground: Callable
var _middle: Vector2
## La clôture, sans creux, puis son ouverture : un point dehors, un dedans.
var _fence: PackedVector2Array = []
var _bypass: PackedVector2Array = []
var _gate: PackedVector2Array = []
var _roads: Array[PackedVector2Array] = []
## Le bout de route où attend la charrette, et la place qu'elle y prend.
var _tail: PackedVector2Array = []
var _cart: PackedVector2Array = []
var _trappers: Array[Trapper] = []
var _turn: int = 0
var _posts: PackedVector2Array = []


## `stage` : le nœud qui porte ce qu'ils posent au sol. `middle` : leur ouvrage.
static func create(stage: Node3D, middle: Vector2, ground: Callable) -> TrapperCamp:
	var camp := TrapperCamp.new()
	camp._stage = stage
	camp._middle = middle
	camp._ground = ground
	return camp


## Un camp sans porte garde ses trappeurs.
func enclose(domain: FarmDomain, roads: Array[PackedVector2Array]) -> void:
	var outline: PackedVector2Array = domain.outline()
	if outline == _fence and roads == _roads:
		return
	_roads = roads
	_fence = outline
	_bypass = Geometry2D.offset_polygon(_fence, ASIDE, Geometry2D.JOIN_MITER)[0]
	_gate = []
	_tail = []
	_cart = []
	if domain.ways().is_empty():
		return
	var way: PackedVector2Array = domain.ways()[0]
	_gate = [way[0] + way[1].direction_to(way[0]) * DOORSTEP, way[1]]
	_park_cart(roads)


## La charrette attend au bout de la route de ce camp, dans son axe.
func _park_cart(roads: Array[PackedVector2Array]) -> void:
	_tail = []
	_cart = []
	var nearest: float = ROAD_REACH
	for road: PackedVector2Array in roads:
		for end: int in [0, -1]:
			if road.size() < 2 or road[end].distance_to(_gate[0]) >= nearest:
				continue
			nearest = road[end].distance_to(_gate[0])
			_tail = road.duplicate()
			if end == -1:
				_tail.reverse()
	if _tail.is_empty():
		return
	_tail = _stretch(_tail)
	_cart = Geometry2D.offset_polyline(_tail, CART_HALF, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT)[0]


## Le bout de cette route où elle se tient, en points réguliers, du plus près au plus loin.
func _stretch(road: PackedVector2Array) -> PackedVector2Array:
	# La mule s'arrête au bout de la route, la tête un peu plus loin.
	var points: PackedVector2Array = [road[0] + road[1].direction_to(road[0]) * CART_HEAD]
	var walked: float = 0.0
	for index: int in road.size() - 1:
		var length: float = road[index].distance_to(road[index + 1])
		while walked < length and points.size() <= CART_STEPS:
			points.append(road[index].lerp(road[index + 1], walked / length))
			walked += STEP
		walked -= length
	return points


func hire(trapper: Trapper) -> void:
	_trappers.append(trapper)


func add(node: Node3D) -> void:
	_stage.add_child(node)


func on_ground(place: Vector2) -> Vector3:
	return MapSpace.to_scene(place) + Vector3.UP * maxf(_ground.call(place) as float, 0.0)


## Où ce trappeur s'occupe quand il ne chasse pas.
func post(rank: int) -> Vector2:
	while _posts.size() <= rank:
		_posts.append(_free_post())
	return _posts[rank]


## La maison a changé : leurs places aussi, peut-être.
func forget_posts() -> void:
	_posts.clear()


## Une bête est prise : à deux d'entre eux d'aller la chercher.
func look_for_game() -> void:
	if hunt != null and hunt.is_over():
		hunt = null
	if hunt != null or herd == null or not herd.has_prey() or _gate.is_empty():
		return
	var first: int = _turn * PAIR
	if _trappers.size() < first + PAIR or not herd.hold_prey(_walk_to):
		herd.release()
		return
	_turn = (_turn + 1) % (_trappers.size() / PAIR)
	hunt = Hunt.create(self, _trappers[first], _trappers[first + 1])


## La nuit tombe : ce qui est commencé s'arrête là.
func call_off() -> void:
	if hunt != null:
		hunt.call_off()
		hunt = null
	if herd != null:
		herd.release()


## D'un point à l'autre, dedans ou dehors.
func way(from: Vector2, to: Vector2) -> PackedVector2Array:
	if _gate.is_empty():
		return [to]
	var is_in: bool = FarmDomain.encloses(_fence, from)
	var goes_in: bool = FarmDomain.encloses(_fence, to)
	if is_in and goes_in:
		return _inside(from, to)
	if is_in:
		var walk: PackedVector2Array = _through_gate(to)
		var out: PackedVector2Array = _inside(from, walk[0])
		out.append_array(walk.slice(1))
		return out
	if not goes_in:
		return _around(from, to)
	var back: PackedVector2Array = _through_gate(from)
	back.reverse()
	var home: PackedVector2Array = _inside(back[-1], to)
	back.remove_at(0)
	back.append_array(home)
	return back


## De l'ouverture à ce point du dehors. La mule en tient le milieu : on la passe du côté le plus court.
func _through_gate(to: Vector2) -> PackedVector2Array:
	var best: PackedVector2Array = []
	var shortest: float = INF
	var aside: Vector2 = _gate[1].direction_to(_gate[0]).orthogonal() * (CART_HALF + ROUND_CART)
	for lane: float in ([0.0] if _cart.is_empty() else [-1.0, 1.0]):
		var walk: PackedVector2Array = [_gate[1] + aside * lane, _gate[0] + aside * lane]
		walk.append_array(_around(walk[1], to))
		var length: float = length_of(walk)
		if length < shortest:
			shortest = length
			best = walk
	return best


## Où se tient le second, près du tireur qui vise dans cette direction.
func room_beside(stand: Vector2, aim: float) -> Vector2:
	for offset: Vector2 in MATE_PLACES:
		var place: Vector2 = stand + offset.rotated(aim)
		var is_by_cart: bool = not _cart.is_empty() and (
			FarmDomain.encloses(_cart, place)
			or FarmDomain.distance_to(_cart, place) < ROUND_CART * 0.5
		)
		if not is_by_cart and not FarmDomain.encloses(_fence, place):
			return place
	return stand


## Devant la porte de la cabane.
func door() -> Vector2:
	if path != null:
		var home: PackedVector2Array = path.from(post(0))
		if not home.is_empty():
			return home[-1]
	return post(0)


func _inside(from: Vector2, to: Vector2) -> PackedVector2Array:
	return [to] if path == null else path.between(from, to)


## Hors de la clôture, en la longeant du côté le plus court.
func _around(from: Vector2, to: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = []
	var last: Vector2 = from
	for point: Vector2 in _around_fence(from, to):
		points.append_array(_past_cart(last, point))
		points.append(point)
		last = point
	return points


## Les points à passer pour ne pas traverser la charrette, du côté le plus court.
func _past_cart(from: Vector2, to: Vector2) -> PackedVector2Array:
	if _misses_cart([from, to]):
		return []
	var best: PackedVector2Array = []
	var shortest: float = INF
	for turn: float in [-1.0, 1.0]:
		var side: PackedVector2Array = _along_cart(turn * (CART_HALF + ROUND_CART))
		for first: int in side.size():
			for last: int in side.size():
				var whole: PackedVector2Array = [from]
				var pace: int = 1 if last >= first else -1
				for index: int in range(first, last + pace, pace):
					whole.append(side[index])
				whole.append(to)
				if not _misses_cart(whole):
					continue
				var length: float = length_of(whole) + (0.0 if _is_dry(whole) else 1000.0)
				if length < shortest:
					shortest = length
					best = whole.slice(1, -1)
	return best


## Trois points le long d'un de ses côtés.
func _along_cart(aside: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	var last: int = _tail.size() - 1
	for index: int in [0, last / 2, last]:
		var ahead: Vector2 = _tail[maxi(index - 1, 0)].direction_to(_tail[mini(index + 1, last)])
		points.append(_tail[index] + ahead.orthogonal() * aside)
	return points


static func length_of(points: PackedVector2Array) -> float:
	var length: float = 0.0
	for index: int in points.size() - 1:
		length += points[index].distance_to(points[index + 1])
	return length


func _misses_cart(points: PackedVector2Array) -> bool:
	return _cart.is_empty() or Geometry2D.intersect_polyline_with_polygon(points, _cart).is_empty()


func _around_fence(from: Vector2, to: Vector2) -> PackedVector2Array:
	if _is_clear(from, to):
		return [to]
	var best: PackedVector2Array = [to]
	var shortest: float = INF
	for turn: int in [1, -1]:
		var way_round: PackedVector2Array = _walk_round(from, to, turn)
		var length: float = 0.0 if _is_dry(way_round) else 1000.0
		var last: Vector2 = from
		for point: Vector2 in way_round:
			length += last.distance_to(point)
			last = point
		if length < shortest:
			shortest = length
			best = way_round
	return best


## D'angle en angle, du premier d'où l'on part au premier d'où l'on voit l'arrivée.
func _walk_round(from: Vector2, to: Vector2, turn: int) -> PackedVector2Array:
	var count: int = _bypass.size()
	var index: int = 0
	for corner: int in count:
		if _bypass[corner].distance_to(from) < _bypass[index].distance_to(from):
			index = corner
	var points: PackedVector2Array = []
	for _step: int in count:
		# On coupe tout droit vers l'angle le plus loin que l'on voit déjà.
		if not points.is_empty() and _is_clear(
			from if points.size() == 1 else points[-2], _bypass[index]
		):
			points.remove_at(points.size() - 1)
		points.append(_bypass[index])
		if _is_clear(_bypass[index], to):
			break
		index = posmod(index + turn, count)
	points.append(to)
	return points


## Aucune clôture entre ces deux points.
func _is_clear(from: Vector2, to: Vector2) -> bool:
	# Un peu en deçà du tracé que l'on suit : ses propres côtés sont libres.
	var wall: PackedVector2Array = Geometry2D.offset_polygon(_fence, ASIDE * 0.6, Geometry2D.JOIN_MITER)[0]
	return Geometry2D.intersect_polyline_with_polygon([from, to], wall).is_empty()


func _is_dry(points: PackedVector2Array) -> bool:
	for index: int in points.size() - 1:
		var steps: int = maxi(ceili(points[index].distance_to(points[index + 1]) / STEP), 1)
		for step: int in steps + 1:
			if _ground.call(points[index].lerp(points[index + 1], float(step) / steps)) < DRY:
				return false
	return true


## Ce qu'il faut marcher pour tirer une bête qui est là, ou INF si l'on ne peut pas.
func _walk_to(place: Vector2) -> float:
	if not _can_be_shot(place):
		return INF
	return length_of(_through_gate(place))


## Une bête hors de la clôture, où l'on va à pied sec.
func _can_be_shot(place: Vector2) -> bool:
	if FarmDomain.encloses(_fence, place) or FarmDomain.distance_to(_fence, place) < CLEAR_OF_FENCE:
		return false
	if not _cart.is_empty() and (
		FarmDomain.encloses(_cart, place) or FarmDomain.distance_to(_cart, place) < CLEAR_OF_CART
	):
		return false
	return _is_dry(_through_gate(place).slice(1))


## La place libre la plus proche de leur ouvrage, à l'écart des autres.
func _free_post() -> Vector2:
	var best: Vector2 = _middle + Vector2(0.0, _posts.size() * POST_GAP)
	var least: float = INF
	for column: int in range(-POST_REACH, POST_REACH + 1):
		for row: int in range(-POST_REACH, POST_REACH + 1):
			var place: Vector2 = _middle + Vector2(column, row) * POST_GAP * 0.5
			if place.distance_to(_middle) >= least:
				continue
			if not _fence.is_empty() and not FarmDomain.encloses(_fence, place):
				continue
			if path != null and not path.is_free(place, POST_ROOM):
				continue
			if Array(_posts).any(func(other: Vector2) -> bool: return other.distance_to(place) < POST_GAP):
				continue
			least = place.distance_to(_middle)
			best = place
	return best
