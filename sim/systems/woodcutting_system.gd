class_name WoodcuttingSystem
extends GameSystem
## Les colons abattent les arbres : un par colon et par trajet, au plus près de
## celui que le joueur a désigné. Un arbre abattu disparaît pour tout le monde ;
## `RegrowthSystem` le fait repousser.
## `HarvestSystem` les mène jusqu'aux arbres et ramène le bois.

const CUT: StringName = &"cut_trees"
## Annonce des arbres abattus, sous la clé `TREES`.
const FELLED: StringName = &"trees_felled"
const TREES: String = "trees"

## Un ordre vise un arbre à cette distance près.
const AIM_MARGIN: float = 1.0
## Place des colons devant l'arbre qu'ils abattent.
const ARM_LENGTH: float = 1.5


static func cut_order(settlers_id: int, tree: Vector2) -> Order:
	return Order.create(CUT, [], tree, settlers_id)


## Annonce tous les arbres déjà abattus à un joueur qui revient.
static func tell_felled(state: Match, player_id: int) -> void:
	if not state.felled.is_empty():
		_announce(state, PackedInt32Array(state.felled.keys()), [player_id])
		RegrowthSystem.tell_growth(state, player_id)


## `is_for_good` : ces arbres ne repousseront pas.
static func fell(state: Match, trees: PackedInt32Array, is_for_good: bool = false) -> void:
	for tree: int in trees:
		state.felled[tree] = true
	if not is_for_good:
		RegrowthSystem.plan(state, trees)
	_announce(state, trees, state.players.keys())


## Arbres que des colons ou une scierie vont déjà abattre.
static func taken_trees(state: Match) -> Dictionary[int, bool]:
	var taken: Dictionary[int, bool] = {}
	for settlers: Settlers in state.settlers.values():
		for tree: int in settlers.trees:
			taken[tree] = true
	for cart: FarmCart in state.farm_carts.values():
		for tree: int in cart.trees:
			taken[tree] = true
	return taken


## Arbres du prochain trajet, du plus proche au plus éloigné de celui désigné. Vide
## s'il n'en reste aucun à portée.
static func choose_trees(state: Match, settlers: Settlers, port: Port) -> PackedInt32Array:
	var taken: Dictionary[int, bool] = taken_trees(state)
	var forest: Forest = state.map.forest()
	var chosen: PackedInt32Array = []
	var distances: PackedFloat32Array = []
	for tree: int in forest.reachable(port.position, state.balance.harvest_range):
		if state.felled.has(tree) or taken.has(tree):
			continue
		var distance: float = forest.position_of(tree).distance_squared_to(settlers.aim)
		var rank: int = distances.bsearch(distance)
		if rank < state.balance.trees_per_load:
			distances.insert(rank, distance)
			chosen.insert(rank, tree)
			distances.resize(mini(distances.size(), state.balance.trees_per_load))
			chosen.resize(distances.size())
	return chosen


func order_types() -> Array[StringName]:
	return [CUT]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var settlers: Settlers = state.settlers.get(order.target_id)
	if settlers == null or settlers.owner_id != player_id:
		return "Ces colons ne sont pas à vous"
	var forest: Forest = state.map.forest()
	var trees: Array = Array(forest.near(order.target, AIM_MARGIN)).filter(
		func(tree: int) -> bool: return not state.felled.has(tree)
	)
	if trees.is_empty():
		return "Il n'y a pas d'arbre ici"
	var in_reach: PackedInt32Array = forest.reachable(
		state.ports[settlers.port_id].position, state.balance.harvest_range
	)
	if not trees.any(func(tree: int) -> bool: return tree in in_reach):
		return "Ces arbres sont trop loin du port de ces colons"
	return ""


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var settlers: Settlers = state.settlers[order.target_id]
	settlers.goods = Goods.WOOD
	settlers.aim = order.target
	settlers.is_sent = true
	settlers.turn_back()


static func _announce(state: Match, trees: PackedInt32Array, audience: Array[int]) -> void:
	if not trees.is_empty():
		state.emit_event(MatchEvent.create(FELLED, {TREES: trees}), audience)
