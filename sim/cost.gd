class_name Cost
extends RefCounted
## Prix en ressources, par exemple `{Goods.WOOD: 2}`. Il se paie avec le stock de
## tous les ports du joueur, par `refusal` puis `pay` : l'or y remplace ce qui manque.
## `missing` et `take` prennent les ressources telles quelles, pour une recette ou une
## livraison.


## Un camp ne paie que ce qu'il peut se procurer sans voler.
static func for_faction(cost: Dictionary[int, int], faction: int) -> Dictionary[int, int]:
	var owed: Dictionary[int, int] = {}
	for goods: int in cost:
		if Goods.can_obtain(faction, goods):
			owed[goods] = cost[goods]
	return owed


## Ce prix, moins `discount` ressources. Il baisse par la plus demandée, sans jamais devenir
## gratuit.
static func reduced(price: Dictionary[int, int], discount: int) -> Dictionary[int, int]:
	var left: Dictionary[int, int] = price.duplicate()
	for unit: int in mini(discount, units(price) - 1):
		var most: int = left.find_key(left.values().max())
		left[most] -= 1
		if left[most] == 0:
			left.erase(most)
	return left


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


## Raison pour laquelle ces ports, tous ceux d'un joueur, ne peuvent pas payer, ou vide.
## `is_sawmill` : seule une scierie peut prendre le bois gardé pour la première.
static func refusal(
	balance: Balance, ports: Array[Port], price: Dictionary[int, int], is_sawmill: bool = false
) -> String:
	var owed: Dictionary[int, int] = settled(balance, ports, price)
	var lacking: Dictionary[int, int] = missing(ports, owed)
	if not lacking.is_empty():
		return "Il manque %s" % text(lacking)
	if not is_sawmill and Sawmill.is_breaking_reserve(balance, ports, owed):
		return Sawmill.kept_text(balance)
	return ""


## Paie ce prix, comme `take`.
static func pay(
	balance: Balance, ports: Array[Port], price: Dictionary[int, int]
) -> Dictionary[int, Dictionary]:
	return take(ports, settled(balance, ports, price))


## Ce que ces ports versent vraiment pour ce prix : chez les pirates ou avec un hôtel des
## monnaies, de l'or y remplace ce qui manque. Le prix reste tel quel si leur or n'y suffit pas.
static func settled(
	balance: Balance, ports: Array[Port], price: Dictionary[int, int]
) -> Dictionary[int, int]:
	var worth: int = UniqueBuilding.gold_worth(balance, ports)
	var lacking: Dictionary[int, int] = missing(ports, price)
	if worth == 0 or lacking.is_empty() or lacking.has(Goods.GOLD):
		return price
	var owed: Dictionary[int, int] = price.duplicate()
	for goods: int in lacking:
		owed[goods] -= lacking[goods]
		if owed[goods] == 0:
			owed.erase(goods)
	owed[Goods.GOLD] = owed.get(Goods.GOLD, 0) + ceili(units(lacking) / float(worth))
	return owed if owed[Goods.GOLD] <= available(ports, Goods.GOLD) else price


## Combien de fois payer d'un coup un petit prix à payer `needed` fois : une seule, ou
## autant que 1 or en remplace. 0 si ces ports ne peuvent pas payer.
static func times_at_once(
	balance: Balance, ports: Array[Port], price: Dictionary[int, int], needed: int
) -> int:
	if not refusal(balance, ports, price).is_empty():
		return 0
	if missing(ports, price).is_empty():
		return 1
	var times: int = clampi(UniqueBuilding.gold_worth(balance, ports) / units(price), 1, needed)
	return times if refusal(balance, ports, repeated(price, times)).is_empty() else 1


static func repeated(price: Dictionary[int, int], times: int) -> Dictionary[int, int]:
	var total: Dictionary[int, int] = {}
	for goods: int in price:
		total[goods] = price[goods] * times
	return total


## Nombre de ressources de ce prix, toutes sortes confondues.
static func units(price: Dictionary[int, int]) -> int:
	var total: int = 0
	for goods: int in price:
		total += price[goods]
	return total


## Rend tout, même si un stock dépasse alors sa limite : rien n'est perdu.
static func give_back(ports: Dictionary[int, Port], paid: Dictionary[int, Dictionary]) -> void:
	for port_id: int in paid:
		for goods: int in paid[port_id]:
			for unit: int in paid[port_id][goods]:
				ports[port_id].add_goods(goods)


## « 2 bois, 1 nourriture »
static func text(cost: Dictionary[int, int]) -> String:
	var parts: PackedStringArray = []
	for goods: int in cost:
		parts.append(GoodsNames.counted(goods, cost[goods]))
	return ", ".join(parts)
