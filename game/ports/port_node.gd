class_name PortNode
extends Node3D
## Port aux couleurs de sa civilisation. Son propriétaire y lit le
## stock et le temps avant la prochaine cargaison.

## Du sol au sommet de la plus haute tour, dans le jeu.
const MODEL_HEIGHT: float = 8.4
const CANNON_COLOR: Color = Color(1.0, 0.35, 0.25, 0.6)
const REPAIR_COLOR: Color = Color(0.55, 1.0, 0.55, 0.6)

var _balance := Balance.new()
var _faction: int
## Dans l'ordre où ils ont été bâtis.
var _buildings: Array[int] = []
var _models: Array[Node3D] = []
## Niveaux déjà montrés, dans le même ordre, puis celui du port.
var _model_levels: Array[int] = []
var _port_level: int = 1
var _ground: Callable
## Chantier de chaque unité de colons qui bâtit.
var _sites: Dictionary[int, Node3D] = {}

@onready var _body: Node3D = $Body
@onready var _crates: Array[Node] = $Body/Crates.get_children()
@onready var _signs: Node3D = $Signs
@onready var _label: Label3D = $Signs/Label
@onready var _stock: StockDisplay = $Signs/Stock
@onready var _level_label: Label3D = $Signs/LevelLabel
@onready var _build_label: Label3D = $Signs/BuildLabel
@onready var _ring: Node3D = $SelectionRing
@onready var _cannon_ring: RangeRing = $CannonRing
@onready var _repair_ring: RangeRing = $RepairRing


func _ready() -> void:
	_body.scale = Vector3.ONE * ModelScale.PORT
	SignScale.follow(self, [_label, _stock, _level_label, _build_label], MODEL_HEIGHT)
	_cannon_ring.show_range(_balance.port_cannon_range, CANNON_COLOR)
	_repair_ring.show_range(_balance.port_repair_range, REPAIR_COLOR)


## Le menu du port, quand il est ouvert, dit déjà tout cela.
func show_signs(is_shown: bool) -> void:
	_signs.visible = is_shown


## Le danger d'un port ennemi se voit toujours ; les portées de ses propres
## ports, seulement quand ils sont sélectionnés.
func set_enemy(is_enemy: bool) -> void:
	_cannon_ring.visible = is_enemy


func set_faction(faction: int) -> void:
	_faction = faction
	var model: Node3D = FactionModels.create(FactionModels.PORTS[faction])
	_body.add_child(model)
	TownLife.animate(model, faction, ModelScale.PORT)


func building_count() -> int:
	return _buildings.size()


## `place` : point de la carte.
func add_building(building: int, place: Vector2, yaw: float) -> void:
	var model: Node3D = FactionModels.create(
		FactionModels.building_scene(building, _faction, _buildings.count(building))
	)
	_add_to_town(model, place, yaw)
	TownLife.animate(model, _faction, ModelScale.BUILDING)
	_buildings.append(building)
	_models.append(model)
	_model_levels.append(1)


## Chaque niveau au-dessus du premier ajoute un détail au modèle.
func show_building_level(index: int, level: int) -> void:
	_add_details(_models[index], _buildings[index], _model_levels[index], level)
	_model_levels[index] = maxi(_model_levels[index], level)


func _add_details(model: Node3D, building: int, from: int, to: int) -> void:
	for reached: int in range(from + 1, to + 1):
		var detail: Node3D = FactionModels.create(FactionModels.UPGRADES[building][reached - 2])
		detail.name = "Level%d" % reached
		model.add_child(detail)


func building_model(building: int) -> Node3D:
	var index: int = _buildings.find(building)
	return null if index < 0 else _models[index]


## Tourne le quai et son ponton vers la mer. `ground` donne la hauteur du sol en un
## point de la carte.
func face(direction: Vector2, ground: Callable) -> void:
	_body.rotation.y = MapSpace.to_yaw(direction.angle())
	_ground = ground


## Échafaudage de l'unité de colons `settlers_id`.
func add_worksite(settlers_id: int, place: Vector2, yaw: float) -> void:
	_sites[settlers_id] = FactionModels.create(FactionModels.BUILDING_SITE)
	_add_to_town(_sites[settlers_id], place, yaw)


func has_worksite(settlers_id: int) -> bool:
	return _sites.has(settlers_id)


func remove_worksite(settlers_id: int) -> void:
	if _sites.has(settlers_id):
		_sites[settlers_id].queue_free()
		_sites.erase(settlers_id)


func _add_to_town(model: Node3D, place: Vector2, yaw: float) -> void:
	add_child(model)
	model.scale = Vector3.ONE * ModelScale.BUILDING
	model.rotation.y = yaw
	model.global_position = MapSpace.to_scene(place) + (
		Vector3.UP * maxf(_ground.call(place) as float, 0.0)
	)


func show_stockpile(port: Port, settlers: Array[Settlers], limit: int) -> void:
	var total: int = 0
	for goods: int in port.stockpile:
		total += port.stock_of(goods)
	for index: int in _crates.size():
		(_crates[index] as Node3D).visible = index < total
	_stock.show_stock(port, limit)
	var next: Settlers = null
	for unit: Settlers in settlers:
		if unit.is_travelling() and (next == null or unit.time_left < next.time_left):
			next = unit
	_label.text = "Stock plein"
	if next != null:
		_label.text = "%s dans %s" % [
			GoodsNames.NAMES[next.trip_goods], Countdown.text(next.time_left)
		]
	_label.visible = true


## Comme pour les navires, le niveau 1 ne s'affiche pas.
func show_level(level: int) -> void:
	_level_label.visible = level > 1
	_level_label.text = "Niv. %d" % level
	_add_details(_body, Building.NONE, _port_level, level)
	_port_level = maxi(_port_level, level)


func show_construction(port: Port) -> void:
	_build_label.visible = port.is_building()
	_build_label.text = "Navire prêt dans %s" % Countdown.text(port.build_time_left)


func show_selected(is_selected: bool) -> void:
	_ring.visible = is_selected
	_cannon_ring.visible = is_selected
	_repair_ring.visible = is_selected
