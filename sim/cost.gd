class_name Cost
extends RefCounted
## Prix en ressources, par exemple `{Goods.WOOD: 2}`. Il se paie avec le stock d'une
## seule colonie, par `refusal` puis `pay` : l'or y remplace ce qui manque.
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


## Ce qui manque pour payer. Vide si tout y est.
static func missing(port: Port, cost: Dictionary[int, int]) -> Dictionary[int, int]:
	var lacking: Dictionary[int, int] = {}
	for goods: int in cost:
		var shortfall: int = cost[goods] - port.stock_of(goods)
		if shortfall > 0:
			lacking[goods] = shortfall
	return lacking


## Renvoie ce que le port a payé, à garder pour `give_back`.
static func take(port: Port, cost: Dictionary[int, int]) -> Dictionary[int, int]:
	assert(missing(port, cost).is_empty())
	for goods: int in cost:
		for _unit: int in cost[goods]:
			port.take_goods(goods)
	return cost.duplicate()


## Raison pour laquelle ce port ne peut pas payer, ou vide.
## `is_sawmill` : seule une scierie peut prendre le bois gardé pour la première.
static func refusal(
	balance: Balance, port: Port, price: Dictionary[int, int], is_sawmill: bool = false
) -> String:
	var owed: Dictionary[int, int] = settled(balance, port, price)
	var lacking: Dictionary[int, int] = missing(port, owed)
	if not lacking.is_empty():
		return "Il manque %s" % text(lacking)
	if not is_sawmill and Sawmill.is_breaking_reserve(balance, port, owed):
		return Sawmill.kept_text(balance)
	return ""


## Paie ce prix, comme `take`.
static func pay(
	balance: Balance, port: Port, price: Dictionary[int, int]
) -> Dictionary[int, int]:
	return take(port, settled(balance, port, price))


## Ce que ce port verse vraiment pour ce prix : chez les pirates ou avec un hôtel des
## monnaies, de l'or y remplace ce qui manque. Le prix reste tel quel si son or n'y suffit pas.
static func settled(
	balance: Balance, port: Port, price: Dictionary[int, int]
) -> Dictionary[int, int]:
	var worth: int = UniqueBuilding.gold_worth(balance, port)
	var lacking: Dictionary[int, int] = missing(port, price)
	if worth == 0 or lacking.is_empty() or (
		lacking.has(Goods.GOLD) or lacking.has(Goods.HAPPINESS)
	):
		return price
	var owed: Dictionary[int, int] = price.duplicate()
	for goods: int in lacking:
		owed[goods] -= lacking[goods]
		if owed[goods] == 0:
			owed.erase(goods)
	owed[Goods.GOLD] = owed.get(Goods.GOLD, 0) + ceili(units(lacking) / float(worth))
	return owed if owed[Goods.GOLD] <= port.stock_of(Goods.GOLD) else price


## Combien de fois payer d'un coup un petit prix à payer `needed` fois : une seule, ou
## autant que 1 or en remplace. 0 si ce port ne peut pas payer.
static func times_at_once(
	balance: Balance, port: Port, price: Dictionary[int, int], needed: int
) -> int:
	if not refusal(balance, port, price).is_empty():
		return 0
	if missing(port, price).is_empty():
		return 1
	var times: int = clampi(UniqueBuilding.gold_worth(balance, port) / units(price), 1, needed)
	return times if refusal(balance, port, repeated(price, times)).is_empty() else 1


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
static func give_back(port: Port, paid: Dictionary[int, int]) -> void:
	for goods: int in paid:
		for _unit: int in paid[goods]:
			port.add_goods(goods)


## « 2 bois, 1 nourriture »
static func text(cost: Dictionary[int, int]) -> String:
	var parts: PackedStringArray = []
	for goods: int in cost:
		parts.append(GoodsNames.counted(goods, cost[goods]))
	return ", ".join(parts)
