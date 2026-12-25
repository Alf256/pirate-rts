class_name NightLamp
extends OmniLight3D
## Lumière chaude des lanternes d'un navire, d'un bâtiment ou d'un groupe de colons ou de
## soldats, allumée la nuit.

const FLAME: Color = Color(1.0, 0.56, 0.2)
const ENERGY: float = 11.0
const REACH: float = 15.0
## Au-dessus du toit, du côté de la caméra, pour éclairer les façades qu'on voit.
const PLACE: Vector3 = Vector3(1.6, 3.4, 1.6)
## Sur un navire, plus faible et près du pont : elle éblouirait dans les voiles. Le reste
## vient des halos de ses lanternes.
const SHIP_ENERGY: float = 5.0
const SHIP_REACH: float = 10.0
const SHIP_PLACE: Vector3 = Vector3(2.4, 1.9, 2.4)
## Lanterne à la main : assez pour repérer un groupe loin du port.
const CARRIED_ENERGY: float = 3.5
const CARRIED_REACH: float = 5.5
const CARRIED_PLACE: Vector3 = Vector3(0.7, 1.5, 0.7)

var _energy: float
var _place: Vector3
var _flicker: float = randf() * TAU


static func hang(model: Node3D) -> void:
	_light(model, ENERGY, REACH, PLACE)


static func sail(model: Node3D) -> void:
	_light(model, SHIP_ENERGY, SHIP_REACH, SHIP_PLACE)


static func carry(group: Node3D) -> void:
	_light(group, CARRIED_ENERGY, CARRIED_REACH, CARRIED_PLACE)


static func _light(bearer: Node3D, energy: float, reach: float, place: Vector3) -> void:
	var lamp := NightLamp.new()
	lamp._energy = energy
	lamp._place = place
	lamp.light_color = FLAME
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.3
	lamp.light_specular = 0.2
	lamp.visible = false
	bearer.add_child(lamp)


func _process(delta: float) -> void:
	visible = DayLight.lamps > 0.0
	if not visible:
		return
	_flicker += delta
	light_energy = _energy * DayLight.lamps * (1.0 + 0.05 * sin(_flicker * 7.0) + 0.04 * sin(_flicker * 17.0))
	global_position = (get_parent() as Node3D).global_position + _place
