class_name Herd
extends AnimalGroup
## Cerfs, moutons, blaireaux, agoutis ou pintades d'un gisement de gibier. Chacun va et vient
## entre quelques touffes d'herbe et s'arrête à chacune.

const MODELS: Array[PackedScene] = [
	preload("res://assets/models/deer.glb"),
	preload("res://assets/models/sheep.glb"),
	preload("res://assets/models/badger.glb"),
	preload("res://assets/models/agouti.glb"),
	preload("res://assets/models/guinea_fowl.glb"),
]
const SCALES: Array[float] = [
	ModelScale.DEER, ModelScale.SHEEP, ModelScale.BADGER, ModelScale.AGOUTI, ModelScale.GUINEA_FOWL,
]
## Le blaireau dessiné trotte (0), creuse (1) ou se dresse (2) : `cartoon_animals.py`.
const CARTOON_BADGER: PackedScene = preload("res://assets/models/cartoon_badger.glb")
const BADGER: int = 2
const RESTING_ATTITUDES: int = 2
## Les petites pattes vont plus vite et plus loin, par rapport à leur longueur.
const RATES: Array[float] = [7.0, 7.0, 7.0, 12.0, 11.0]
const STRIDES: Array[float] = [0.35, 0.35, 0.35, 0.7, 0.6]
const LEG_HEIGHTS: Array[float] = [1.2, 0.7, 0.55, 0.17, 0.15]
## Les animaux tournent autour du camp, sans le traverser.
const INNER_RADIUS: float = 7.0
const OUTER_RADIUS: float = 11.5
const STEP_ANGLE: float = 0.45
const STOPS: int = 3
const SPEED: float = 0.62
## La fourrure de chaque espèce que l'on dépèce.
const FURS: Dictionary[int, Color] = {
	0: Color(0.62, 0.34, 0.17), 1: Color(0.85, 0.79, 0.68), 2: Color(0.33, 0.31, 0.3),
	3: Color(0.45, 0.28, 0.14),
}
const LOWEST_GROUND: float = 0.8
const ATTEMPTS: int = 200


class Walk:
	extends RefCounted
	## Aller-retour : le dernier arrêt ramène au premier.
	var stops: PackedVector3Array = []
	var rest: float
	var offset: float


## Un coup de feu les fait fuir d'autant, en unités de carte, puis ils reviennent.
const FLIGHT: float = 3.5
const FLIGHT_TIME: float = 1.6
const CALM_AFTER: float = 6.0
const RETURN_TIME: float = 7.0
const NONE: int = -1

## Des trappeurs vivent ici : la bête prise attend qu'ils viennent la tirer.
var has_hunters: bool = false:
	set(value):
		has_hunters = value
		if not value:
			release()

var _walks: Array[Walk] = []
var _ground: Callable
var _center: Vector2
var _species: int
var _left: int = NONE
## Celle que les trappeurs viennent chercher, et l'instant où elle s'est arrêtée, ou `NONE`.
var _prey: int = NONE
var _held_at: float = NONE
## D'où est parti le coup, dans le repère du groupe, et quand.
var _shot_from: Vector3
var _shot_at: float = -INF
var _scale: float = 1.0
var _has_attitudes: bool = false


## `ground` donne la hauteur du sol en un point de la carte.
func settle(center: Vector2, ground: Callable, random_seed: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	_ground = ground
	_center = center
	for index: int in Balance.new().herd_size:
		var stops: PackedVector3Array = _find_stops(center, ground, random)
		if stops.is_empty():
			continue
		var walk := Walk.new()
		walk.stops = stops
		walk.rest = random.randf_range(3.0, 7.0)
		walk.offset = random.randf_range(0.0, 60.0)
		_walks.append(walk)
	var species: int = random_seed % MODELS.size()
	_species = species
	_has_attitudes = ArtStyle.is_cartoon and species == BADGER
	_scale = ModelScale.CARTOON_BADGER if _has_attitudes else SCALES[species]
	gather(CARTOON_BADGER if _has_attitudes else MODELS[species], _walks.size(), OUTER_RADIUS + 10.0, {
		&"rate": RATES[species], &"stride": STRIDES[species], &"leg_height": LEG_HEIGHTS[species],
	})


## Animaux qui restent à prendre. Le dernier pris reste le temps que les trappeurs le tirent.
func show_left(count: int) -> void:
	if has_hunters and count == _left - 1 and _prey == NONE:
		_prey = count
	elif count != _left:
		release()
	_left = count
	multimesh.visible_instance_count = count + int(_prey != NONE)


## Une bête attend les trappeurs.
func has_prey() -> bool:
	return _prey != NONE


## Elle s'arrête là pour brouter. `effort` dit ce qu'il en coûte d'aller en ce point de la carte,
## ou INF : la moins loin prend sa place, et l'on n'y voit rien. Renvoie faux si aucune ne convient.
func hold_prey(effort: Callable) -> bool:
	var best: int = NONE
	var least: float = INF
	for index: int in range(_prey, -1, -1):
		var cost: float = effort.call(MapSpace.to_map(transform * pose(index, _time).origin))
		if cost < least:
			least = cost
			best = index
	if best == NONE:
		release()
		return false
	var walk: Walk = _walks[best]
	_walks[best] = _walks[_prey]
	_walks[_prey] = walk
	_held_at = _time
	return true


func prey_place() -> Vector2:
	return MapSpace.to_map(transform * pose(_prey, _time).origin)


## Le coup est parti de là : la bête tombe, les autres s'enfuient.
func shoot_prey(from: Vector2) -> Prey:
	var model: Mesh = multimesh.mesh
	var prey: Prey = Prey.create(model, transform * pose(_prey, _time), _species == 0)
	release()
	_shot_from = transform.affine_inverse() * MapSpace.to_scene(from)
	_shot_at = _time
	return prey


## La bête attendue disparaît, comme toutes celles que l'on prend loin des yeux.
func release() -> void:
	if _prey == NONE:
		return
	_prey = NONE
	_held_at = NONE
	multimesh.visible_instance_count = _left


## Une pintade se rapporte avec ses plumes.
func is_skinned() -> bool:
	return FURS.has(_species)


func fur() -> Color:
	return FURS.get(_species, Color.WHITE)


func pose(index: int, at: float) -> Transform3D:
	if index == _prey and _held_at != NONE:
		at = _held_at
	var walk: Walk = _walks[index]
	var left: float = _time_in_round(walk, at)
	var last: int = walk.stops.size()
	for leg: int in last:
		var from: Vector3 = walk.stops[leg]
		var to: Vector3 = walk.stops[(leg + 1) % last]
		var duration: float = from.distance_to(to) / SPEED
		if left < duration + walk.rest:
			var place: Vector3 = from.lerp(to, minf(left / duration, 1.0))
			return _sized(facing(place, Vector3(to.x - from.x, 0.0, to.z - from.z)))
		left -= duration + walk.rest
	return _sized(facing(walk.stops[0], Vector3.RIGHT))


## Elle s'écarte du coup de feu, puis revient à sa promenade.
func shown_pose(index: int) -> Transform3D:
	var shown: Transform3D = super(index)
	var since: float = _time - _shot_at
	var far: float = _flight(since)
	if far <= 0.0:
		return shown
	var away := Vector3(shown.origin.x - _shot_from.x, 0.0, shown.origin.z - _shot_from.z).normalized()
	var goal: Vector3 = shown.origin + away * far
	var height: float = _ground.call(_center + MapSpace.to_map(goal))
	if height < LOWEST_GROUND:
		return shown
	goal.y = height - position.y
	return _sized(facing(goal, away if since < CALM_AFTER else -away))


static func _flight(since: float) -> float:
	return FLIGHT * (
		smoothstep(0.0, FLIGHT_TIME, since)
		- smoothstep(CALM_AFTER, CALM_AFTER + RETURN_TIME, since)
	) if since >= 0.0 and since < INF else 0.0


func _sized(place: Transform3D) -> Transform3D:
	return place.scaled_local(Vector3.ONE * _scale)


func pace(index: int, at: float) -> float:
	if index == _prey and _held_at != NONE:
		return 0.0
	if _flight(at - _shot_at) != _flight(at - _shot_at + 0.05):
		return 1.0
	var walk: Walk = _walks[index]
	var left: float = _time_in_round(walk, at)
	for leg: int in walk.stops.size():
		var to: Vector3 = walk.stops[(leg + 1) % walk.stops.size()]
		var duration: float = walk.stops[leg].distance_to(to) / SPEED
		if left < duration + walk.rest:
			return 1.0 if left < duration else 0.0
		left -= duration + walk.rest
	return 0.0


## À chaque arrêt, l'un creuse pendant que son voisin se dresse.
func attitude(index: int, at: float) -> int:
	if not _has_attitudes or pace(index, at) > 0.0:
		return 0
	var walk: Walk = _walks[index]
	var left: float = _time_in_round(walk, at)
	var stop: int = 0
	while stop < walk.stops.size() - 1:
		var next: Vector3 = walk.stops[stop + 1]
		left -= walk.stops[stop].distance_to(next) / SPEED + walk.rest
		if left < 0.0:
			break
		stop += 1
	return 1 + (index + stop) % RESTING_ATTITUDES


func _time_in_round(walk: Walk, at: float) -> float:
	var round_time: float = walk.rest * walk.stops.size()
	for leg: int in walk.stops.size():
		round_time += walk.stops[leg].distance_to(walk.stops[(leg + 1) % walk.stops.size()]) / SPEED
	return fposmod(at + walk.offset, round_time)


## Arrêts sur la terre ferme, dans le repère du groupe, puis les mêmes au retour.
func _find_stops(
	center: Vector2, ground: Callable, random: RandomNumberGenerator
) -> PackedVector3Array:
	var level: float = ground.call(center)
	for _attempt: int in ATTEMPTS:
		var angle: float = random.randf() * TAU
		var stops: PackedVector3Array = []
		for step: int in STOPS:
			var spot := Vector2.from_angle(angle + step * STEP_ANGLE) * random.randf_range(
				INNER_RADIUS, OUTER_RADIUS
			)
			var height: float = ground.call(center + spot)
			if height < LOWEST_GROUND:
				break
			stops.append(Vector3(spot.x, height - level, spot.y))
		if stops.size() == STOPS:
			for step: int in range(STOPS - 2, 0, -1):
				stops.append(stops[step])
			return stops
	return []
