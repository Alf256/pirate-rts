class_name StockDisplay
extends Node3D
## Stock d'un port : une icône et une quantité par ressource, cinq par rangée.

const ICON_SIZE: float = 9.0
const COUNT_DROP: float = 7.0
const SPACING: float = 13.0
const COLUMNS: int = 5
const ROW_HEIGHT: float = 17.0
## Horizontale de l'écran : la caméra ne tourne jamais.
const SCREEN_RIGHT: Vector3 = Vector3(0.7071, 0.0, -0.7071)
const COUNT_STYLE: PackedScene = preload("res://game/ports/stock_count.tscn")

var _icons: Dictionary[int, GoodsIcon] = {}
var _counts: Dictionary[int, Label3D] = {}


func show_stock(port: Port, limit: int) -> void:
	var offered: Array[int] = port.offered_goods()
	var width: int = mini(offered.size(), COLUMNS)
	var rows: int = ceili(float(offered.size()) / COLUMNS)
	for index: int in offered.size():
		var goods: int = offered[index]
		if not _icons.has(goods):
			_add_goods(goods)
		# La dernière rangée garde sa hauteur : les autres montent au-dessus.
		var row: int = floori(float(index) / COLUMNS)
		var place: Vector3 = SCREEN_RIGHT * SPACING * (index % COLUMNS - (width - 1) / 2.0)
		place += Vector3.UP * ROW_HEIGHT * (rows - 1 - row)
		_icons[goods].position = place
		_counts[goods].position = place + Vector3.DOWN * COUNT_DROP
		_counts[goods].text = "%d/%d" % [port.stock_of(goods), limit]
	for goods: int in _icons:
		_icons[goods].visible = goods in offered
		_counts[goods].visible = goods in offered


func icon_for(goods: int) -> GoodsIcon:
	return _icons.get(goods)


func count_for(goods: int) -> Label3D:
	return _counts.get(goods)


func _add_goods(goods: int) -> void:
	var icon := GoodsIcon.new(0.0, ICON_SIZE)
	icon.show_goods(goods)
	add_child(icon)
	_icons[goods] = icon
	var count: Label3D = COUNT_STYLE.instantiate()
	add_child(count)
	_counts[goods] = count
