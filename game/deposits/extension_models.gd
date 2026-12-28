class_name ExtensionModels
extends RefCounted
## Le modèle de chaque extension d'une exploitation, et comment le poser là où le joueur l'a
## voulu. Une réserve, une scie à eau et une pépinière sont dessinées à côté de leur maison ou de
## leur scierie : leur milieu n'est pas celui du modèle.

## Les ailes d'un moulin regardent le joueur, un peu de côté.
const MILL_TURN: float = PI / 4.0 - 0.35
## La façade de l'école des mousses, de la charpenterie et des coureurs des bois regarde le joueur, comme le moulin.
const SCHOOL_TURN: float = PI / 4.0 - 0.12

## Milieu au sol des modèles déjà mesurés.
static var _feet: Dictionary[PackedScene, Vector3] = {}


## `building` : la scierie ou la cabane de pêcheur, ou `Building.NONE` pour un gisement.
static func scene(
	extension: int, faction: int, goods: int, building: int = Building.NONE, level: int = 1
) -> PackedScene:
	match extension:
		FarmExtension.RESERVE:
			return ReserveModels.scene(faction, goods, building)
		FarmExtension.WATER_SAW:
			return FarmhouseModels.water_saw_scene(faction, level)
		FarmExtension.NURSERY:
			return FarmhouseModels.nursery_scene(faction, level)
		FarmExtension.SCHOOL:
			return FarmhouseModels.school_scene(level)
		FarmExtension.CARPENTRY:
			return FarmhouseModels.carpentry_scene(level)
	return FarmhouseModels.yard_scene(extension, faction, level)


## Du repère de ce modèle au milieu de ce qu'il montre.
static func foot_of(model: PackedScene) -> Vector3:
	if not _feet.has(model):
		var finished: Node3D = model.instantiate()
		var box := AABB()
		for part: MeshInstance3D in finished.find_children("*", "MeshInstance3D", true, false):
			var bounds: AABB = TownLife.within(finished, part) * part.get_aabb()
			box = bounds if box.size == Vector3.ZERO else box.merge(bounds)
		finished.free()
		_feet[model] = Vector3(box.get_center().x, 0.0, box.get_center().z)
	return _feet[model]


static func is_centred(extension: int) -> bool:
	return extension not in [
		FarmExtension.RESERVE, FarmExtension.WATER_SAW, FarmExtension.NURSERY, FarmExtension.SCHOOL,
		FarmExtension.CARPENTRY,
	]


static func size_of(extension: int) -> float:
	return ModelScale.MILL if extension == FarmExtension.MILL else ModelScale.BUILDING


## `outward` : vers le fond de la cour. `home_yaw` : le tour de la maison ou de la scierie.
## `turn` : crans choisis par le joueur.
static func yaw_of(extension: int, outward: Vector2, home_yaw: float, turn: int) -> float:
	var yaw: float = home_yaw
	match extension:
		FarmExtension.MILL:
			yaw = MILL_TURN
		FarmExtension.SCHOOL, FarmExtension.CARPENTRY, FarmExtension.RUNNERS:
			yaw = SCHOOL_TURN
		FarmExtension.BAKERY:
			yaw = FarmhouseNode.turn_in(outward)
		FarmExtension.INDIGO_WORKS:
			# Les bassins suivent la clôture, du côté qui les montre le mieux au joueur.
			yaw = wrapf(atan2(-outward.x, -outward.y), -PI / 4.0, PI / 4.0)
	return yaw + turn * Building.TURN_ANGLE


## Pose là ce modèle, son chantier ou ses échafaudages, déjà dans l'arbre et encore dans le
## repère où il est dessiné. `finished` : le modèle fini, qui donne son milieu.
static func seat(model: Node3D, finished: PackedScene, place: Vector3, yaw: float) -> void:
	var drawn: Transform3D = model.transform
	model.global_transform = Transform3D(
		Basis(Vector3.UP, yaw).scaled(Vector3.ONE * ModelScale.BUILDING), place
	) * Transform3D(Basis.IDENTITY, -foot_of(finished)) * drawn
