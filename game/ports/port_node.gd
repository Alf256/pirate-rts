class_name PortNode
extends Node3D
## Port aux couleurs de sa civilisation. Son propriétaire y lit le
## stock et le temps avant la prochaine cargaison.

## Du sol au sommet de la plus haute tour, dans le jeu.
const MODEL_HEIGHT: float = 5.5
const CANNON_COLOR: Color = Color(1.0, 0.35, 0.25, 0.6)
const REPAIR_COLOR: Color = Color(0.55, 1.0, 0.55, 0.6)

## Places de chaque bâtiment autour du port, où +X regarde la mer.
const BUILDING_PLACES: Dictionary[int, Array] = {
	Building.WAREHOUSE: [Vector3(-3.6, 0, 9.0)],
	Building.SHIPYARD: [Vector3(-2.6, 0, -9.0)],
	Building.TOWER: [Vector3(-9.8, 0, 0)],
	Building.HOUSE: [Vector3(-9.4, 0, 8.4), Vector3(-9.0, 0, -8.6)],
}

const STUMP: PackedScene = preload("res://assets/models/stump.glb")
## Une souche et sa hache par terrain libre, côté terre.
const STUMP_PLACES: Array[Vector3] = [
	Vector3(-9.0, 0, 8.5), Vector3(-9.0, 0, -8.5), Vector3(-14.0, 0, 0),
	Vector3(-14.0, 0, 6.5), Vector3(-14.0, 0, -6.5),
]

## Place de ceux qui bâtissent, côté terre du chantier.
const WORKERS_PLACE: Vector3 = Vector3(-3.0, 0, 0)

var _balance := Balance.new()
var _faction: int
## Dans l'ordre où ils ont été bâtis.
var _buildings: Array[int] = []
var _models: Array[Node3D] = []
var _ground: Callable
var _stumps: Array[Node3D] = []
## Chantier de chaque unité de colons qui bâtit.
var _sites: Dictionary[int, Node3D] = {}

@onready var _body: Node3D = $Body
@onready var _crates: Array[Node] = $Body/Crates.get_children()
@onready var _label: Label3D = $Label
@onready var _stock: StockDisplay = $Stock
@onready var _level_label: Label3D = $LevelLabel
@onready var _build_label: Label3D = $BuildLabel
@onready var _ring: Node3D = $SelectionRing
@onready var _cannon_ring: RangeRing = $CannonRing
@onready var _repair_ring: RangeRing = $RepairRing


func _ready() -> void:
	_body.scale = Vector3.ONE * ModelScale.PORT
	SignScale.follow(self, [_label, _stock, _level_label, _build_label], MODEL_HEIGHT)
	_cannon_ring.show_range(_balance.port_cannon_range, CANNON_COLOR)
	_repair_ring.show_range(_balance.port_repair_range, REPAIR_COLOR)


## Le danger d'un port ennemi se voit toujours ; les portées de ses propres
## ports, seulement quand ils sont sélectionnés.
func set_enemy(is_enemy: bool) -> void:
	_cannon_ring.visible = is_enemy


func set_faction(faction: int) -> void:
	_faction = faction
	var model: Node3D = FactionModels.create(FactionModels.PORTS[faction])
	_body.add_child(model)
	TownLife.animate(model, faction)


func show_buildings(buildings: Array[int]) -> void:
	for index: int in range(_buildings.size(), buildings.size()):
		var building: int = buildings[index]
		var copy: int = _buildings.count(building)
		var model: Node3D = FactionModels.create(
			FactionModels.building_scene(building, _faction, copy)
		)
		model.position = BUILDING_PLACES[building][copy]
		_body.add_child(model)
		TownLife.animate(model, _faction)
		if building == Building.HOUSE:
			# Sans fondations : elle suit le terrain.
			_stand_on_ground(model)
		_buildings.append(building)
		_models.append(model)


func building_model(building: int) -> Node3D:
	var index: int = _buildings.find(building)
	return null if index < 0 else _models[index]


## Tourne le quai et son ponton vers la mer. `ground` donne la hauteur du sol en un
## point de la carte.
func face(direction: Vector2, ground: Callable) -> void:
	_body.rotation.y = MapSpace.to_yaw(direction.angle())
	_ground = ground
	for place: Vector3 in STUMP_PLACES:
		var stump: Node3D = FactionModels.create(STUMP)
		stump.position = place
		stump.visible = false
		_body.add_child(stump)
		_stand_on_ground(stump)
		_stumps.append(stump)


## Les maisons prennent les premières places, les souches se décalent. Un chantier
## occupe déjà son terrain.
func show_free_plots(count: int) -> void:
	count -= _sites.size()
	var houses: int = _buildings.count(Building.HOUSE) + _planned(Building.HOUSE)
	for index: int in _stumps.size():
		_stumps[index].visible = index >= houses and index < houses + count


## Un échafaudage à la place de chaque bâtiment en travaux.
func show_worksites(settlers: Array[Settlers]) -> void:
	var building: Array[int] = []
	for unit: Settlers in settlers:
		if not unit.is_building() or unit.is_travelling():
			continue
		building.append(unit.id)
		if _sites.has(unit.id):
			continue
		var site: Node3D = FactionModels.create(FactionModels.BUILDING_SITE)
		var copy: int = _buildings.count(unit.building) + _planned(unit.building)
		site.position = BUILDING_PLACES[unit.building][copy]
		site.set_meta(&"building", unit.building)
		_body.add_child(site)
		_stand_on_ground(site)
		_sites[unit.id] = site
	for settlers_id: int in _sites.keys():
		if not building.has(settlers_id):
			_sites[settlers_id].queue_free()
			_sites.erase(settlers_id)


## Place des colons au travail, leur axe +X vers l'ouvrage : le chantier, ou la
## lisière de la forêt à la distance `edge` du port.
func worksite(settlers: Settlers, edge: float) -> Transform3D:
	var center: Vector3
	var place: Vector3
	if _sites.has(settlers.id):
		center = _sites[settlers.id].global_position
		place = _body.to_global(_sites[settlers.id].position + WORKERS_PLACE)
	else:
		# Chaque unité défriche de son côté.
		var spot: Vector3 = STUMP_PLACES[settlers.id % STUMP_PLACES.size()]
		center = _body.to_global(spot.normalized() * (edge + 1.0) / ModelScale.PORT)
		place = center.move_toward(global_position, 1.2)
	place.y = maxf(_ground.call(Vector2(place.x, place.z)) as float, 0.0)
	var direction := Vector2(center.x - place.x, center.z - place.z)
	return Transform3D(Basis(Vector3.UP, MapSpace.to_yaw(direction.angle())), place)


func _planned(building: int) -> int:
	return _sites.values().filter(
		func(site: Node3D) -> bool: return site.get_meta(&"building") == building
	).size()


func _stand_on_ground(model: Node3D) -> void:
	var point := Vector2(model.global_position.x, model.global_position.z)
	model.global_position.y = maxf(_ground.call(point) as float, 0.0)


func show_stockpile(port: Port, settlers: Array[Settlers]) -> void:
	var total: int = 0
	for goods: int in port.stockpile:
		total += port.stock_of(goods)
	for index: int in _crates.size():
		(_crates[index] as Node3D).visible = index < total
	var limit: int = port.stockpile_limit(_balance)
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


func show_construction(port: Port) -> void:
	_build_label.visible = port.is_building()
	_build_label.text = "Navire prêt dans %s" % Countdown.text(port.build_time_left)


func show_selected(is_selected: bool) -> void:
	_ring.visible = is_selected
	_cannon_ring.visible = is_selected
	_repair_ring.visible = is_selected
