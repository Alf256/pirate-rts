class_name TroopSystem
extends GameSystem
## La troupe de ouistitis des Indigènes (`Troop`). Le joueur les attribue un à un à ses
## exploitations, ou les en retire. Un camp de dressage en ajoute, un à la fois et contre de la
## nourriture, tant que la troupe n'est pas au complet. Il dort la nuit, comme une exploitation.

const ASSIGN: StringName = &"assign_marmoset"
const RECALL: StringName = &"recall_marmoset"
## Envoyés au seul propriétaire. Une exploitation neuve attend ses ouistitis.
const NEEDED: StringName = &"marmosets_needed"
const TRAINED: StringName = &"marmoset_trained"

const TIME_MARGIN: float = 0.001


static func assign_order(cart_id: int) -> Order:
	return Order.create(ASSIGN, [], Vector2.ZERO, cart_id)


static func recall_order(cart_id: int) -> Order:
	return Order.create(RECALL, [], Vector2.ZERO, cart_id)


## Pourquoi ce port ne commence pas un dressage, ou vide. `total` : voir `Troop`.
static func training_refusal(balance: Balance, port: Port, total: int, limit: int) -> String:
	if total >= limit:
		return "Troupe au complet : améliorez un camp de dressage"
	return Cost.refusal(balance, port, balance.training_cost)


func setup(state: Match, _config: MatchConfig) -> void:
	for player: Player in state.players.values():
		if player.faction == Faction.ISLANDER:
			player.troop.count = state.balance.starting_marmosets


func order_types() -> Array[StringName]:
	return [ASSIGN, RECALL]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var cart: FarmCart = state.farm_carts.get(order.target_id)
	if cart == null or cart.owner_id != player_id:
		return "Cette exploitation n'est pas à vous"
	var player: Player = state.players[player_id]
	if player.faction != Faction.ISLANDER:
		return "Votre camp n'a pas de ouistitis"
	if order.type == RECALL:
		return "" if cart.hands > 0 else "Aucun ouistiti n'y travaille"
	if cart.hands >= state.balance.marmosets_at_most:
		return "%d ouistitis au plus par exploitation" % state.balance.marmosets_at_most
	return player.troop.lack(state.farm_carts, player_id, 1)


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	state.farm_carts[order.target_id].hands += 1 if order.type == ASSIGN else -1


func tick(state: Match, delta: float) -> void:
	if not DayCycle.is_work_time(state.balance, state.time):
		return
	for player: Player in state.players.values():
		if player.faction == Faction.ISLANDER:
			_train(state, player, delta)


func _train(state: Match, player: Player, delta: float) -> void:
	var ports: Array[Port] = state.ports_of(player.id)
	var limit: int = Troop.limit(state.balance, ports)
	# Ceux qu'un dressage en cours va donner ont déjà leur place.
	var total: int = player.troop.total(state.soldiers, state.marmosets, player.id)
	for port: Port in ports:
		total += int(port.training_time_left > 0.0)
	for port: Port in ports:
		if not Troop.is_camp_in(port):
			continue
		if port.training_time_left <= 0.0:
			if not training_refusal(state.balance, port, total, limit).is_empty():
				continue
			Cost.pay(state.balance, port, state.balance.training_cost)
			port.training_time_left = state.balance.training_time
			total += 1
		port.training_time_left -= delta
		if port.training_time_left <= TIME_MARGIN:
			port.training_time_left = 0.0
			player.troop.count += 1
			state.emit_event(
				MatchEvent.create(TRAINED, {"port_name": port.port_name}), [player.id]
			)
