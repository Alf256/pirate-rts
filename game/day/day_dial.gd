class_name DayDial
extends Control
## Petit cadran accroché à la montre de la minimap : le soleil le jour, la lune la nuit. L'un
## se couche quand l'autre se lève, au crépuscule et à l'aurore.

const DAY_HELP: String = "Il fait jour. La nuit tombe dans %d s."
const NIGHT_HELP: String = (
	"%s. La nuit, vos navires, vos ports et vos soldats voient moins loin.\n"
	+ "Vos adversaires aussi. Plein jour dans %d s."
)
## Le soleil glisse un peu dans le ciel au fil de la journée, et la lune au fil de la nuit.
const DRIFT: float = 0.22
const MOONS: Dictionary[DayCycle.Moon, Texture2D] = {
	DayCycle.Moon.CRESCENT: preload("res://assets/hud/minimap/moon_crescent.webp"),
	DayCycle.Moon.HALF: preload("res://assets/hud/minimap/moon_half.webp"),
	DayCycle.Moon.FULL: preload("res://assets/hud/minimap/moon_full.webp"),
}

var _balance: Balance
var _time: float = 0.0

@onready var _bezel: TextureRect = $Bezel
@onready var _sky: ShaderMaterial = ($Sky as ColorRect).material


func dress(bezel: Texture2D) -> void:
	_bezel.texture = bezel


func show_view(view: PlayerView) -> void:
	_balance = view.balance()
	_time = view.time
	_show_time()


## Entre deux vues, le temps continue de couler.
func _process(delta: float) -> void:
	if _balance != null:
		_time += delta
		_show_time()


func _show_time() -> void:
	_sky.set_shader_parameter(&"night", DayCycle.night_share(_balance, _time))
	_sky.set_shader_parameter(&"moon", MOONS[DayCycle.moon(_balance, _time)])
	_sky.set_shader_parameter(&"turn", sun_turn(_balance, _time))


## Angle du soleil sur la roue : autour de 0 le jour, d'un demi-tour la nuit.
static func sun_turn(balance: Balance, time: float) -> float:
	var to_day: float = DayCycle.time_to_day(balance, time)
	var night: float = balance.night_duration
	var twilight: float = balance.twilight_duration
	if to_day > night + 2.0 * twilight:
		var left: float = (to_day - night - 2.0 * twilight) / balance.day_duration
		return lerpf(DRIFT, -DRIFT, left)
	if to_day > night + twilight:
		return lerpf(PI - DRIFT, DRIFT, smoothstep(0.0, 1.0, (to_day - night - twilight) / twilight))
	if to_day > twilight:
		return lerpf(PI + DRIFT, PI - DRIFT, (to_day - twilight) / night)
	return lerpf(TAU - DRIFT, PI + DRIFT, smoothstep(0.0, 1.0, to_day / twilight))


func _has_point(point: Vector2) -> bool:
	return point.distance_to(size / 2.0) <= size.x * 0.46


func _get_tooltip(_at: Vector2) -> String:
	if _balance == null:
		return ""
	var to_day: float = DayCycle.time_to_day(_balance, _time)
	if DayCycle.night_share(_balance, _time) > 0.0:
		return NIGHT_HELP % [DayCycle.MOON_NAMES[DayCycle.moon(_balance, _time)], ceili(to_day)]
	return DAY_HELP % ceili(to_day - _balance.night_duration - 2.0 * _balance.twilight_duration)
