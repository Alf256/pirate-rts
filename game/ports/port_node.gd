class_name PortNode
extends Node3D
## Port aux couleurs de sa civilisation. Son propriétaire y lit le
## stock et le temps avant la prochaine cargaison.

const CANNON_COLOR: Color = Color(1.0, 0.35, 0.25, 0.6)
const REPAIR_COLOR: Color = Color(0.55, 1.0, 0.55, 0.6)

var _max_stockpile: int = Balance.new().max_stockpile

@onready var _body: Node3D = $Body
@onready var _crates: Array[Node] = $Body/Crates.get_children()
@onready var _label: Label3D = $Label
@onready var _stock: StockDisplay = $Stock
@onready var _build_label: Label3D = $BuildLabel
@onready var _ring: Node3D = $SelectionRing
@onready var _cannon_ring: RangeRing = $CannonRing
@onready var _repair_ring: RangeRing = $RepairRing


func _ready() -> void:
	var balance := Balance.new()
	_cannon_ring.show_range(balance.port_cannon_range, CANNON_COLOR)
	_repair_ring.show_range(balance.port_repair_range, REPAIR_COLOR)


## Le danger d'un port ennemi se voit toujours ; les portées de ses propres
## ports, seulement quand ils sont sélectionnés.
func set_enemy(is_enemy: bool) -> void:
	_cannon_ring.visible = is_enemy


func set_faction(faction: int) -> void:
	_body.add_child(FactionModels.create(FactionModels.PORTS[faction]))


## Tourne le quai et son ponton vers la mer.
func face(direction: Vector2) -> void:
	_body.rotation.y = MapSpace.to_yaw(direction.angle())


func show_stockpile(port: Port) -> void:
	var total: int = 0
	for goods: int in port.stockpile:
		total += port.stock_of(goods)
	for index: int in _crates.size():
		(_crates[index] as Node3D).visible = index < total
	_stock.show_stock(port, _max_stockpile)
	var next: int = port.next_goods(_max_stockpile)
	_label.text = "Stock plein"
	if next != Goods.NONE:
		_label.text = "%s dans %s" % [
			GoodsNames.NAMES[next], Countdown.text(port.production_time_left)
		]
	_label.visible = true


func show_construction(port: Port) -> void:
	_build_label.visible = port.is_building()
	_build_label.text = "Navire prêt dans %s" % Countdown.text(port.build_time_left)


func show_selected(is_selected: bool) -> void:
	_ring.visible = is_selected
	_cannon_ring.visible = is_selected
	_repair_ring.visible = is_selected
