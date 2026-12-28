class_name RefiningRow
extends Button
## Une ressource que le port fabrique : le temps restant ou ce qui manque. Un clic
## arrête ou relance le travail.

const PAUSED: Color = Color(1.0, 1.0, 1.0, 0.5)

var product: int = Goods.NONE

@onready var _icon: TextureRect = $Content/Icon
@onready var _status: Label = $Content/Status


func show_product(p_product: int, port: Port, view: PlayerView) -> void:
	product = p_product
	var balance: Balance = view.balance()
	var faction: int = view.players[port.owner_id].faction
	_icon.texture = GoodsIcon.TEXTURES[product]
	var is_paused: bool = product in port.paused_products
	_status.text = describe(product, port, view)
	modulate = PAUSED if is_paused else Color.WHITE
	tooltip_text = "%s : %s → 1 cargaison en %s\n%sCliquez pour %s." % [
		GoodsNames.NAMES[product], Cost.text(balance.recipe(product, faction)),
		Countdown.text(port.refining_time(balance, product)),
		_night_text(view),
		"reprendre" if is_paused else "arrêter et garder vos ressources",
	]


## Où en est cette ressource : arrêtée, en route, ou ce qui manque.
static func describe(made: int, port: Port, view: PlayerView) -> String:
	var porters: Porters = view.porters_for(port, Building.PRODUCTS.find_key(made))
	var balance: Balance = view.balance()
	if made in port.paused_products:
		return "arrêté"
	if not DayCycle.is_work_time(balance, view.time):
		return "arrêt de nuit"
	if not RefiningSystem.has_room(port, made, balance):
		return "stock plein"
	if porters != null and porters.is_supplying():
		return "%s %s" % [
			Cart.title(view.players[port.owner_id].faction),
			"en fuite" if porters.is_fleeing() else "en route",
		]
	var lacking: Dictionary[int, int] = RefiningSystem.missing(
		port, made, balance, view.players[port.owner_id].faction
	)
	if not lacking.is_empty() and (porters == null or not porters.is_delivered):
		return "manque %s" % Cost.text(lacking)
	return "dans %s" % Countdown.text(
		port.refining.get(made, port.refining_time(balance, made))
	)


static func _night_text(view: PlayerView) -> String:
	var wait: float = DayCycle.time_to_work(view.balance(), view.time)
	return "Arrêté pour la nuit, il reprend dans %s\n" % Countdown.text(wait) if wait > 0.0 else ""
