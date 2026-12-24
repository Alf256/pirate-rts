class_name PortNode
extends Node3D
## Port aux couleurs de sa civilisation. Son propriétaire y lit le
## stock et le temps avant la prochaine cargaison.

const CANNON_COLOR: Color = Color(1.0, 0.35, 0.25, 0.6)
const REPAIR_COLOR: Color = Color(0.55, 1.0, 0.55, 0.6)

## Place de chaque bâtiment autour du port, où +X regarde la mer.
const BUILDING_PLACES: Dictionary[int, Vector3] = {
	Building.WAREHOUSE: Vector3(-3.6, 0, 9.0),
	Building.SHIPYARD: Vector3(-2.6, 0, -9.0),
	Building.TOWER: Vector3(-9.8, 0, 0),
}

const STUMP: PackedScene = preload("res://assets/models/stump.glb")
## Une souche et sa hache par terrain libre, côté terre.
const STUMP_PLACES: Array[Vector3] = [
	Vector3(-9.0, 0, 8.5), Vector3(-9.0, 0, -8.5), Vector3(-13.5, 0, 0),
]

var _balance := Balance.new()
var _faction: int
var _buildings: Dictionary[int, Node3D] = {}
var _stumps: Array[Node3D] = []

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
	SignScale.follow(self, [_label, _stock, _level_label, _build_label])
	_cannon_ring.show_range(_balance.port_cannon_range, CANNON_COLOR)
	_repair_ring.show_range(_balance.port_repair_range, REPAIR_COLOR)


## Le danger d'un port ennemi se voit toujours ; les portées de ses propres
## ports, seulement quand ils sont sélectionnés.
func set_enemy(is_enemy: bool) -> void:
	_cannon_ring.visible = is_enemy


func set_faction(faction: int) -> void:
	_faction = faction
	_body.add_child(FactionModels.create(FactionModels.PORTS[faction]))


func show_buildings(buildings: Array[int]) -> void:
	for building: int in buildings:
		if _buildings.has(building):
			continue
		var model: Node3D = FactionModels.create(FactionModels.BUILDINGS[building][_faction])
		model.position = BUILDING_PLACES[building]
		_body.add_child(model)
		_buildings[building] = model


func building_model(building: int) -> Node3D:
	return _buildings.get(building)


## Tourne le quai et son ponton vers la mer. `ground` donne la hauteur du sol en un
## point de la carte.
func face(direction: Vector2, ground: Callable) -> void:
	_body.rotation.y = MapSpace.to_yaw(direction.angle())
	for place: Vector3 in STUMP_PLACES:
		var stump: Node3D = FactionModels.create(STUMP)
		stump.position = place
		stump.visible = false
		_body.add_child(stump)
		var point := Vector2(stump.global_position.x, stump.global_position.z)
		stump.global_position.y = maxf(ground.call(point) as float, 0.0)
		_stumps.append(stump)


func show_free_plots(count: int) -> void:
	for index: int in _stumps.size():
		_stumps[index].visible = index < count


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
