class_name Cost
extends RefCounted
## Prix en ressources, par exemple `{Goods.WOOD: 2}`. Il se paie avec le stock de
## tous les ports du joueur. Sert aux navires et servira aux bâtiments.


## Un camp ne paie que ce qu'il peut récolter : les pirates n'ont que du bois.
static func for_faction(cost: Dictionary[int, int], faction: int) -> Dictionary[int, int]:
	var owed: Dictionary[int, int] = {}
	for goods: int in cost:
		if Goods.can_harvest(faction, goods):
			owed[goods] = cost[goods]
	return owed


static func available(ports: Array[Port], goods: int) -> int:
	var total: int = 0
	for port: Port in ports:
		total += port.stock_of(goods)
	return total


## Ce qui manque pour payer. Vide si tout y est.
static func missing(ports: Array[Port], cost: Dictionary[int, int]) -> Dictionary[int, int]:
	var lacking: Dictionary[int, int] = {}
	for goods: int in cost:
		var shortfall: int = cost[goods] - available(ports, goods)
		if shortfall > 0:
			lacking[goods] = shortfall
	return lacking


## Vide d'abord les premiers ports donnés. Renvoie ce que chaque port a payé, à
## garder pour `give_back`.
static func take(ports: Array[Port], cost: Dictionary[int, int]) -> Dictionary[int, Dictionary]:
	assert(missing(ports, cost).is_empty())
	var paid: Dictionary[int, Dictionary] = {}
	for goods: int in cost:
		var left: int = cost[goods]
		for port: Port in ports:
			while left > 0 and port.stock_of(goods) > 0:
				port.take_goods(goods)
				var share: Dictionary = paid.get_or_add(port.id, {})
				share[goods] = share.get(goods, 0) + 1
				left -= 1
	return paid


## Rend tout, même si un stock dépasse alors sa limite : rien n'est perdu.
static func give_back(ports: Dictionary[int, Port], paid: Dictionary[int, Dictionary]) -> void:
	for port_id: int in paid:
		for goods: int in paid[port_id]:
			for unit: int in paid[port_id][goods]:
				ports[port_id].add_goods(goods)


## « 2 bois, 1 rhum »
static func text(cost: Dictionary[int, int]) -> String:
	var parts: PackedStringArray = []
	for goods: int in cost:
		var goods_name: String = GoodsNames.NAMES[goods].to_lower()
		if goods == Goods.FURS and cost[goods] == 1:
			goods_name = goods_name.trim_suffix("s")
		parts.append("%d %s" % [cost[goods], goods_name])
	return ", ".join(parts)
