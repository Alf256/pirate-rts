class_name CommissionPanel
extends VBoxContainer
## Commande de la métropole au comptoir commercial du port sélectionné : ce qu'elle veut,
## l'or qu'elle apporte, et la réponse du joueur.

signal order_given(order: Order)

var _port: Port

@onready var _deal: HBoxContainer = $Deal
@onready var _goods_icon: TextureRect = $Deal/GoodsIcon
@onready var _wanted: Label = $Deal/Wanted
@onready var _gold: Label = $Deal/Gold
@onready var _status: Label = $Status
@onready var _answers: HBoxContainer = $Answers
@onready var _accept: Button = $Answers/Accept
@onready var _decline: Button = $Answers/Decline


func _ready() -> void:
	_accept.pressed.connect(func() -> void:
		order_given.emit(TradingPostSystem.accept_order(_port.id))
	)
	_decline.pressed.connect(func() -> void:
		order_given.emit(TradingPostSystem.decline_order(_port.id))
	)


func show_port(port: Port, view: PlayerView) -> void:
	_port = port
	visible = TradingPostSystem.is_open(port, view.players[port.owner_id].faction)
	if not visible:
		return
	var commission: Commission = port.commission
	_deal.visible = commission != null
	_answers.visible = commission != null and not commission.is_accepted()
	_status.visible = not _answers.visible
	if commission == null:
		_status.text = "prochaine dans %s" % Countdown.text(port.commission_wait)
		return
	_status.text = "navire marchand en route"
	_goods_icon.texture = GoodsIcon.TEXTURES[commission.goods]
	_wanted.text = str(commission.count)
	_gold.text = str(commission.gold)
	_deal.tooltip_text = "La métropole veut %s et paie %s" % [
		GoodsNames.counted(commission.goods, commission.count),
		GoodsNames.counted(Goods.GOLD, commission.gold),
	]
	var lacking: Dictionary[int, int] = Cost.missing(view.own_ports(), commission.price())
	_accept.disabled = not lacking.is_empty()
	_accept.tooltip_text = (
		"Mettez %s de côté : un navire marchand vient d'Europe les chercher et laisse %s ici.\n"
		+ "S'il est coulé ou pris avant votre port, vos ressources vous sont rendues."
	) % [
		GoodsNames.counted(commission.goods, commission.count),
		GoodsNames.counted(Goods.GOLD, commission.gold),
	] if lacking.is_empty() else "Il manque %s" % Cost.text(lacking)
	_decline.tooltip_text = "Une autre commande arrive dans %s" % Countdown.text(
		view.balance().commission_delay_of(view.player_id)
	)
