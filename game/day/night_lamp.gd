class_name NightLamp
extends OmniLight3D
## Lumière chaude des lanternes d'un navire ou d'un bâtiment, allumée la nuit.

const FLAME: Color = Color(1.0, 0.56, 0.2)
const ENERGY: float = 11.0
const REACH: float = 15.0
## Au-dessus du toit, du côté de la caméra, pour éclairer les façades qu'on voit.
const PLACE: Vector3 = Vector3(1.6, 3.4, 1.6)

var _flicker: float = randf() * TAU


static func hang(model: Node3D) -> void:
	var lamp := NightLamp.new()
	lamp.light_color = FLAME
	lamp.omni_range = REACH
	lamp.omni_attenuation = 1.3
	lamp.light_specular = 0.2
	lamp.visible = false
	model.add_child(lamp)


func _process(delta: float) -> void:
	visible = DayLight.lamps > 0.0
	if not visible:
		return
	_flicker += delta
	light_energy = ENERGY * DayLight.lamps * (1.0 + 0.05 * sin(_flicker * 7.0) + 0.04 * sin(_flicker * 17.0))
	global_position = (get_parent() as Node3D).global_position + PLACE
