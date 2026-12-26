class_name Sawmill
extends RefCounted
## Scierie : l'exploitation du bois, que le joueur pose où il veut près des arbres.
## `ExploitationSystem` la fait travailler. Le prix de la première est gardé d'office :
## sans elle, un joueur qui a tout dépensé n'aurait plus jamais de bois.

const KEPT: String = "Gardez %s pour votre première scierie : bâtissez-la d'abord"
const NO_TREES: String = "Il n'y a pas assez d'arbres autour de cette place"


## Arbres debout qu'une scierie posée ici coupera, du plus proche au plus éloigné.
static func trees_around(
	balance: Balance, map: SeaMap, felled: Dictionary[int, bool], place: Vector2
) -> PackedInt32Array:
	var forest: Forest = map.forest()
	var standing: Array[int] = []
	for tree: int in forest.within_walk(place, balance.sawmill_reach):
		if not felled.has(tree):
			standing.append(tree)
	standing.sort_custom(func(one: int, other: int) -> bool:
		return (
			forest.position_of(one).distance_squared_to(place)
			< forest.position_of(other).distance_squared_to(place)
		)
	)
	return PackedInt32Array(standing)


## Arbres de sa prochaine cargaison, que personne d'autre n'abat. Vide s'il en manque un.
static func choose_trees(state: Match, place: Vector2) -> PackedInt32Array:
	var taken: Dictionary[int, bool] = WoodcuttingSystem.taken_trees(state)
	var chosen: PackedInt32Array = []
	for tree: int in trees_around(state.balance, state.map, state.felled, place):
		if not taken.has(tree):
			chosen.append(tree)
			if chosen.size() == state.balance.trees_per_load:
				return chosen
	return []


## Bois que ces ports, tous ceux d'un joueur, gardent pour la première scierie.
static func kept_wood(balance: Balance, ports: Array[Port]) -> int:
	for port: Port in ports:
		if port.has_building(Building.SAWMILL) or port.is_awaiting_sawmill:
			return 0
	return balance.building_cost(Building.SAWMILL)[Goods.WOOD]


## Vrai si payer ce prix entame le bois gardé.
static func is_breaking_reserve(
	balance: Balance, ports: Array[Port], price: Dictionary[int, int]
) -> bool:
	var wood: int = price.get(Goods.WOOD, 0)
	return wood > 0 and Cost.available(ports, Goods.WOOD) - wood < kept_wood(balance, ports)


static func kept_text(balance: Balance) -> String:
	return KEPT % Cost.text(balance.building_cost(Building.SAWMILL))
