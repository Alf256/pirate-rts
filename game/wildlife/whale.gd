class_name Whale
extends AnimalGroup
## Baleine au large. Elle nage en surface et souffle, plonge en montrant sa queue,
## puis remonte ; une fois sur trois, elle jaillit hors de l'eau.

const MODEL: PackedScene = preload("res://assets/models/whale.glb")
const RADIUS: float = 26.0
const SPEED: float = 2.4
const PERIOD: float = 24.0
const CYCLES_PER_BREACH: int = 3
## Instant du cycle, hauteur du corps et inclinaison en degrés.
const SWIM: Array[Vector3] = [
	Vector3(0.0, -0.9, 4.0), Vector3(3.2, -1.5, -2.0), Vector3(5.2, -0.8, 5.0),
	Vector3(8.0, -0.9, 8.0), Vector3(9.6, -1.5, -26.0), Vector3(11.0, -2.0, -46.0),
	Vector3(12.8, -7.0, -52.0), Vector3(15.0, -11.0, -20.0), Vector3(17.6, -11.0, 0.0),
]
const CLIMB: Array[Vector3] = [
	Vector3(20.0, -7.0, 20.0), Vector3(22.2, -2.4, 14.0), Vector3(24.0, -0.9, 4.0),
]
const BREACH: Array[Vector3] = [
	Vector3(18.8, -8.0, 52.0), Vector3(19.7, -0.5, 60.0), Vector3(20.5, 4.2, 44.0),
	Vector3(21.2, 2.6, 14.0), Vector3(21.9, -1.8, -4.0), Vector3(22.8, -2.6, 2.0),
	Vector3(24.0, -0.9, 4.0),
]
## Avant du corps, où se trouve l'évent.
const BLOWHOLE: float = 3.4


class Splash:
	extends RefCounted
	## Instant du cycle, durée, rayon, hauteur, et place le long du corps.
	var moment: float
	var lasting: float
	var radius: float
	var height: float
	var along: float

	func _init(
		when: float, how_long: float, width: float, top: float, forward: float
	) -> void:
		moment = when
		lasting = how_long
		radius = width
		height = top
		along = forward


static var _blows: Array[Splash] = [
	Splash.new(0.8, 2.6, 1.6, 8.5, BLOWHOLE),
	Splash.new(5.0, 2.6, 1.6, 8.5, BLOWHOLE),
	Splash.new(11.2, 2.4, 5.5, 2.0, -3.0),
]
static var _breach: Array[Splash] = [
	Splash.new(19.6, 2.0, 6.0, 5.0, 2.0),
	Splash.new(21.4, 2.8, 11.0, 7.5, 0.0),
]


func dive() -> void:
	gather(MODEL, 1, 42.0, {&"rate": 1.6, &"tail": 0.08, &"detail_layer": SKIN})
	splash(4)


func pose(_index: int, at: float) -> Transform3D:
	var cycle: float = fposmod(at, PERIOD)
	var keys: Array[Vector3] = SWIM + (BREACH if _is_breaching(at) else CLIMB)
	var next: int = 1
	while keys[next].x < cycle:
		next += 1
	var before: Vector3 = keys[maxi(next - 2, 0)]
	var after: Vector3 = keys[mini(next + 1, keys.size() - 1)]
	var from: Vector3 = keys[next - 1]
	var to: Vector3 = keys[next]
	var body: Vector3 = from.cubic_interpolate_in_time(
		to, before, after, (cycle - from.x) / (to.x - from.x),
		to.x - from.x, before.x - from.x, after.x - from.x
	)
	var angle: float = at * SPEED / RADIUS
	var tilt: float = deg_to_rad(body.z)
	return facing(
		Vector3(cos(angle) * RADIUS, body.y, sin(angle) * RADIUS),
		Vector3(-sin(angle) * cos(tilt), sin(tilt), cos(angle) * cos(tilt))
	)


func bursts(at: float) -> Array[SeaSpray.Burst]:
	var found: Array[SeaSpray.Burst] = []
	var splashes: Array[Splash] = _blows.duplicate()
	if _is_breaching(at):
		splashes.append_array(_breach)
	for sprayed: Splash in splashes:
		var since: float = fposmod(at, PERIOD) - sprayed.moment
		if since >= 0.0 and since < sprayed.lasting:
			var place: Vector3 = pose(0, at - since) * Vector3(sprayed.along, 0.0, 0.0)
			found.append(SeaSpray.Burst.create(
				Vector2(place.x, place.z), since / sprayed.lasting, sprayed.radius, sprayed.height
			))
	return found


static func _is_breaching(at: float) -> bool:
	return posmod(floori(at / PERIOD), CYCLES_PER_BREACH) == 1
