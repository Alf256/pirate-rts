class_name Cliffs
extends RefCounted
## Pans de roche dressés contre les côtes à pic, avec des blocs tombés à leur
## pied. Purement visuel.

const PANELS: Array[StringName] = [&"cliff_1", &"cliff_2", &"cliff_3", &"cliff_4"]
const FALLEN_ROCK: StringName = &"coast_rock"
## Écart entre deux points où chercher le pied d'une falaise.
const SEARCH_STEP: float = 1.5
## La recherche part d'un point de la paroi entre ces deux hauteurs.
const FOOT: Vector2 = Vector2(0.0, 3.0)
## Pas de la descente vers le vrai pied, et pente où elle s'arrête.
const DESCENT: float = 0.5
const FLAT: float = 0.35
const LOWEST_TOP: float = 4.0
## À partir de quand la côte est assez abrupte.
const SHEER: float = 0.5
## Du pied au plateau.
const DEPTH: float = 5.0
## Écart entre deux pans, en part de leur hauteur : ils se chevauchent.
const SPACING: float = 0.42
## Part d'un pan enfoncée dans la mer : le bas de la roche est irrégulier.
const SUNK: float = 0.22
## Avancée de la paroi au-dessus de l'eau.
const OVERHANG: float = -0.4
const FALLEN_ROCK_SHARE: float = 0.8


## Place de chaque pan et de chaque bloc dans ce carré de terre.
static func places(
	island: IslandMesh, tile: Rect2, random: RandomNumberGenerator
) -> Dictionary[StringName, Array]:
	var found: Dictionary[StringName, Array] = {}
	var feet: PackedVector2Array = []
	for column: int in floori(tile.size.x / SEARCH_STEP):
		for row: int in floori(tile.size.y / SEARCH_STEP):
			var start: Vector2 = tile.position + Vector2(column, row) * SEARCH_STEP
			var height: float = island.height_at(start)
			if height < FOOT.x or height > FOOT.y or Landscape.cliff(start) < SHEER:
				continue
			var seaward: Vector2 = island.downhill_at(start)
			var foot: Vector2 = _foot_of(island, start, seaward)
			var top: float = island.height_at(foot - seaward * DEPTH)
			if top < LOWEST_TOP or _is_crowded(foot, feet, top * SPACING):
				continue
			feet.append(foot)
			var size: float = top / (1.0 - SUNK) * random.randf_range(0.94, 1.02)
			_add(
				found, PANELS[random.randi() % PANELS.size()], foot + seaward * OVERHANG,
				-SUNK * size, seaward.angle(), size
			)
			if random.randf() < FALLEN_ROCK_SHARE:
				var place: Vector2 = foot + seaward.rotated(random.randf_range(-1.2, 1.2)) * 1.6
				_add(
					found, FALLEN_ROCK, place, maxf(island.height_at(place), -0.5),
					random.randf() * TAU, random.randf_range(1.1, 2.0)
				)
	return found


static func _foot_of(island: IslandMesh, start: Vector2, seaward: Vector2) -> Vector2:
	var foot: Vector2 = start
	var height: float = island.height_at(foot)
	while height > 0.0:
		var lower: float = island.height_at(foot + seaward * DESCENT)
		if height - lower < FLAT * DESCENT:
			break
		foot += seaward * DESCENT
		height = lower
	return foot


static func _is_crowded(foot: Vector2, feet: PackedVector2Array, spacing: float) -> bool:
	for other: Vector2 in feet:
		if foot.distance_squared_to(other) < spacing * spacing:
			return true
	return false


## Tourne la paroi vers cet angle de la carte.
static func _add(
	found: Dictionary[StringName, Array], model: StringName, place: Vector2, height: float,
	angle: float, size: float
) -> void:
	found.get_or_add(model, []).append(Transform3D(
		Basis(Vector3.UP, -angle).scaled(Vector3.ONE * size), Vector3(place.x, height, place.y)
	))
