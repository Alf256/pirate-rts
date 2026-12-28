class_name Shoal
extends AnimalGroup
## Banc de dorades le long des côtes. Chacune saute hors de l'eau de temps en temps ;
## entre deux sauts, elle nage trop bas pour être vue.

const MODEL: PackedScene = preload("res://assets/models/fish.glb")
## Une espèce par banc.
const CARTOON_MODELS: Array[PackedScene] = [
	preload("res://assets/models/cartoon_fish_green.glb"),
	preload("res://assets/models/cartoon_fish_orange.glb"),
	preload("res://assets/models/cartoon_fish_blue.glb"),
]
const SIZE: int = 9
const REACH: float = 14.0
const HIDDEN: float = -4.0
const SINK_TIME: float = 0.6
const LEAP_TIME: float = 0.95
const LEAP_LENGTH: float = 6.5
const LEAP_HEIGHT: float = 3.6
## Temps entre deux sauts du même poisson.
const SHORTEST_WAIT: float = 4.5
const LONGEST_WAIT: float = 8.0
const SPLASH_TIME: float = 1.0
const SPLASH_RADIUS: float = 1.7
const SPLASH_HEIGHT: float = 1.5

## Pour que deux bancs ne sautent pas ensemble.
var _shift: float = 0.0


func swim(shift: float, species: int = 0) -> void:
	_shift = shift
	gather(CARTOON_MODELS[species % CARTOON_MODELS.size()] if ArtStyle.is_cartoon else MODEL, SIZE, REACH + LEAP_LENGTH, {
		&"rate": 22.0, &"tail": 0.18, &"detail_layer": SKIN,
	})
	splash(SIZE * 2)


func pose(index: int, at: float) -> Transform3D:
	var since: float = _since_leap(index, at)
	var leap: int = _leap(index, at)
	var start: Vector2 = _start(index, leap)
	var direction: Vector2 = _direction(index, leap)
	if since > LEAP_TIME:
		var depth: float = HIDDEN * minf((since - LEAP_TIME) / SINK_TIME, 1.0)
		return facing(
			MapSpace.to_scene(start + direction * LEAP_LENGTH) + Vector3.UP * depth,
			MapSpace.to_scene(direction)
		)
	var share: float = since / LEAP_TIME
	var place: Vector2 = start + direction * LEAP_LENGTH * share
	var climb: float = 4.0 * LEAP_HEIGHT * (1.0 - 2.0 * share) / LEAP_LENGTH
	return facing(
		MapSpace.to_scene(place) + Vector3.UP * (4.0 * LEAP_HEIGHT * share * (1.0 - share)),
		MapSpace.to_scene(direction) + Vector3.UP * climb
	)


func bursts(at: float) -> Array[SeaSpray.Burst]:
	var found: Array[SeaSpray.Burst] = []
	for index: int in SIZE:
		var start: Vector2 = _start(index, _leap(index, at))
		var fall: Vector2 = start + _direction(index, _leap(index, at)) * LEAP_LENGTH
		var since: float = _since_leap(index, at)
		if since < SPLASH_TIME:
			found.append(SeaSpray.Burst.create(
				start, since / SPLASH_TIME, SPLASH_RADIUS, SPLASH_HEIGHT
			))
		if since >= LEAP_TIME and since < LEAP_TIME + SPLASH_TIME:
			found.append(SeaSpray.Burst.create(
				fall, (since - LEAP_TIME) / SPLASH_TIME, SPLASH_RADIUS, SPLASH_HEIGHT
			))
	return found


func _wait(index: int) -> float:
	return lerpf(SHORTEST_WAIT, LONGEST_WAIT, float(index) / SIZE)


func _since_leap(index: int, at: float) -> float:
	return fposmod(at + _shift + index * 1.9, _wait(index))


## Numéro du saut en cours ou du dernier.
func _leap(index: int, at: float) -> int:
	return floori((at + _shift + index * 1.9) / _wait(index))


func _start(index: int, leap: int) -> Vector2:
	var turn: float = float(hash(Vector2i(index, leap)) % 1000) / 1000.0
	return Vector2.from_angle(turn * TAU + _shift) * REACH * (0.25 + 0.7 * fposmod(turn * 7.0, 1.0))


## Le banc avance ensemble, chacun un peu de travers.
func _direction(index: int, leap: int) -> Vector2:
	return Vector2.from_angle(_shift + (hash(Vector2i(leap, index)) % 100) / 100.0)
