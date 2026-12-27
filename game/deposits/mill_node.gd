class_name MillNode
extends Node3D
## Le moulin à vent d'un champ de nourriture, ou l'indigoterie d'une carrière, à côté de la
## maison, dans la même clôture. Chaque niveau a son modèle.

## Ses ailes regardent le joueur, un peu de côté.
const TURN: float = PI / 4.0 - 0.35

var _faction: int = -1
var _level: int = 0
## Son chantier, tant qu'aucun niveau n'est bâti, ou null.
var _site: Node3D
## Ce qui l'entoure pendant une amélioration, ou null.
var _works: Node3D


## `goods` : ressource du gisement. `outward` : vers le fond de la cour.
func show_mill(goods: int, faction: int, level: int, outward: Vector2) -> void:
	if faction == _faction and level == _level:
		return
	_faction = faction
	_level = level
	_site = null
	_works = null
	_turn(goods, outward)
	for old: Node in get_children():
		old.queue_free()
	var model: Node3D = FactionModels.create(
		FarmhouseModels.mill_scene(faction, level) if goods == Goods.FOOD
		else FarmhouseModels.indigo_scene(level)
	)
	var size: float = _size(goods)
	model.scale = Vector3.ONE * size
	add_child(model)
	TownLife.animate(model, faction, size)


## Le premier niveau en chantier. `progress` : part du travail déjà faite, de 0 à 1.
func show_site(goods: int, faction: int, outward: Vector2, progress: float) -> void:
	if _site == null:
		_turn(goods, outward)
		_site = ExtensionSites.create(FarmExtension.in_yard(goods), faction, goods)
		_site.scale = Vector3.ONE * _size(goods)
		add_child(_site)
	ConstructionStage.show_layers(_site, ConstructionStage.of(progress))


## Les travaux d'une amélioration. `progress` : de 0 à 1, ou -1 sans travaux.
func show_works(goods: int, progress: float) -> void:
	if progress < 0.0:
		if _works != null:
			_works.queue_free()
			_works = null
		return
	if _works == null:
		_works = UpgradeWorks.of_extension(FarmExtension.in_yard(goods), _faction, goods, _level)
		_works.scale = Vector3.ONE * _size(goods)
		add_child(_works)
	ConstructionStage.show_layers(_works, ConstructionStage.of(progress))


func works() -> Node3D:
	return _works


func site() -> Node3D:
	return _site


func _size(goods: int) -> float:
	return ModelScale.MILL if goods == Goods.FOOD else ModelScale.BUILDING


func _turn(goods: int, outward: Vector2) -> void:
	rotation.y = TURN if goods == Goods.FOOD else _along_yard(outward)


## Ses bassins suivent la clôture, du côté qui les montre le mieux au joueur.
func _along_yard(outward: Vector2) -> float:
	return wrapf(atan2(-outward.x, -outward.y), -PI / 4.0, PI / 4.0)


func level() -> int:
	return _level
