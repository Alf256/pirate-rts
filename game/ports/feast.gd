class_name Feast
extends Node3D
## La fête d'un village : un grand feu, une ronde et deux joueurs de tambour, tant qu'elle dure.
## On l'entend d'autant mieux que la caméra en est proche.

const MODEL: PackedScene = preload("res://assets/models/islander_feast.glb")
const DRUMS: AudioStreamWAV = preload("res://assets/sounds/feast_drums.wav")
const DANCE: String = "dance"
const LIGHT_COLOR: Color = Color(1.0, 0.62, 0.25)
const LIGHT_ENERGY: float = 3.0
const LIGHT_RANGE: float = 9.0
const FIRE_PLACE := Vector3(0.0, 1.6, 0.0)
## Taille du modèle, et rayon de sa place, en unités de carte.
const SIZE: float = 0.95
const RADIUS: float = 2.8
## Elle se tient à cette distance du milieu du village, entre les huttes et les premiers
## bâtiments, sur un sol sec et presque plat.
const DISTANCE: float = 8.2
const TURNS: int = 24
const DRY: float = 0.2
const STEEPEST: float = 1.8
## Ce que coûtent un arbre sur la place et une route qui la traverse. Le côté de la caméra, où
## les huttes ne cachent rien, vaut 1.
const TREE_COST: float = 0.3
const ROAD_COST: float = 1.5
## Le plus fort que l'on entende, de 0 à 1, et le zoom jusqu'auquel rien ne s'affaiblit.
const LOUDNESS: float = 0.6
const NEAR_ZOOM: float = 45.0
## Montée et descente du son, en part du volume par seconde.
const FADE: float = 0.8

var _light := OmniLight3D.new()
var _drums := AudioStreamPlayer.new()
var _volume: float = 0.0
var _time: float = 0.0


func _init() -> void:
	var model: Node3D = FactionModels.create(MODEL)
	model.scale *= SIZE
	add_child(model)
	var player: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
	for title: StringName in player.get_animation_list():
		if String(title).begins_with(DANCE):
			player.get_animation(title).loop_mode = Animation.LOOP_LINEAR
			player.play(title)
	_light.light_color = LIGHT_COLOR
	_light.omni_range = LIGHT_RANGE
	_light.position = FIRE_PLACE
	add_child(_light)
	var loop: AudioStreamWAV = DRUMS.duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
	_drums.stream = loop
	_drums.volume_db = linear_to_db(0.0)
	add_child(_drums)


## La meilleure place autour de ce village, sur la carte, ou `Vector2.INF` : rien n'est assez
## plat ni assez sec. `ground` donne la hauteur du sol en un point.
static func place_near(map: SeaMap, port: Port, ground: Callable) -> Vector2:
	var forest: Forest = map.forest()
	var front := Vector2(MatchCamera.OFFSET.x, MatchCamera.OFFSET.z).normalized()
	var best: Vector2 = Vector2.INF
	var best_worth: float = -INF
	for turn: int in TURNS:
		var side: Vector2 = Vector2.from_angle(TAU * turn / TURNS)
		var place: Vector2 = port.position + side * DISTANCE
		if not _is_open(port, place, ground):
			continue
		var worth: float = side.dot(front) - TREE_COST * forest.near(place, RADIUS).size()
		if _is_crossed(port, place):
			worth -= ROAD_COST
		if worth > best_worth:
			best_worth = worth
			best = place
	return best


static func _is_open(port: Port, place: Vector2, ground: Callable) -> bool:
	for building: Vector2 in port.building_places:
		if building.distance_to(place) < RADIUS * 2.0:
			return false
	var lowest: float = ground.call(place)
	var highest: float = lowest
	for turn: int in 8:
		var height: float = ground.call(place + Vector2.from_angle(TAU * turn / 8) * RADIUS)
		lowest = minf(lowest, height)
		highest = maxf(highest, height)
	return lowest >= DRY and highest - lowest <= STEEPEST


static func _is_crossed(port: Port, place: Vector2) -> bool:
	for road: PackedVector2Array in port.roads:
		for index: int in range(1, road.size()):
			if Geometry2D.get_closest_point_to_segment(
				place, road[index - 1], road[index]
			).distance_to(place) < RADIUS:
				return true
	return false


func _ready() -> void:
	_drums.play()


func _process(delta: float) -> void:
	_time += delta
	_light.light_energy = LIGHT_ENERGY * (1.0 + 0.12 * sin(_time * 9.0) + 0.08 * sin(_time * 23.0))
	_volume = move_toward(_volume, _heard(), FADE * delta)
	_drums.volume_db = linear_to_db(_volume)


## De 0, trop loin ou hors de l'écran, à `LOUDNESS`.
func _heard() -> float:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return 0.0
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var gap: float = camera.unproject_position(global_position).distance_to(screen / 2.0) / screen.y
	return loudness(gap, camera.size)


## `gap` : écart au milieu de l'écran, en hauteurs d'écran.
static func loudness(gap: float, zoom: float) -> float:
	return LOUDNESS * clampf(1.5 - gap * 1.5, 0.0, 1.0) * minf(NEAR_ZOOM / zoom, 1.0)
