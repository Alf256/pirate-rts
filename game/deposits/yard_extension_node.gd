class_name YardExtensionNode
extends Node3D
## Ce qui se dresse à côté de la maison d'une exploitation, dans la même clôture : le moulin à
## vent et la boulangerie d'un champ de nourriture, l'indigoterie d'une carrière. Chaque niveau
## a son modèle.

## Les ailes d'un moulin regardent le joueur, un peu de côté.
const TURN: float = PI / 4.0 - 0.35

var _extension: int = FarmExtension.NONE
var _faction: int = -1
var _level: int = 0
## Son chantier, tant qu'aucun niveau n'est bâti, ou null.
var _site: Node3D
## Ce qui l'entoure pendant une amélioration, ou null.
var _works: Node3D


## `extension` : une valeur de `FarmExtension`. `outward` : vers le fond de la cour.
func show_extension(extension: int, faction: int, level: int, outward: Vector2) -> void:
	if faction == _faction and level == _level:
		return
	_extension = extension
	_faction = faction
	_level = level
	_site = null
	_works = null
	_turn(outward)
	for old: Node in get_children():
		old.queue_free()
	var model: Node3D = FactionModels.create(FarmhouseModels.yard_scene(extension, faction, level))
	model.scale = Vector3.ONE * _size()
	add_child(model)
	TownLife.animate(model, faction, _size())


## Le premier niveau en chantier. `progress` : part du travail déjà faite, de 0 à 1.
func show_site(extension: int, faction: int, outward: Vector2, progress: float) -> void:
	if _site == null:
		_extension = extension
		_turn(outward)
		_site = ExtensionSites.create(extension, faction, Goods.NONE)
		_site.scale = Vector3.ONE * _size()
		add_child(_site)
	ConstructionStage.show_layers(_site, ConstructionStage.of(progress))


## Les travaux d'une amélioration. `progress` : de 0 à 1, ou -1 sans travaux.
func show_works(progress: float) -> void:
	if progress < 0.0:
		if _works != null:
			_works.queue_free()
			_works = null
		return
	if _works == null:
		_works = UpgradeWorks.of_extension(_extension, _faction, Goods.NONE, _level)
		_works.scale = Vector3.ONE * _size()
		add_child(_works)
	ConstructionStage.show_layers(_works, ConstructionStage.of(progress))


func works() -> Node3D:
	return _works


func site() -> Node3D:
	return _site


func level() -> int:
	return _level


func _size() -> float:
	return ModelScale.MILL if _extension == FarmExtension.MILL else ModelScale.BUILDING


func _turn(outward: Vector2) -> void:
	match _extension:
		FarmExtension.MILL:
			rotation.y = TURN
		FarmExtension.BAKERY:
			rotation.y = FarmhouseNode.turn_in(outward)
		_:
			rotation.y = _along_yard(outward)


## Les bassins d'une indigoterie suivent la clôture, du côté qui les montre le mieux au joueur.
func _along_yard(outward: Vector2) -> float:
	return wrapf(atan2(-outward.x, -outward.y), -PI / 4.0, PI / 4.0)
