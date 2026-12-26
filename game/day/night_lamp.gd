class_name NightLamp
extends OmniLight3D
## Lumière chaude des lanternes d'un navire, d'un bâtiment ou d'un groupe d'ouvriers ou de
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
## Lanterne plantée au bord d'une route : elle n'éclaire que la chaussée autour d'elle.
const POST_ENERGY: float = 4.0
const POST_REACH: float = 5.5

## Lampes des ports et de leurs bâtiments, qui se partagent la lumière.
const TOWN: StringName = &"town_lamps"

var _energy: float
## Part de cette énergie quand d'autres lampes éclairent le même endroit.
var _share: float = 1.0
var _place: Vector3
## Reste du côté de la caméra quand la vue tourne.
var _faces_camera: bool = true
var _flicker: float = randf() * TAU


static func hang(model: Node3D) -> void:
	_light(model, ENERGY, REACH, PLACE, TOWN)


static func sail(model: Node3D) -> void:
	_light(model, SHIP_ENERGY, SHIP_REACH, SHIP_PLACE)


static func carry(group: Node3D) -> void:
	_light(group, CARRIED_ENERGY, CARRIED_REACH, CARRIED_PLACE)


## `flame` : place de la flamme par rapport au pied de la lanterne.
static func post(lantern: Node3D, flame: Vector3) -> void:
	_light(lantern, POST_ENERGY, POST_REACH, flame)._faces_camera = false


static func _light(
	bearer: Node3D, energy: float, reach: float, place: Vector3, group: StringName = &""
) -> NightLamp:
	var lamp := NightLamp.new()
	lamp._energy = energy
	lamp._place = place
	lamp.light_color = FLAME
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.3
	lamp.light_specular = 0.2
	lamp.visible = false
	if not group.is_empty():
		lamp.add_to_group(group)
	bearer.add_child(lamp)
	return lamp


func _enter_tree() -> void:
	_share_town()


func _exit_tree() -> void:
	_share_town()


## Une fois les bâtiments posés à leur place, ou retirés.
func _share_town() -> void:
	if is_in_group(TOWN):
		get_tree().call_group_flags(
			SceneTree.GROUP_CALL_DEFERRED | SceneTree.GROUP_CALL_UNIQUE, TOWN, &"_find_share"
		)


## Sans cela, les lumières de bâtiments serrés s'ajoutent et blanchissent le sable.
func _find_share() -> void:
	if not is_inside_tree():
		return
	var here: Vector3 = (get_parent() as Node3D).global_position
	var crowd: float = 1.0
	for other: Node in get_tree().get_nodes_in_group(TOWN):
		if other != self:
			var there: Vector3 = (other.get_parent() as Node3D).global_position
			crowd += maxf(1.0 - here.distance_to(there) / REACH, 0.0)
	_share = 1.0 / crowd


func _process(delta: float) -> void:
	visible = DayLight.lamps > 0.0
	if not visible:
		return
	_flicker += delta
	light_energy = _energy * _share * DayLight.lamps * (1.0 + 0.05 * sin(_flicker * 7.0) + 0.04 * sin(_flicker * 17.0))
	var camera := get_viewport().get_camera_3d() as MatchCamera
	var turn: float = camera.yaw() if _faces_camera and camera != null else 0.0
	global_position = (get_parent() as Node3D).global_position + _place.rotated(Vector3.UP, turn)
