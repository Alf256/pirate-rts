class_name Storm
extends RefCounted
## Zone de mauvais temps qui traverse la mer et ralentit tous les navires. Elle naît
## petite et faible, prend sa force, puis se dissipe, en changeant de contour.

## Creux du contour, en part du rayon : le plus long bras atteint le rayon, le plus
## court la moitié.
const DENTS := Vector2(0.15, 0.1)
## Vitesse à laquelle chaque bosse tourne et à laquelle elle se creuse, par seconde.
const TURNS := Vector2(0.05, -0.08)
const SWELLS := Vector2(0.09, 0.13)

## Numérotées à part : le compteur commun de Match dirait à tous combien de
## navires ont été construits entre deux tempêtes.
var id: int
var position: Vector2
## Distance que le contour ne dépasse jamais. Suit la force.
var radius: float
## Déplacement en unités par seconde.
var velocity: Vector2
## De 0, à la naissance et à la fin, jusqu'à 1.
var strength: float = 1.0
## Contour : deux bosses opposées (x, y) et trois bosses (z, w). Zéro : un cercle.
## Même formule dans game/storms/storm_shape.gdshaderinc.
var lobes: Vector4
## Restent chez l'hôte.
var age: float
var time_left: float
var phase: float


## Distance du centre au contour dans cette direction.
func reach(direction: Vector2) -> float:
	var angle: float = direction.angle()
	var two := Vector2(lobes.x, lobes.y)
	var three := Vector2(lobes.z, lobes.w)
	return radius * (
		1.0 - two.length() - three.length()
		+ two.dot(Vector2.from_angle(angle * 2.0))
		+ three.dot(Vector2.from_angle(angle * 3.0))
	)


func covers(point: Vector2) -> bool:
	return position.distance_to(point) <= reach(point - position)


func outline(points: int) -> PackedVector2Array:
	var line := PackedVector2Array()
	for index: int in points:
		var direction := Vector2.from_angle(TAU * index / points)
		line.append(position + direction * reach(direction))
	return line


## Force, rayon et contour qui correspondent à son âge.
func evolve(balance: Balance) -> void:
	var forming: float = age / (balance.storm_duration * balance.storm_forming_share)
	var fading: float = time_left / (balance.storm_duration * balance.storm_fading_share)
	strength = smoothstep(0.0, 1.0, minf(forming, fading))
	radius = balance.storm_radius * lerpf(balance.storm_birth_size, 1.0, strength)
	var two: Vector2 = _lobe(DENTS.x, TURNS.x, SWELLS.x)
	var three: Vector2 = _lobe(DENTS.y, TURNS.y, SWELLS.y)
	lobes = Vector4(two.x, two.y, three.x, three.y)


func to_dict() -> Dictionary:
	return {
		"id": id,
		"position": position,
		"radius": radius,
		"velocity": velocity,
		"strength": strength,
		"lobes": lobes,
	}


static func from_dict(data: Dictionary) -> Storm:
	var storm := Storm.new()
	storm.id = data["id"]
	storm.position = data["position"]
	storm.radius = data["radius"]
	storm.velocity = data["velocity"]
	storm.strength = data["strength"]
	storm.lobes = data["lobes"]
	return storm


func _lobe(dent: float, turn: float, swell: float) -> Vector2:
	var depth: float = dent * (0.6 + 0.4 * sin(phase * 3.0 + age * swell))
	return Vector2.from_angle(phase + age * turn) * depth
