class_name RefiningRow
extends Button
## Une ressource que le port fabrique : le temps restant ou ce qui manque. Un clic
## arrête ou relance le travail.

const PAUSED: Color = Color(1.0, 1.0, 1.0, 0.5)

var product: int = Goods.NONE

@onready var _icon: TextureRect = $Content/Icon
@onready var _status: Label = $Content/Status


func show_product(p_product: int, port: Port, balance: Balance, faction: int) -> void:
	product = p_product
	_icon.texture = GoodsIcon.TEXTURES[product]
	var is_paused: bool = product in port.paused_products
	_status.text = _describe(port, balance, faction)
	modulate = PAUSED if is_paused else Color.WHITE
	tooltip_text = "%s : %s → 1 cargaison en %s\nClique pour %s." % [
		GoodsNames.NAMES[product], Cost.text(balance.recipe(product, faction)),
		Countdown.text(port.refining_time(balance, product)),
		"reprendre" if is_paused else "arrêter et garder tes ressources",
	]


func _describe(port: Port, balance: Balance, faction: int) -> String:
	if product in port.paused_products:
		return "arrêté"
	if not RefiningSystem.has_room(port, product, balance):
		return "stock plein"
	var lacking: Dictionary[int, int] = RefiningSystem.missing(port, product, balance, faction)
	if not lacking.is_empty():
		return "manque %s" % Cost.text(lacking)
	return "dans %s" % Countdown.text(
		port.refining.get(product, port.refining_time(balance, product))
	)
