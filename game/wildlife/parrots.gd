class_name Parrots
extends AnimalGroup
## Volée d'aras posée au sommet des arbres. Elle change de cime de temps en temps, traverse
## parfois son île, et s'envole quand son arbre tombe ou que des soldats approchent.


## Un ara et son dernier vol. Avant `leaves_at` il est posé en `from`, après `lands_at` en `to`.
class Bird:
	extends RefCounted
	## Arbre où il est posé, ou vers lequel il vole. `Forest.NO_TREE` : il reste en l'air.
	var tree: int = Forest.NO_TREE
	var from: Vector3
	var to: Vector3
	## Points qui courbent la trajectoire.
	var rise: Vector3
	var fall: Vector3
	var leaves_at: float = 0.0
	var lands_at: float = 0.0
	## Vrai s'il était déjà en l'air au début de ce vol.
	var was_flying: bool = false
	## Direction du regard, posé en `from` puis en `to`.
	var heading: Vector3 = Vector3.RIGHT
	var next_heading: Vector3 = Vector3.RIGHT


const MODELS: Array[PackedScene] = [
	preload("res://assets/models/parrot_red.glb"),
	preload("res://assets/models/parrot_blue.glb"),
	preload("res://assets/models/parrot_green.glb"),
]
const FEWEST: int = 2
const MOST: int = 6
const MOTION: Dictionary[StringName, float] = {
	&"rate": 11.0, &"flap": 0.42, &"fold": 0.12, &"bodies": 2.0,
}
## Arbres assez hauts pour que la volée se voie.
const SPECIES: Array[StringName] = [
	&"palm", &"palm_cluster", &"palm_royal", &"jungle_tree", &"fig", &"island_tree", &"kapok",
]
## Une volée tient dans ce rayon une fois posée.
const FLOCK_RADIUS: float = 9.0
## Arbres comparés avant de choisir le plus haut.
const CHOICES: int = 5
const ATTEMPTS: int = 40
## Une montagne plus proche que cela peut cacher un ara à la caméra : on le vérifie à
## chaque pas.
const SIGHT: float = 44.0
const SIGHT_STEP: float = 4.0
## Unités de carte par seconde.
const SPEED: float = 7.5
## Hauteur gardée au-dessus du sol en vol, au-dessus des plus grands arbres.
const CLEARANCE: float = 9.0
## Part de la courbe où il a pris toute sa hauteur : 0,2 puis 0,8 du trajet.
const TAKE_OFF_ARC: float = 0.16
## Repos entre deux vols, en secondes, et chance que le vol suivant traverse l'île.
const SHORTEST_REST: float = 9.0
const LONGEST_REST: float = 30.0
const CROSSING: float = 0.25
## Retard du dernier oiseau sur le premier, au départ d'un vol.
const STRAGGLING: float = 1.4
## Un ara effrayé part en même temps que les autres, et se pose au moins à cette distance.
const FRIGHT_DELAY: float = 0.35
const SAFE_DISTANCE: float = 24.0
## Secondes pour ouvrir ou fermer les ailes.
const TAKE_OFF: float = 0.45
## Posé, l'ara se tient presque droit, la queue pendante.
const PERCHED_PITCH: float = 0.95
## Du perchoir au milieu du corps, dans les unités du modèle.
const FEET: float = 0.36

var _birds: Array[Bird] = []
var _forest: Forest
var _felled: Dictionary[int, bool]
var _ground: Callable
## Arbres de ses deux coins de forêt, et leur espèce.
var _trees: PackedInt32Array = []
var _kinds: Array[StringName] = []
## Milieu de chaque coin, et celui où la volée se trouve.
var _haunts: PackedVector2Array = []
## Carrés de forêt où elle vit.
var _area: Rect2
var _haunt: int = 0
var _leaves_at: float = 0.0
var _random := RandomNumberGenerator.new()


## Vrai si une volée trouve assez d'arbres dans ce carré de forêt.
static func can_live_in(grove: Forest.Grove) -> bool:
	return _count_trees(grove) >= MOST * 3


## Arbre de ce carré où une volée se verrait au plus près de `home`, ou un point à l'infini.
static func closest_tree(
	forest: Forest, grove: Forest.Grove, ground: Callable, home: Vector2, reach: float
) -> Vector2:
	var closest := Vector2.INF
	if reach < INF and not grove.area.grow(reach).has_point(home):
		return closest
	for kind: StringName in SPECIES:
		if grove.trees.has(kind):
			for tree: int in grove.trees[kind]:
				var place: Vector2 = forest.position_of(tree)
				if place.distance_squared_to(home) < closest.distance_squared_to(home) and (
					is_in_sight(forest.place_of(tree).origin, ground)
				):
					closest = place
	return closest


## Vrai si aucune montagne ne cache ce point à la caméra.
static func is_in_sight(point: Vector3, ground: Callable) -> bool:
	var ahead: float = SIGHT_STEP
	while ahead <= SIGHT:
		var height: float = ground.call(Vector2(point.x, point.z) - Relief.AWAY_FROM_CAMERA * ahead)
		if height > point.y + ahead * Relief.SIGHT_SLOPE:
			return false
		ahead += SIGHT_STEP
	return true


## `haunts` : coins de forêt entre lesquels la volée va et vient. Elle se pose d'abord près de
## `home`. `felled` est la liste des arbres abattus que le joueur connaît, tenue par `MapDisplay`.
func settle(
	forest: Forest, haunts: Array[Forest.Grove], home: Vector2, ground: Callable,
	felled: Dictionary[int, bool], random_seed: int
) -> void:
	_forest = forest
	_ground = ground
	_felled = felled
	_random.seed = random_seed
	_area = haunts[0].area
	for grove: Forest.Grove in haunts:
		_area = _area.merge(grove.area)
		_haunts.append(grove.area.get_center())
		for kind: StringName in SPECIES:
			if grove.trees.has(kind):
				for tree: int in grove.trees[kind]:
					_trees.append(tree)
					_kinds.append(kind)
	position = MapSpace.to_scene(_area.get_center())
	for index: int in _random.randi_range(FEWEST, MOST):
		_birds.append(Bird.new())
	var center: Vector2 = closest_tree(forest, haunts[0], ground, home, INF)
	for bird: Bird in _birds:
		# Le premier prend l'arbre le plus proche : la volée reste près de chez elle.
		_choose_perch(bird, center, 0.5 if bird == _birds[0] else FLOCK_RADIUS)
		bird.from = bird.to
		bird.heading = Vector3.RIGHT.rotated(Vector3.UP, _random.randf() * TAU)
		bird.next_heading = bird.heading
	_rest(0.0)
	gather(
		MODELS[random_seed % MODELS.size()], _birds.size(),
		_area.size.length() / 2.0 + CLEARANCE * 3.0, MOTION
	)


func size() -> int:
	return _birds.size()


## Arbre où un ara est posé, ou `Forest.NO_TREE` s'il vole.
func perch(index: int, at: float) -> int:
	return Forest.NO_TREE if is_flying(index, at) else _birds[index].tree


func is_flying(index: int, at: float) -> bool:
	var bird: Bird = _birds[index]
	return bird.tree == Forest.NO_TREE or (at > bird.leaves_at and at < bird.lands_at)


## Ces arbres viennent de tomber : ceux qui y étaient posés, ou qui y allaient, s'en vont.
func lose_trees(trees: PackedInt32Array, at: float) -> void:
	for bird: Bird in _birds:
		if bird.tree in trees:
			_flee(bird, _forest.position_of(bird.tree), at)


## Quelque chose fait peur en ce point de la carte.
func scare(place: Vector2, reach: float, at: float) -> void:
	if not _area.grow(reach).has_point(place):
		return
	for index: int in _birds.size():
		var tree: int = perch(index, at)
		if tree != Forest.NO_TREE and _forest.position_of(tree).distance_to(place) < reach:
			# Déjà sur le départ : inutile de choisir deux fois.
			if at >= _birds[index].lands_at:
				_flee(_birds[index], place, at)


func pose(index: int, at: float) -> Transform3D:
	var bird: Bird = _birds[index]
	var heading: Vector3 = bird.heading if at <= bird.leaves_at else bird.next_heading
	var perched: Basis = facing(Vector3.ZERO, heading).basis * Basis(
		Vector3.BACK, PERCHED_PITCH + sin(at * 1.7 + index * 2.0) * 0.07
	)
	# De temps en temps il se tourne sur sa branche.
	perched = Basis(Vector3.UP, smoothstep(-0.2, 0.2, sin(at * 0.31 + index * 1.9)) * 0.9) * perched
	var spread: float = pace(index, at)
	var place: Vector3 = _place(bird, at)
	var shown: Basis = perched
	if spread > 0.0:
		var ahead: Vector3 = _place(bird, at + 0.05) - _place(bird, at - 0.05)
		if not Vector2(ahead.x, ahead.z).is_zero_approx():
			shown = Basis(
				perched.get_rotation_quaternion().slerp(
					facing(Vector3.ZERO, ahead).basis.get_rotation_quaternion(), spread
				)
			)
	return Transform3D(shown * Basis.from_scale(Vector3.ONE * ModelScale.PARROT), place - position)


## Ailes repliées à 0, ouvertes à 1.
func pace(index: int, at: float) -> float:
	var bird: Bird = _birds[index]
	var opened: float = 1.0 if bird.was_flying else clampf((at - bird.leaves_at) / TAKE_OFF, 0.0, 1.0)
	var closed: float = 1.0 if bird.tree == Forest.NO_TREE else clampf(
		(bird.lands_at - at) / TAKE_OFF, 0.0, 1.0
	)
	return minf(opened, closed)


func _process(delta: float) -> void:
	live(now())
	super(delta)


## Même heure que l'affichage, même quand la volée est hors de l'écran.
static func now() -> float:
	return Time.get_ticks_msec() / 1000.0


## Fait partir la volée quand elle s'est assez reposée.
func live(at: float) -> void:
	for bird: Bird in _birds:
		if bird.tree == Forest.NO_TREE and at >= bird.lands_at:
			_fly(bird, _haunts[_haunt], at)
	if at < _leaves_at:
		return
	if at > _leaves_at + STRAGGLING:
		# Hors de l'écran, le temps a passé sans elle : elle ne part pas dès qu'on la regarde.
		_rest(at)
		return
	if _random.randf() < CROSSING:
		_haunt = (_haunt + 1) % _haunts.size()
	var center: Vector2 = _find_center()
	for bird: Bird in _birds:
		if at >= bird.lands_at:
			_fly(bird, center, at + _random.randf() * STRAGGLING)
	_rest(at)


func _rest(at: float) -> void:
	_leaves_at = at + _random.randf_range(SHORTEST_REST, LONGEST_REST)


func _flee(bird: Bird, danger: Vector2, at: float) -> void:
	var refuge: Vector2 = danger
	for _attempt: int in ATTEMPTS:
		refuge = _find_center()
		if refuge.distance_to(danger) > SAFE_DISTANCE + FLOCK_RADIUS:
			break
	_fly(bird, refuge, at + _random.randf() * FRIGHT_DELAY)


## Trajectoire courbe vers un arbre proche de `center`, au-dessus de tout le relief.
func _fly(bird: Bird, center: Vector2, leaves_at: float) -> void:
	bird.was_flying = bird.tree == Forest.NO_TREE or (
		leaves_at > bird.leaves_at and leaves_at < bird.lands_at
	)
	bird.from = _place(bird, leaves_at)
	var speed: Vector3 = (_place(bird, leaves_at) - _place(bird, leaves_at - 0.05)) / 0.05
	bird.heading = bird.next_heading
	_choose_perch(bird, center)
	var way: Vector3 = bird.to - bird.from
	var flat := Vector3(way.x, 0.0, way.z)
	var length: float = maxf(flat.length(), SPEED)
	var side: Vector3 = flat.normalized().cross(Vector3.UP) * length * _random.randf_range(-0.3, 0.3)
	bird.rise = bird.from + way / 3.0 + side
	bird.fall = bird.from + way * 2.0 / 3.0 + side
	if bird.was_flying:
		bird.rise = bird.from + speed.limit_length(SPEED) * length / SPEED / 3.0
	var lift: float = _find_lift(bird)
	bird.rise.y += lift
	bird.fall.y += lift
	bird.leaves_at = leaves_at
	bird.lands_at = leaves_at + length * 1.15 / SPEED
	var arrival: Vector3 = bird.to - bird.fall
	bird.next_heading = Vector3(arrival.x, 0.0, arrival.z)
	if bird.next_heading.length() < 0.1:
		bird.next_heading = bird.heading


## De combien relever la courbe pour passer au-dessus des arbres et des montagnes.
func _find_lift(bird: Bird) -> float:
	var lift: float = 0.0
	for step: int in range(1, 20):
		var share: float = step / 20.0
		var arc: float = share * (1.0 - share)
		var point: Vector3 = bird.from.bezier_interpolate(bird.rise, bird.fall, bird.to, share)
		var ground: float = _ground.call(Vector2(point.x, point.z))
		# Près d'un arbre, l'ara est encore bas : la marge grandit avec la distance.
		var margin: float = CLEARANCE * minf(arc / TAKE_OFF_ARC, 1.0)
		lift = maxf(lift, (ground + margin - point.y) / (3.0 * arc))
	return lift


## Remplit `tree` et `to`. Sans arbre debout, l'ara reste en l'air.
func _choose_perch(bird: Bird, center: Vector2, reach: float = FLOCK_RADIUS) -> void:
	var best: int = -1
	for radius: float in [reach, FLOCK_RADIUS, INF]:
		if best < 0:
			best = _pick_tree(center, radius, bird)
	if best < 0:
		bird.tree = Forest.NO_TREE
		var place: Vector2 = center + Vector2.from_angle(_random.randf() * TAU) * FLOCK_RADIUS * 2.0
		bird.to = MapSpace.to_scene(place)
		bird.to.y = (_ground.call(place) as float) + CLEARANCE
		return
	bird.tree = _trees[best]
	bird.to = _top_of(best)


## Rang dans `_trees` du plus haut de quelques arbres debout, libres et bien en vue, ou -1.
func _pick_tree(center: Vector2, reach: float, bird: Bird) -> int:
	var best: int = -1
	var highest: float = -INF
	var found: int = 0
	var first: int = _random.randi() % maxi(_trees.size(), 1)
	for step: int in _trees.size():
		var index: int = (first + step) % _trees.size()
		var tree: int = _trees[index]
		if _forest.position_of(tree).distance_to(center) > reach or not _is_free(tree, bird):
			continue
		var top: Vector3 = _top_of(index)
		if not is_in_sight(top, _ground):
			continue
		if top.y > highest:
			highest = top.y
			best = index
		found += 1
		if found == CHOICES:
			break
	return best


func _is_free(tree: int, bird: Bird) -> bool:
	return not _felled.has(tree) and _birds.all(
		func(other: Bird) -> bool: return other == bird or other.tree != tree
	)


## Arbre debout au hasard dans le coin de forêt de la volée, où elle va se poser.
func _find_center() -> Vector2:
	for _attempt: int in ATTEMPTS:
		if _trees.is_empty():
			break
		var tree: int = _trees[_random.randi() % _trees.size()]
		var place: Vector2 = _forest.position_of(tree)
		if not _felled.has(tree) and _is_in_haunt(place) and is_in_sight(_forest.place_of(tree).origin, _ground):
			return place
	return _haunts[_haunt]


func _is_in_haunt(place: Vector2) -> bool:
	var own: float = place.distance_to(_haunts[_haunt])
	for other: Vector2 in _haunts:
		if place.distance_to(other) < own:
			return false
	return true


## Toujours la même cime pour un même arbre.
func _top_of(index: int) -> Vector3:
	var tops: PackedVector3Array = Perches.on_tree(Vegetation.MODELS[_kinds[index]])
	var top: Vector3 = _forest.place_of(_trees[index]) * tops[_trees[index] % tops.size()]
	return top + Vector3.UP * FEET * ModelScale.PARROT


static func _place(bird: Bird, at: float) -> Vector3:
	if at <= bird.leaves_at:
		return bird.from
	if at >= bird.lands_at:
		return bird.to
	return bird.from.bezier_interpolate(
		bird.rise, bird.fall, bird.to, (at - bird.leaves_at) / (bird.lands_at - bird.leaves_at)
	)


static func _count_trees(grove: Forest.Grove) -> int:
	var count: int = 0
	for kind: StringName in SPECIES:
		if grove.trees.has(kind):
			count += grove.trees[kind].size()
	return count
