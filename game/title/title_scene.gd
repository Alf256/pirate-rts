class_name TitleScene
extends Node3D
## Décor animé de l'écran de lancement : un navire pirate fait le tour d'une île
## habitée, et la caméra le suit au ras de l'eau. Aucune partie ne tourne derrière.

## Autour du milieu de l'île.
const HERO_RADIUS: float = 130.0
const HERO_SPEED: float = 3.4
const START_ANGLE: float = 1.35
const PORT_ANGLE: float = 1.62
## Caméra, par rapport au navire : plus au large, en avance sur lui et au-dessus de l'eau.
const CAMERA_OUT: float = 19.0
const CAMERA_AHEAD: float = 0.03
const CAMERA_HEIGHT: float = 4.6
## Point visé : à gauche du navire, pour laisser la place du menu.
const AIM_AHEAD: float = 5.5
const AIM_HEIGHT: float = 5.4
## Au lancement, la caméra descend du ciel jusqu'à sa place.
const ARRIVAL: float = 5.0
## La ville du décor reste serrée autour de son port.
const TOWN_REACH: float = 40.0
const ARRIVAL_HEIGHT: float = 26.0
## Le soleil garde sa place dans l'image : à droite, un peu derrière la caméra.
const SUN_SIDE: float = 1.25
const SUN_HEIGHT: float = 0.42

## Plus verte que dans une partie : de près, le ciel bleu s'y reflète.
const DEEP_WATER: Color = Color(0.0, 0.46, 0.55)
const CLEAR_WATER: Color = Color(0.05, 0.66, 0.68)

const HOUSES: Array[int] = [
	Building.TOWER, Building.DISTILLERY, Building.TAVERN, Building.WAREHOUSE,
	Building.CLOTH_WORKSHOP, Building.SHIPYARD,
]

static var _map: SeaMap

var _time: float = 0.0
## Ils accompagnent le navire.
var _gulls := Flock.new()
var _dolphins := Pod.new()

@onready var _map_display: MapDisplay = $MapDisplay
@onready var _sea: Sea = $Sea
@onready var _camera: Camera3D = $Camera
@onready var _sun: DirectionalLight3D = $Sun
@onready var _hero: TitleShip = $Hero


func _ready() -> void:
	var map: SeaMap = _island()
	_map_display.show_map(map)
	_map_display.hide_limits()
	_sea.show_shore(_map_display.shore)
	var water: ShaderMaterial = _sea.mesh.surface_get_material(0)
	water.set_shader_parameter(&"deep", DEEP_WATER)
	water.set_shader_parameter(&"middle", CLEAR_WATER)
	_found_town(map)
	_hero.set_course(Faction.PIRATE, HERO_RADIUS, HERO_SPEED, START_ANGLE)
	($Merchant as TitleShip).set_course(Faction.SPANISH, HERO_RADIUS - 24.0, -2.6, START_ANGLE + 0.6)
	($Escort as TitleShip).set_course(Faction.FRENCH, HERO_RADIUS + 90.0, 2.2, START_ANGLE + 2.6)
	add_child(_gulls)
	_gulls.scale = Vector3.ONE * ModelScale.GULL
	_gulls.take_off()
	add_child(_dolphins)
	_dolphins.scale = Vector3.ONE * ModelScale.DOLPHIN
	_dolphins.dive()
	_follow_hero()


func _process(delta: float) -> void:
	_time += delta
	_follow_hero()


func _follow_hero() -> void:
	var angle: float = _hero.angle()
	var arriving: float = 1.0 - smoothstep(0.0, ARRIVAL, _time)
	var out := Vector2.from_angle(angle + CAMERA_AHEAD + sin(_time * 0.07) * 0.018)
	var along: Vector2 = Vector2.from_angle(angle).orthogonal() * -1.0
	var eye: Vector3 = MapSpace.to_scene(
		out * (HERO_RADIUS + CAMERA_OUT + sin(_time * 0.11) * 3.0 + arriving * 14.0)
	)
	eye.y = CAMERA_HEIGHT + sin(_time * 0.19) * 0.7 + arriving * ARRIVAL_HEIGHT
	var aim: Vector3 = MapSpace.to_scene(
		Vector2.from_angle(angle) * HERO_RADIUS + along * AIM_AHEAD
	)
	aim.y = AIM_HEIGHT
	_camera.look_at_from_position(eye, aim)
	_gulls.position = _hero.position + Vector3.UP * 2.5
	_dolphins.position = MapSpace.to_scene(
		Vector2.from_angle(angle) * (HERO_RADIUS - 21.0) + along * 12.0
	)
	var sight: Vector3 = (aim - eye).normalized()
	var sun: Vector3 = Vector3(sight.x, 0.0, sight.z).normalized().rotated(Vector3.UP, -SUN_SIDE - 0.5)
	sun.y = SUN_HEIGHT
	_sun.look_at_from_position(sun, Vector3.ZERO)


## Port pirate au bord d'une baie, avec sa ville.
func _found_town(map: SeaMap) -> void:
	var place: Vector2 = map.start_ports[0]
	var port: PortNode = $Port
	port.position = MapSpace.to_scene(place)
	port.face(map.seaward(place), _map_display.ground_height)
	port.set_faction(Faction.PIRATE)
	port.set_enemy(false)
	port.show_signs(false)
	port.show_level(3)
	var balance := Balance.new()
	var taken: PackedVector2Array = []
	var houses: PackedInt32Array = []
	var felled: Dictionary[int, bool] = {}
	for tree: int in map.forest().near(place, TOWN_REACH):
		felled[tree] = true
	for building: int in HOUSES:
		if PortExtension.is_extension(building):
			houses.append(building)
			taken.append(PortExtension.place_of(map, place, building))
			continue
		for spot: Vector2 in _spots_around(place, TOWN_REACH):
			if BuildingGround.rejection_for(balance, map, felled, place, taken, building, spot).is_empty():
				houses.append(building)
				taken.append(spot)
				break
	var grounds: PackedVector2Array = taken.duplicate()
	for wing: PortWing in map.port_plan(place).wings.values():
		grounds.append_array(wing.spine())
	_map_display.level_town(0, grounds)
	for index: int in taken.size():
		var spot: Vector2 = taken[index]
		# On les voit du large : leur façade regarde l'eau.
		var wing: PortWing = map.port_plan(place).wings.get(houses[index])
		var front: Vector2 = map.seaward(place) if wing == null else wing.heading()
		port.add_building(houses[index], spot, MapSpace.to_yaw(front.angle()), wing)
		_map_display.build_on(spot, balance.building_radius)
	for spot: Vector2 in grounds:
		_map_display.build_on(spot, balance.building_radius)


func _spots_around(place: Vector2, reach: float) -> PackedVector2Array:
	var spots: PackedVector2Array = []
	for distance: int in range(10, int(reach), 2):
		for turn: int in 24:
			spots.append(place + Vector2.from_angle(TAU * turn / 24.0) * distance)
	return spots


## Toujours la même : elle ne se calcule qu'une fois.
static func _island() -> SeaMap:
	if _map != null:
		return _map
	_map = SeaMap.new()
	_map.bounds = Rect2(-300, -300, 600, 600)
	var coast: PackedVector2Array = []
	for index: int in 72:
		var angle: float = TAU * index / 72.0
		var radius: float = (
			74.0 + 9.0 * sin(angle * 2.0 + 0.8) + 6.0 * sin(angle * 3.0 + 2.1)
			+ 3.5 * sin(angle * 7.0) + 2.0 * sin(angle * 13.0 + 1.0)
			# La baie du port.
			- 15.0 * exp(-pow(angle_difference(PORT_ANGLE, angle) / 0.2, 2.0))
		)
		coast.append(Vector2.from_angle(angle) * radius)
	_map.islands = [coast]
	_map.start_ports = [_map.closest_coast_point(Vector2.from_angle(PORT_ANGLE) * 66.0)]
	return _map
