class_name Pod
extends AnimalGroup
## Dauphins au large. Ils nagent en rond et sautent hors de l'eau l'un après
## l'autre. Du décor, sans effet sur les règles.

const MODEL: PackedScene = preload("res://assets/models/dolphin.glb")
const CARTOON_MODEL: PackedScene = preload("res://assets/models/cartoon_dolphin.glb")
const SIZE: int = 4
## Distance entre deux dauphins côte à côte, et leur retard l'un sur l'autre.
const SPACING: float = 3.0
const DELAY: float = 0.62
const RADIUS: float = 20.0
const SPEED: float = 7.0
## Hauteur du dos : moyenne, puis amplitude et durée d'un saut.
const DEPTH: float = -1.5
const RISE: float = 4.2
const PERIOD: float = 3.4
const SPLASH_TIME: float = 1.3
const SPLASH_RADIUS: float = 3.2
const SPLASH_HEIGHT: float = 2.4


func dive() -> void:
	gather(CARTOON_MODEL if ArtStyle.is_cartoon else MODEL, SIZE, 38.0, {&"rate": 9.0, &"tail": 0.12, &"detail_layer": SKIN})
	splash(SIZE * 2)


func pose(index: int, at: float) -> Transform3D:
	var time: float = at - index * DELAY
	var radius: float = RADIUS + index * SPACING
	var angle: float = time * SPEED / RADIUS
	var beat: float = time * TAU / PERIOD
	var climb: float = cos(beat) * RISE * TAU / PERIOD
	return facing(
		Vector3(cos(angle) * radius, DEPTH + sin(beat) * RISE, sin(angle) * radius),
		Vector3(-sin(angle) * SPEED, climb, cos(angle) * SPEED)
	)


## Une gerbe quand il sort, une autre quand il retombe.
func bursts(at: float) -> Array[SeaSpray.Burst]:
	var found: Array[SeaSpray.Burst] = []
	var leaving: float = asin(-DEPTH / RISE) / TAU * PERIOD
	for index: int in SIZE:
		for moment: float in [leaving, PERIOD / 2.0 - leaving]:
			var since: float = fposmod(at - index * DELAY - moment, PERIOD)
			if since < SPLASH_TIME:
				var place: Vector3 = pose(index, at - since).origin
				found.append(SeaSpray.Burst.create(
					Vector2(place.x, place.z), since / SPLASH_TIME, SPLASH_RADIUS, SPLASH_HEIGHT
				))
	return found
