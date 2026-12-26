class_name CropHarvest
extends RefCounted
## La récolte d'un champ, pour l'affichage seulement : les ouvriers avancent de front dans
## les rangs, en quatre passages. Les plants tombent devant eux puis repoussent
## (`crops.gdshader`), et le tour recommence.

## Le champ de tools/models/farms.js, dans son repère.
const PASSES: int = 4
const PASS_WIDTH: float = 2.24
const FIRST_PASS: float = -3.91
const HALF_LENGTH: float = 5.2
## Ils fauchent sur place, puis avancent d'un pas.
const STEPS: int = 14
## De leurs pieds aux plants qu'ils coupent.
const REACH: float = 0.55
## Temps passé à faucher tout le champ, sans compter la marche.
const LAP: float = 150.0
const PACE: float = 1.6

## Part du champ récoltée pendant ce tour.
var reaped: float = 0.0
var stand: Vector2 = _stand_at(0.0)


func advance(delta: float) -> void:
	var goal: Vector2 = _stand_at(reaped)
	if stand.is_equal_approx(goal):
		reaped = fposmod(reaped + delta / LAP, 1.0)
	else:
		stand = stand.move_toward(goal, PACE * delta)


## Vers où ils fauchent : un passage sur deux revient.
func heading() -> Vector2:
	return Vector2.RIGHT if _pass_at(reaped) % 2 == 0 else Vector2.LEFT


static func _pass_at(share: float) -> int:
	return mini(int(share * PASSES), PASSES - 1)


static func _stand_at(share: float) -> Vector2:
	var row: int = _pass_at(share)
	var step: float = floorf((share * PASSES - row) * STEPS) / STEPS
	var along: float = (step * 2.0 - 1.0) * HALF_LENGTH - REACH
	return Vector2(along if row % 2 == 0 else -along, FIRST_PASS + row * PASS_WIDTH)
