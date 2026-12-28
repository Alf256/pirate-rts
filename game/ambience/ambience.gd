class_name Ambience
extends RefCounted
## Ambiance du moment : brume du matin, averse, lucioles, éclat du couchant. Elle se déduit
## de l'heure et du tirage de la partie : la même chez tous, sans rien dire des navires.
## C'est un décor, qui ne change aucune règle.

enum Draw { MIST, MIST_X, MIST_Y, SHOWER, SHOWER_X, SHOWER_Y, START, BLAZE, FIREFLIES }

## Rien ne vient tout le temps : part des matins qui ont de la brume, des jours qui ont une
## averse, des jours au couchant plus vif et des nuits à lucioles.
const MIST_CHANCE: float = 0.34
const SHOWER_CHANCE: float = 0.36
const BLAZE_CHANCE: float = 0.4
const FIREFLY_CHANCE: float = 0.5
## Début le plus tôt et le plus tard de l'averse, et sa durée, en parts du plein jour.
const EARLIEST: float = 0.12
const LATEST: float = 0.6
const LENGTH: float = 0.3
## Part de cette durée où elle arrive, puis où elle repart.
const FADE: float = 0.28

## Forces, de 0 à 1.
var mist: float = 0.0
var shower: float = 0.0
var fireflies: float = 0.0
## Éclat du crépuscule et de l'aurore de ce jour : 0 ou 1.
var blaze: float = 0.0
## Décalage des taches de brume et de pluie, en part de leur motif : il change leurs places.
var mist_place: Vector2 = Vector2.ZERO
var shower_place: Vector2 = Vector2.ZERO


static func at(balance: Balance, time: float, sky_seed: int) -> Ambience:
	var twilight: float = balance.twilight_duration
	var dusk: float = balance.day_duration
	var dawn: float = dusk + twilight + balance.night_duration
	var length: float = dawn + twilight
	var day: int = floori(time / length)
	var hour: float = time - day * length
	var draw: Callable = func(what: Draw) -> float:
		return float(hash([sky_seed, day, what]) % 10000) / 10000.0
	var found := Ambience.new()
	if draw.call(Draw.BLAZE) < BLAZE_CHANCE:
		found.blaze = 1.0
	found.mist_place = Vector2(draw.call(Draw.MIST_X) as float, draw.call(Draw.MIST_Y) as float)
	found.shower_place = Vector2(
		draw.call(Draw.SHOWER_X) as float, draw.call(Draw.SHOWER_Y) as float
	)
	if draw.call(Draw.MIST) < MIST_CHANCE:
		found.mist = _between(
			hour, dawn - 0.5 * twilight, dawn + 0.15 * twilight, dawn + 0.6 * twilight,
			dawn + 0.98 * twilight
		)
	if draw.call(Draw.SHOWER) < SHOWER_CHANCE:
		var start: float = lerpf(EARLIEST, LATEST, draw.call(Draw.START) as float) * dusk
		var stay: float = LENGTH * dusk
		found.shower = _between(
			hour, start, start + FADE * stay, start + (1.0 - FADE) * stay, start + stay
		)
	if draw.call(Draw.FIREFLIES) < FIREFLY_CHANCE:
		found.fireflies = _between(
			hour, dusk + 0.7 * twilight, dusk + 1.3 * twilight, dawn - 0.5 * twilight, dawn
		)
	return found


## Monte de `from` à `full`, reste, puis redescend de `until` à `to`.
static func _between(hour: float, from: float, full: float, until: float, to: float) -> float:
	return smoothstep(from, full, hour) * (1.0 - smoothstep(until, to, hour))
