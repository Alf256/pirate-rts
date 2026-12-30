class_name CropHarvest
extends RefCounted
## La récolte d'un champ, pour l'affichage seulement : les ouvriers avancent de front dans
## les rangs, un passage après l'autre. Les plants tombent devant eux puis repoussent
## (`crops.gdshader`), et le tour recommence.

const PASS_WIDTH: float = 2.24
## Ils fauchent sur place, puis avancent de ce pas.
const STEP: float = 0.75
## De leurs pieds aux plants qu'ils coupent.
const REACH: float = 0.55
## Temps passé à faucher tout le champ, sans compter la marche.
const LAP: float = 150.0
const PACE: float = 1.6
const FENCE_ROOM: float = FarmGate.FENCE.y - 0.15
## Les passages de chaque disposition, de leur début à leur fin : ceux de tools/models/farms.js.
const LAYOUTS: Array[PackedVector2Array] = [
	[
		Vector2(-5.2, -3.91), Vector2(5.2, -3.91), Vector2(5.2, -1.67), Vector2(-5.2, -1.67),
		Vector2(-5.2, 0.57), Vector2(5.2, 0.57), Vector2(5.2, 2.81), Vector2(-5.2, 2.81),
	],
	[
		Vector2(-5.2, -3.91), Vector2(5.2, -3.91), Vector2(5.2, -1.67), Vector2(2.5, -1.67),
		Vector2(2.5, 0.57), Vector2(5.2, 0.57), Vector2(5.2, 2.81), Vector2(-5.2, 2.81),
		Vector2(-5.2, 0.57), Vector2(-2.5, 0.57), Vector2(-2.5, -1.67), Vector2(-5.2, -1.67),
	],
	[
		Vector2(-0.85, 2.81), Vector2(-5.2, 2.81), Vector2(-5.2, 0.57), Vector2(-0.85, 0.57),
		Vector2(-0.85, -1.67), Vector2(-5.2, -1.67), Vector2(-5.2, -3.91), Vector2(-0.85, -3.91),
		Vector2(4.09, -5.03), Vector2(4.09, 3.93), Vector2(1.85, 3.93), Vector2(1.85, -5.03),
	],
]

## À deux, chacun récolte sa moitié et finit un peu avant l'heure.
const DONE: float = 0.92
## Le maïs se cueille à l'arrêt : un côté du passage, puis l'autre, puis un pas de cette longueur.
const PICK_STEP: float = 1.0
const PICK_ASIDE: float = 0.5
## Part d'un arrêt où il arrive, avant que le premier plant ne tombe.
const SETTLE: float = 0.35

## Part du champ récoltée pendant ce tour.
var reaped: float = 0.0
var stand: Vector2

var _passes: PackedVector2Array
var _length: float = 0.0
var _pick_heading := Vector2.RIGHT


## `start` : la part du champ déjà parcourue.
static func create(layout: int = 0, start: float = 0.0) -> CropHarvest:
	var harvest := CropHarvest.new()
	harvest.reaped = start
	harvest._passes = LAYOUTS[layout]
	for index: int in harvest.pass_count():
		harvest._length += harvest.span(index)
	harvest.stand = harvest._stand_at(start)
	return harvest


## Un champ de nourriture se récolte à deux, chacun sa moitié des passages, à peu près aussi longue.
static func halves(layout: int) -> Array[CropHarvest]:
	# `create` convertit la constante, qui se lit mal autrement.
	var passes: PackedVector2Array = create(layout)._passes
	# Une parcelle chacun quand le champ en a deux.
	var middle: int = 8 if layout == 2 else passes.size() / 2
	return [_along(passes.slice(0, middle)), _along(passes.slice(middle))]


static func _along(passes: PackedVector2Array) -> CropHarvest:
	var half := CropHarvest.new()
	half._passes = passes
	for index: int in half.pass_count():
		half._length += half.span(index)
	half.seek(0.0)
	return half


## Va là où en est la récolte : `share`, de 0 à 1, telle que la donne `CropCycle`.
func seek(share: float) -> void:
	reaped = minf(share / DONE, 1.0)
	var spot: Vector2 = edge() - heading() * REACH
	stand = Vector2(spot.x, clampf(spot.y, -FENCE_ROOM, FENCE_ROOM))


## Va au plant que l'on cueille à ce moment de la récolte.
func seek_pick(share: float) -> void:
	reaped = minf(share / DONE, 1.0)
	var pick: int = mini(int(reaped * _picks()), _picks() - 1)
	var index: int = 0
	while pick >= _picks_in(index):
		pick -= _picks_in(index)
		index += 1
	var side: float = -1.0 if _side_of(pick) == 0 else 1.0
	var way: Vector2 = heading_of(index)
	var spot: Vector2 = point(index, pick / 2 * PICK_STEP) - way * 0.2
	spot += way.orthogonal() * side * PICK_ASIDE
	stand = Vector2(spot.x, clampf(spot.y, -FENCE_ROOM, FENCE_ROOM))
	_pick_heading = way


## Vers où il cueille.
func pick_heading() -> Vector2:
	return _pick_heading


## Quand tombe ce plant : `side`, 0 ou 1, est son côté du passage, et `luck` son tour parmi ses
## voisins.
func pick_moment(index: int, along: float, side: int, luck: float) -> float:
	var pick: int = mini(int(along / PICK_STEP + 0.001) * 2, _picks_in(index) - 2)
	pick += int(_side_of(pick) != side)
	for before: int in index:
		pick += _picks_in(before)
	return (pick + lerpf(SETTLE, 0.9, luck)) / _picks() * DONE


## Un côté, l'autre, un pas, et l'on repart du même côté : il ne traverse jamais pour rien.
static func _side_of(pick: int) -> int:
	return int(pick % 4 in [1, 2])


func _picks_in(index: int) -> int:
	return ceili(span(index) / PICK_STEP) * 2


func _picks() -> int:
	var count: int = 0
	for index: int in pass_count():
		count += _picks_in(index)
	return count


## Un point d'un passage, à cette distance de son début.
func point(index: int, along: float) -> Vector2:
	return _passes[index * 2] + heading_of(index) * minf(along, span(index))


## La part de la récolte où l'on arrive à ce point.
func moment(index: int, along: float) -> float:
	var walked: float = minf(along, span(index))
	for before: int in index:
		walked += span(before)
	return walked / _length * DONE


func advance(delta: float) -> void:
	var goal: Vector2 = _stand_at(reaped)
	if stand.is_equal_approx(goal):
		reaped = fposmod(reaped + delta / LAP, 1.0)
	else:
		stand = stand.move_toward(goal, PACE * delta)


func pass_count() -> int:
	return _passes.size() / 2


## Vers où ils fauchent.
func heading() -> Vector2:
	return heading_of(int(_progress(reaped).x))


## Les plants qu'ils coupent en ce moment.
func edge() -> Vector2:
	var progress: Vector2 = _progress(reaped)
	return _passes[int(progress.x) * 2] + heading_of(int(progress.x)) * progress.y


func heading_of(index: int) -> Vector2:
	return _passes[index * 2].direction_to(_passes[index * 2 + 1])


func span(index: int) -> float:
	return _passes[index * 2].distance_to(_passes[index * 2 + 1])


## Le passage en cours, et ce qu'ils y ont déjà parcouru.
func _progress(share: float) -> Vector2:
	var left: float = share * _length
	for index: int in pass_count():
		if left < span(index) or index == pass_count() - 1:
			return Vector2(index, minf(left, span(index)))
		left -= span(index)
	return Vector2.ZERO


func _stand_at(share: float) -> Vector2:
	var progress: Vector2 = _progress(share)
	var spot: Vector2 = _passes[int(progress.x) * 2] + heading_of(int(progress.x)) * (
		floorf(progress.y / STEP) * STEP - REACH
	)
	# Au bout d'un rang qui touche la clôture, ils se serrent contre elle.
	return Vector2(spot.x, clampf(spot.y, -FENCE_ROOM, FENCE_ROOM))
