class_name GoodsTile
extends Button
## Case d'une ressource dans l'échange : son image et sa quantité. Clic : une cargaison.
## Maj + clic : tout ce qui tient.

signal chosen(goods: int, is_all: bool)

const SIDE: float = 64.0
const FADED: Color = Color(1.0, 1.0, 1.0, 0.35)

var goods: int = Goods.NONE
var _icon := TextureRect.new()
var _count := Label.new()


func _init() -> void:
	custom_minimum_size = Vector2.ONE * SIDE
	focus_mode = Control.FOCUS_NONE
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	add_child(_icon)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count.add_theme_color_override(&"font_outline_color", Color(0.1, 0.06, 0.03))
	_count.add_theme_constant_override(&"outline_size", 6)
	_count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	add_child(_count)
	pressed.connect(func() -> void: chosen.emit(goods, Input.is_key_pressed(KEY_SHIFT)))


## `Goods.NONE` : une place vide. `refusal` : pourquoi un clic ne ferait rien, ou vide.
func show_goods(p_goods: int, count: String, tooltip: String, refusal: String) -> void:
	goods = p_goods
	_icon.texture = GoodsIcon.TEXTURES.get(goods)
	_icon.modulate = Color.WHITE if refusal.is_empty() else FADED
	_count.text = count
	disabled = not refusal.is_empty() or goods == Goods.NONE
	tooltip_text = tooltip if refusal.is_empty() else "%s\n%s" % [tooltip, refusal]


func count_text() -> String:
	return _count.text
