class_name DayLight
extends Node
## Lumière de la partie selon l'heure : soleil, crépuscule orangé puis violet, clair de lune,
## aurore rose puis dorée. La mer,
## les fenêtres, les lanternes et le brouillard lisent la nuit dans le réglage `night` des
## shaders. Le plein jour garde les réglages de match_scene.tscn.

const SUN_WAY: StringName = &"sun_way"
const NIGHT: StringName = &"night"
const MOON_LIGHT: StringName = &"moon_light"
## Soleil bas : sa hauteur, et de combien il a tourné. L'aurore vient de l'autre côté.
const LOW_SUN_HEIGHT: float = -13.0
const DAWN_TURN: float = 100.0
## Chaque passage a deux teintes : près du jour, puis près de la nuit.
const DUSK_SUNS: Array[Color] = [Color(1.0, 0.56, 0.34), Color(0.88, 0.42, 0.66)]
const DUSK_AMBIENTS: Array[Color] = [Color(0.92, 0.62, 0.72), Color(0.74, 0.5, 0.9)]
const DUSK_SKIES: Array[Color] = [Color(0.72, 0.38, 0.2), Color(0.32, 0.18, 0.46)]
const DAWN_SUNS: Array[Color] = [Color(1.0, 0.76, 0.36), Color(1.0, 0.62, 0.7)]
const DAWN_AMBIENTS: Array[Color] = [Color(1.0, 0.76, 0.6), Color(0.98, 0.68, 0.84)]
const DAWN_SKIES: Array[Color] = [Color(0.82, 0.68, 0.42), Color(0.66, 0.38, 0.5)]
## Clarté ajoutée quand le soleil est couché mais que le ciel luit encore.
const TWILIGHT_GLOW: float = 0.45
## Parts de nuit où la première teinte, puis la seconde, est pleine.
const NEAR_DAY: float = 0.25
const NEAR_NIGHT: float = 0.5
const MOON: Color = Color(0.42, 0.6, 1.0)
## Selon la phase : la lumière de la lune, celle du ciel, et l'éclat de son reflet sur la mer.
const MOON_ENERGIES: Dictionary[DayCycle.Moon, float] = {
	DayCycle.Moon.CRESCENT: 0.4, DayCycle.Moon.HALF: 0.75, DayCycle.Moon.FULL: 1.3,
}
const NIGHT_AMBIENT_ENERGIES: Dictionary[DayCycle.Moon, float] = {
	DayCycle.Moon.CRESCENT: 0.32, DayCycle.Moon.HALF: 0.36, DayCycle.Moon.FULL: 0.42,
}
## Le miroir de la mer ne grandit pas avec la lune : toute l'eau blanchirait.
const MOON_SHINE: float = 0.4
const MOON_GLINTS: Dictionary[DayCycle.Moon, float] = {
	DayCycle.Moon.CRESCENT: 0.2, DayCycle.Moon.HALF: 0.5, DayCycle.Moon.FULL: 1.0,
}
const MOON_ANGLES: Vector3 = Vector3(-52.0, 28.0, 0.0)
const NIGHT_AMBIENT: Color = Color(0.2, 0.34, 0.62)
const NIGHT_SKY: Color = Color(0.02, 0.05, 0.13)
## Les lanternes s'allument pendant le crépuscule.
const LAMPS_FROM: float = 0.3
const LAMPS_TO: float = 0.75
const HALO: float = 0.9
## Part du soleil que prennent les nuages, et ce que le ciel rend à la place.
const CLOUD_SHADE: float = 0.3
const CLOUD_GLOW: float = 0.12
## Certains soirs et matins flamboient : l'or près du jour est plus vif, jusqu'à cette part.
const MOST_BLAZE: float = 0.25

## Part d'éclairage des lanternes, lue par chaque `NightLamp`.
static var lamps: float = 0.0
## Vrai du crépuscule à l'aurore : ouvriers et habitants rentrent chez eux.
static var is_rest: bool = false

var _sun: DirectionalLight3D
var _environment: Environment
var _day_sun: Color
var _day_energy: float
var _day_angles: Vector3
var _day_ambient: Color
var _day_ambient_energy: float
var _day_sky: Color
var _balance: Balance
var _time: float = 0.0
var _sky_seed: int = 0
var _clouds: float = 0.0
var _blaze: float = 0.0
var _night: float = -1.0
var _is_morning: bool = false
var _moon: DayCycle.Moon = DayCycle.Moon.HALF


func setup(sun: DirectionalLight3D, environment: Environment) -> void:
	_sun = sun
	_environment = environment
	_day_sun = sun.light_color
	_day_energy = sun.light_energy
	_day_angles = sun.rotation_degrees
	_day_ambient = environment.ambient_light_color
	_day_ambient_energy = environment.ambient_light_energy
	_day_sky = environment.background_color
	show_night(0.0)


func show_view(view: PlayerView) -> void:
	_balance = view.balance()
	_time = view.time
	_sky_seed = view.sky_seed


## Entre deux vues, le temps continue de couler.
func _process(delta: float) -> void:
	if _balance == null:
		return
	_time += delta
	is_rest = not DayCycle.is_work_time(_balance, _time)
	var ambience: Ambience = Ambience.at(_balance, _time, _sky_seed)
	show_night(
		DayCycle.night_share(_balance, _time), DayCycle.is_morning(_balance, _time),
		DayCycle.moon(_balance, _time), ambience.clouds, ambience.blaze
	)


## 0 : plein jour. 1 : pleine nuit. `is_morning` : la nuit s'en va.
func show_night(
	night: float, is_morning: bool = false, moon: DayCycle.Moon = DayCycle.Moon.HALF,
	clouds: float = 0.0, blaze: float = 0.0
) -> void:
	if (
		is_equal_approx(night, _night) and is_morning == _is_morning and moon == _moon
		and clouds == _clouds and blaze == _blaze
	):
		return
	_night = night
	_is_morning = is_morning
	_moon = moon
	_clouds = clouds
	_blaze = blaze
	lamps = smoothstep(LAMPS_FROM, LAMPS_TO, night)
	RenderingServer.global_shader_parameter_set(NIGHT, smoothstep(0.3, 1.0, night))
	RenderingServer.global_shader_parameter_set(MOON_LIGHT, MOON_GLINTS[moon])
	var setting: float = smoothstep(0.0, NEAR_NIGHT, night)
	var rising: float = smoothstep(0.5, 1.0, night)
	if night < 0.5:
		_sun.light_color = _tint(_day_sun, DAWN_SUNS if is_morning else DUSK_SUNS)
		_sun.light_energy = _day_energy * (1.0 - smoothstep(0.3, 0.5, night)) * (
			1.0 - CLOUD_SHADE * clouds
		)
		_sun.light_specular = 1.0
		_sun.rotation_degrees = Vector3(
			lerpf(_day_angles.x, LOW_SUN_HEIGHT, setting),
			_day_angles.y + (DAWN_TURN * setting if is_morning else 0.0), _day_angles.z
		)
	else:
		_sun.light_color = MOON
		_sun.light_energy = MOON_ENERGIES[moon] * rising
		_sun.light_specular = MOON_SHINE / MOON_ENERGIES[moon]
		_sun.rotation_degrees = MOON_ANGLES
	RenderingServer.global_shader_parameter_set(SUN_WAY, _sun.basis.z)
	_environment.ambient_light_color = _tint(
		_day_ambient, DAWN_AMBIENTS if is_morning else DUSK_AMBIENTS
	).lerp(NIGHT_AMBIENT, rising)
	_environment.ambient_light_energy = lerpf(
		_day_ambient_energy + TWILIGHT_GLOW * setting, NIGHT_AMBIENT_ENERGIES[moon], rising
	) + CLOUD_GLOW * clouds
	_environment.background_color = _tint(
		_day_sky, DAWN_SKIES if is_morning else DUSK_SKIES
	).lerp(NIGHT_SKY, rising)
	# Sans Vulkan, le halo changerait toutes les couleurs.
	_environment.glow_enabled = lamps > 0.0 and _has_halo()
	_environment.glow_intensity = HALO * lamps


## Du plein jour à la teinte proche du jour, puis à celle proche de la nuit.
func _tint(day: Color, tints: Array[Color]) -> Color:
	return day.lerp(_blazing(tints[0]), smoothstep(0.0, NEAR_DAY, _night)).lerp(
		tints[1], smoothstep(NEAR_DAY, NEAR_NIGHT, _night)
	)


func _blazing(tint: Color) -> Color:
	return Color.from_hsv(tint.h, minf(tint.s * (1.0 + MOST_BLAZE * _blaze), 1.0), tint.v)


func _has_halo() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"


## L'écran de lancement et la partie suivante commencent en plein jour.
func _exit_tree() -> void:
	lamps = 0.0
	is_rest = false
	RenderingServer.global_shader_parameter_set(NIGHT, 0.0)
