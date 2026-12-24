class_name SettlersPanel
extends PanelContainer
## Colons du port sélectionné : une ligne par unité, avec un bouton par ressource
## à portée et un menu de bâtiments.

signal order_given(order: Order)

const ROW_SCENE: PackedScene = preload("res://game/settlers/settlers_row.tscn")

var _view: PlayerView
var _port_id: int = 0
var _rows: Dictionary[int, SettlersRow] = {}

@onready var _content: VBoxContainer = $Content


func show_view(view: PlayerView) -> void:
	_view = view
	_refresh()


## 0 : aucun port sélectionné.
func show_selected(port_id: int) -> void:
	_port_id = port_id
	_refresh()


func row_for(settlers_id: int) -> SettlersRow:
	return _rows.get(settlers_id)


func _refresh() -> void:
	var units: Array[Settlers] = []
	if _view != null and _view.ports.has(_port_id):
		units = _view.settlers_of(_port_id)
	visible = not units.is_empty()
	var ids: Array = units.map(func(unit: Settlers) -> int: return unit.id)
	for settlers_id: int in _rows.keys():
		if settlers_id not in ids:
			_content.remove_child(_rows[settlers_id])
			_rows[settlers_id].queue_free()
			_rows.erase(settlers_id)
	for unit: Settlers in units:
		if not _rows.has(unit.id):
			var row: SettlersRow = ROW_SCENE.instantiate()
			_content.add_child(row)
			row.chosen.connect(_assign.bind(unit.id))
			row.building_chosen.connect(_build.bind(unit.id))
			_rows[unit.id] = row
		_rows[unit.id].show_settlers(unit, _view)


func _assign(goods: int, settlers_id: int) -> void:
	order_given.emit(HarvestSystem.assign_order(settlers_id, goods))


func _build(building: int, settlers_id: int) -> void:
	order_given.emit(BuildingSystem.build_order(settlers_id, building))
