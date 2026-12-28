class_name GoodsCounts
extends GridContainer
## Une icône et une quantité par ressource, dans l'interface. `columns` : combien par
## ligne.

const WARNING: Color = Color(1.0, 0.45, 0.36)

@export var icon_size: float = 26.0
@export var font_size: int = 15

var _labels: Dictionary[int, Label] = {}


func _ready() -> void:
	for goods: int in Goods.ALL:
		_add_count(goods)


## Les quantités de `warned` sont en rouge.
func show_counts(texts: Dictionary[int, String], warned: Array[int] = []) -> void:
	# Le bonheur n'a sa place que dans un prix qui en demande.
	if texts.has(Goods.HAPPINESS) and not _labels.has(Goods.HAPPINESS):
		_add_count(Goods.HAPPINESS)
	for goods: int in _labels:
		(_labels[goods].get_parent() as Control).visible = texts.has(goods)
		_labels[goods].text = texts.get(goods, "")
		_labels[goods].modulate = WARNING if goods in warned else Color.WHITE


func text_for(goods: int) -> String:
	return _labels[goods].text


func _add_count(goods: int) -> void:
	var item := HBoxContainer.new()
	item.add_theme_constant_override(&"separation", 3)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.visible = false
	var icon := TextureRect.new()
	icon.texture = GoodsIcon.TEXTURES[goods]
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2.ONE * icon_size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_child(icon)
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", font_size)
	item.add_child(label)
	add_child(item)
	_labels[goods] = label
