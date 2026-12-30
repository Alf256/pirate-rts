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
## La charrette attend là, devant l'ouverture : de tant à tant, et sa demi-largeur. On la
## contourne d'un peu plus loin, et on ne tire pas de bête contre elle.
const CART_FROM: float = 0.7
const CART_TO: float = 7.0
const CART_HALF: float = 1.3
const ROUND_CART: float = 0.3
const CLEAR_OF_CART: float = 1.6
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
## La place de la charrette : deux coins d'un côté, puis les deux de l'autre, du plus près au plus loin.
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
func enclose(domain: FarmDomain) -> void:
	_fence = domain.outline()
	_bypass = Geometry2D.offset_polygon(_fence, ASIDE, Geometry2D.JOIN_MITER)[0]
	_gate = []
	_cart = []
	if domain.ways().is_empty():
		return
	var way: PackedVector2Array = domain.ways()[0]
	_gate = [way[0] + way[1].direction_to(way[0]) * DOORSTEP, way[1]]
	_cart = _cart_place(0.0)


func _cart_place(margin: float) -> PackedVector2Array:
	var out: Vector2 = _gate[1].direction_to(_gate[0])
	var side: Vector2 = out.orthogonal() * (CART_HALF + margin)
	var near: Vector2 = _gate[0] + out * (CART_FROM - margin)
	var far: Vector2 = _gate[0] + out * (CART_TO + margin)
	return [near + side, far + side, far - side, near - side]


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
	if _trappers.size() < first + PAIR or not herd.hold_prey(_can_be_shot):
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
		var out: PackedVector2Array = _inside(from, _gate[1])
		out.append(_gate[0])
		out.append_array(_around(_gate[0], to))
		return out
	var back: PackedVector2Array = _around(from, _gate[0]) if goes_in else _around(from, to)
	if goes_in:
		back.append(_gate[1])
		back.append_array(_inside(_gate[1], to))
	return back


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


## Les coins à passer pour ne pas traverser la charrette, du côté le plus court.
func _past_cart(from: Vector2, to: Vector2) -> PackedVector2Array:
	if _misses_cart([from, to]):
		return []
	var corners: PackedVector2Array = _cart_place(ROUND_CART)
	var best: PackedVector2Array = []
	var shortest: float = INF
	for side: PackedVector2Array in [
		PackedVector2Array([corners[0], corners[1]]), PackedVector2Array([corners[3], corners[2]]),
	]:
		for turns: PackedVector2Array in [
			PackedVector2Array([side[0]]), PackedVector2Array([side[1]]),
			PackedVector2Array([side[0], side[1]]), PackedVector2Array([side[1], side[0]]),
		]:
			var whole: PackedVector2Array = [from]
			whole.append_array(turns)
			whole.append(to)
			if not _misses_cart(whole):
				continue
			var length: float = 0.0 if _is_dry(whole) else 1000.0
			for index: int in whole.size() - 1:
				length += whole[index].distance_to(whole[index + 1])
			if length < shortest:
				shortest = length
				best = turns
	return best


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


## Une bête hors de la clôture, où l'on va à pied sec.
func _can_be_shot(place: Vector2) -> bool:
	if FarmDomain.encloses(_fence, place) or FarmDomain.distance_to(_fence, place) < CLEAR_OF_FENCE:
		return false
	if FarmDomain.encloses(_cart, place) or FarmDomain.distance_to(_cart, place) < CLEAR_OF_CART:
		return false
	return _is_dry(_around(_gate[0], place))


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
