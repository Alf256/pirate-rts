class_name FarmhouseNode
extends Node3D
## La maison d'une exploitation, avec ses gens et ses dépendances. Elle grandit avec son
## niveau : chaque niveau a son propre modèle.

## La direction d'où le joueur regarde, sur la carte.
const VIEWER: Vector2 = Vector2(0.7071, 0.7071)
## En dessous, sa façade serait vue par la tranche.
const EDGE_ON: float = 0.35

var _faction: int = -1
var _level: int = 0
var _reserve_level: int = 0
var _model: Node3D
## Le chantier de sa réserve, tant qu'elle n'est pas bâtie, ou null.
var _reserve_site: Node3D
## Ce qui entoure la maison ou sa réserve pendant une amélioration, ou null.
var _works: Node3D
var _reserve: Node3D
## Où le joueur a posé sa réserve : son point sur le sol, puis son tour. Vide : contre la maison.
var _seat: Array = []


## Où se dresse sa réserve. À appeler avant de la montrer.
func seat_reserve(place: Vector3, yaw: float) -> void:
	_seat = [place, yaw]


## Sa réserve est au niveau 0 tant qu'elle n'est pas bâtie.
func show_house(faction: int, level: int, goods: int, reserve_level: int = 0) -> void:
	if [faction, level, reserve_level] == [_faction, _level, _reserve_level]:
		return
	_faction = faction
	_level = level
	_reserve_level = reserve_level
	for old: Node in get_children():
		old.queue_free()
	var model: Node3D = FactionModels.create(FarmhouseModels.house_scene(faction, level, goods))
	model.scale = Vector3.ONE * ModelScale.BUILDING
	add_child(model)
	_model = model
	_reserve_site = null
	_works = null
	model.add_child(FactionModels.create(FarmhouseModels.trade_scene(goods, level)))
	if reserve_level > 0:
		_reserve = ReserveModels.create(faction, goods, reserve_level)
		model.add_child(_reserve)
		_settle(_reserve, goods)
	TownLife.animate(model, faction, ModelScale.BUILDING)
	LanternGlow.light(model, ModelScale.BUILDING)
	NightLamp.hang(model)


## `progress` : part du travail déjà faite sur sa réserve, de 0 à 1, ou -1 sans chantier.
func show_reserve_site(goods: int, progress: float) -> void:
	if progress < 0.0:
		if _reserve_site != null:
			_reserve_site.queue_free()
			_reserve_site = null
		return
	if _reserve_site == null:
		_reserve_site = ExtensionSites.create(FarmExtension.RESERVE, _faction, goods)
		_model.add_child(_reserve_site)
		_settle(_reserve_site, goods)
	ConstructionStage.show_layers(_reserve_site, ConstructionStage.of(progress))


## L'amélioration de la maison, ou de sa réserve si `is_reserve`. `progress` : de 0 à 1, ou -1
## sans travaux.
func show_works(goods: int, is_reserve: bool, progress: float) -> void:
	if progress < 0.0:
		if _works != null:
			_works.queue_free()
			_works = null
		return
	if _works == null:
		_works = (
			UpgradeWorks.of_extension(FarmExtension.RESERVE, _faction, goods, _reserve_level)
			if is_reserve else UpgradeWorks.of_house(_level)
		)
		_model.add_child(_works)
		if is_reserve:
			_settle(_works, goods)
	ConstructionStage.show_layers(_works, ConstructionStage.of(progress))


func _settle(model: Node3D, goods: int) -> void:
	if not _seat.is_empty():
		ExtensionModels.seat(
			model, ReserveModels.scene(_faction, goods), _seat[0] as Vector3, _seat[1] as float
		)


## Sa réserve bâtie, ou null.
func reserve() -> Node3D:
	return _reserve if _reserve_level > 0 else null


func works() -> Node3D:
	return _works


func reserve_site() -> Node3D:
	return _reserve_site


## `turn` : quarts de tour choisis par le joueur.
func stand_in(yard: FarmYard, turn: int = 0) -> void:
	rotation.y = home_yaw(yard.outward, turn)


## D'équerre avec sa cour. Sa façade regarde l'exploitation, ou un côté si le joueur la verrait
## de dos : jamais la clôture du fond, sauf s'il l'a tournée ainsi.
static func home_yaw(outward: Vector2, turn: int = 0) -> float:
	var front: Vector2 = -outward
	if front.dot(VIEWER) < EDGE_ON:
		front = front.orthogonal()
		if front.dot(VIEWER) < 0.0:
			front = -front
	return atan2(front.x, front.y) + turn * PI / 2.0


## Le tour de la boulangerie, qui montre toujours sa façade au joueur. `outward` : vers le fond de la cour.
static func turn_in(outward: Vector2) -> float:
	var front: Vector2 = -outward
	if absf(front.dot(VIEWER)) < EDGE_ON:
		front = front.orthogonal()
	if front.dot(VIEWER) < 0.0:
		front = -front
	return atan2(front.x, front.y)


func level() -> int:
	return _level
