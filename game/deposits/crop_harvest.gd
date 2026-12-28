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

## Part du champ récoltée pendant ce tour.
var reaped: float = 0.0
var stand: Vector2

var _passes: PackedVector2Array
var _length: float = 0.0


## `start` : la part du champ déjà parcourue.
static func create(layout: int = 0, start: float = 0.0) -> CropHarvest:
	var harvest := CropHarvest.new()
	harvest.reaped = start
	harvest._passes = LAYOUTS[layout]
	for index: int in harvest.pass_count():
		harvest._length += harvest._span(index)
	harvest.stand = harvest._stand_at(start)
	return harvest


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
	return _heading_of(int(_progress(reaped).x))


## Les plants qu'ils coupent en ce moment.
func edge() -> Vector2:
	var progress: Vector2 = _progress(reaped)
	return _passes[int(progress.x) * 2] + _heading_of(int(progress.x)) * progress.y


func _heading_of(index: int) -> Vector2:
	return _passes[index * 2].direction_to(_passes[index * 2 + 1])


func _span(index: int) -> float:
	return _passes[index * 2].distance_to(_passes[index * 2 + 1])


## Le passage en cours, et ce qu'ils y ont déjà parcouru.
func _progress(share: float) -> Vector2:
	var left: float = share * _length
	for index: int in pass_count():
		if left < _span(index) or index == pass_count() - 1:
			return Vector2(index, minf(left, _span(index)))
		left -= _span(index)
	return Vector2.ZERO


func _stand_at(share: float) -> Vector2:
	var progress: Vector2 = _progress(share)
	var spot: Vector2 = _passes[int(progress.x) * 2] + _heading_of(int(progress.x)) * (
		floorf(progress.y / STEP) * STEP - REACH
	)
	# Au bout d'un rang qui touche la clôture, ils se serrent contre elle.
	return Vector2(spot.x, clampf(spot.y, -FENCE_ROOM, FENCE_ROOM))
