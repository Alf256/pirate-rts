class_name DayLight
extends Node
## Lumière de la partie selon l'heure : soleil, crépuscule, puis clair de lune. La mer,
## les fenêtres, les lanternes et le brouillard lisent la nuit dans le réglage `night` des
## shaders. Le plein jour garde les réglages de match_scene.tscn.

const NIGHT: StringName = &"night"
const DUSK_SUN: Color = Color(1.0, 0.46, 0.2)
const DUSK_SUN_HEIGHT: float = -13.0
const DUSK_AMBIENT: Color = Color(0.62, 0.5, 0.74)
const DUSK_SKY: Color = Color(0.36, 0.3, 0.42)
const MOON: Color = Color(0.42, 0.6, 1.0)
const MOON_ENERGY: float = 0.65
const MOON_ANGLES: Vector3 = Vector3(-52.0, 28.0, 0.0)
const NIGHT_AMBIENT: Color = Color(0.2, 0.34, 0.62)
const NIGHT_AMBIENT_ENERGY: float = 0.36
const NIGHT_SKY: Color = Color(0.02, 0.05, 0.13)
## Les lanternes s'allument pendant le crépuscule.
const LAMPS_FROM: float = 0.3
const LAMPS_TO: float = 0.75
const HALO: float = 0.9

## Part d'éclairage des lanternes, lue par chaque `NightLamp`.
static var lamps: float = 0.0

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
var _night: float = -1.0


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


## Entre deux vues, le temps continue de couler.
func _process(delta: float) -> void:
	if _balance == null:
		return
	_time += delta
	show_night(DayCycle.night_share(_balance, _time))


## 0 : plein jour. 1 : pleine nuit.
func show_night(night: float) -> void:
	if is_equal_approx(night, _night):
		return
	_night = night
	lamps = smoothstep(LAMPS_FROM, LAMPS_TO, night)
	RenderingServer.global_shader_parameter_set(NIGHT, smoothstep(0.3, 1.0, night))
	var setting: float = smoothstep(0.0, 0.5, night)
	var rising: float = smoothstep(0.5, 1.0, night)
	if night < 0.5:
		_sun.light_color = _day_sun.lerp(DUSK_SUN, setting)
		_sun.light_energy = _day_energy * (1.0 - smoothstep(0.3, 0.5, night))
		_sun.rotation_degrees = Vector3(
			lerpf(_day_angles.x, DUSK_SUN_HEIGHT, setting), _day_angles.y, _day_angles.z
		)
	else:
		_sun.light_color = MOON
		_sun.light_energy = MOON_ENERGY * rising
		_sun.rotation_degrees = MOON_ANGLES
	_environment.ambient_light_color = _day_ambient.lerp(DUSK_AMBIENT, setting).lerp(NIGHT_AMBIENT, rising)
	_environment.ambient_light_energy = lerpf(_day_ambient_energy, NIGHT_AMBIENT_ENERGY, rising)
	_environment.background_color = _day_sky.lerp(DUSK_SKY, setting).lerp(NIGHT_SKY, rising)
	# Sans Vulkan, le halo changerait toutes les couleurs.
	_environment.glow_enabled = lamps > 0.0 and _has_halo()
	_environment.glow_intensity = HALO * lamps


func _has_halo() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"


## L'écran de lancement et la partie suivante commencent en plein jour.
func _exit_tree() -> void:
	lamps = 0.0
	RenderingServer.global_shader_parameter_set(NIGHT, 0.0)
