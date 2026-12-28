class_name CommissionStrips
extends VBoxContainer
## Commandes de la métropole qui attendent une réponse, en haut à droite, sous les quêtes :
## une ligne par colonie, qui la nomme et dit l'échange.

signal colony_chosen(port: Port)

const STRIP_SCENE: PackedScene = preload("res://game/commissions/commission_strip.tscn")
const GAP: float = 6.0

var _strips: Dictionary[int, Button] = {}


## Reste sous ce panneau, quelle que soit sa hauteur.
func stay_under(panel: Control) -> void:
	var follow: Callable = func() -> void:
		offset_top = panel.position.y + panel.size.y + (GAP if panel.size.y > 0.0 else 0.0)
		offset_bottom = offset_top
	panel.item_rect_changed.connect(follow)
	follow.call()


func show_view(view: PlayerView) -> void:
	var gone: Array[int] = _strips.keys()
	for port: Port in view.ports.values():
		if port.owner_id != view.player_id or port.commission == null or (
			port.commission.is_accepted()
		):
			continue
		gone.erase(port.id)
		if not _strips.has(port.id):
			_strips[port.id] = _add_strip()
		var strip: Button = _strips[port.id]
		strip.set_meta(&"port", port)
		strip.text = "Commande pour %s\n%s contre %s" % [
			port.port_name,
			GoodsNames.counted(port.commission.goods, port.commission.count),
			GoodsNames.counted(Goods.GOLD, port.commission.gold),
		]
		if port.other_commission != null:
			strip.text += "\nou %s contre %s" % [
				GoodsNames.counted(port.other_commission.goods, port.other_commission.count),
				GoodsNames.counted(Goods.GOLD, port.other_commission.gold),
			]
	for port_id: int in gone:
		_strips[port_id].queue_free()
		_strips.erase(port_id)


func _add_strip() -> Button:
	var strip: Button = STRIP_SCENE.instantiate()
	strip.pressed.connect(func() -> void: colony_chosen.emit(strip.get_meta(&"port") as Port))
	add_child(strip)
	return strip
