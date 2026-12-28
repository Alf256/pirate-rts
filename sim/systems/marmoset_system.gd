class_name MarmosetSystem
extends GameSystem
## Un dresseur envoie ses ouistitis voler dans un port ennemi de son île. Chacun prend une
## cargaison et la rapporte au dresseur ; ramenée près d'un village, elle va au stock et donne
## du bonheur et des points. Un tir fait lâcher la cargaison, qui reste au port. Un ouistiti
## dont le dresseur s'en va est perdu.

const STEAL: StringName = &"steal_with_marmoset"
const REPLACE: StringName = &"replace_marmoset"
## Envoyés au seul propriétaire du dresseur.
const FETCHED: StringName = &"marmoset_fetched"
const EMPTY_HANDED: StringName = &"marmoset_empty_handed"
const LOST: StringName = &"marmoset_lost"
const DELIVERED: StringName = &"loot_delivered"

## À cette distance de son dresseur, il lui saute sur l'épaule.
const JOIN_REACH: float = 1.5
## Un dresseur qui a bougé d'autant change le chemin du retour.
const CHASE_STEP: float = 4.0
## Autour du point visé, là où l'on cherche le port désigné.
const PICK_REACH: float = 4.0
const TIME_MARGIN: float = 0.001


## `place` : le milieu du port visé.
static func steal_order(trainer_id: int, place: Vector2) -> Order:
	return Order.create(STEAL, [], place, trainer_id)


static func replace_order(trainer_id: int) -> Order:
	return Order.create(REPLACE, [], Vector2.ZERO, trainer_id)


## Ceux que ce dresseur a envoyés et qui ne sont pas revenus.
static func away(marmosets: Dictionary[int, Marmoset], trainer_id: int) -> Array[Marmoset]:
	return marmosets.values().filter(
		func(marmoset: Marmoset) -> bool: return marmoset.trainer_id == trainer_id
	)


## Combien ce dresseur en a perdu.
static func missing(
	balance: Balance, trainer: Soldiers, marmosets: Dictionary[int, Marmoset]
) -> int:
	return balance.marmosets_per_trainer - trainer.marmosets - away(marmosets, trainer.id).size()


func order_types() -> Array[StringName]:
	return [STEAL, REPLACE]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var trainer: Soldiers = state.soldiers.get(order.target_id)
	if trainer == null or trainer.owner_id != player_id:
		return "Ce dresseur n'est pas à vous"
	if trainer.weapon != SoldiersWeapon.MARMOSETS:
		return "Cette unité n'a pas de ouistitis"
	if order.type == REPLACE:
		return _replace_rejection(state, trainer)
	return _steal_rejection(state, trainer, order)


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var trainer: Soldiers = state.soldiers[order.target_id]
	if order.type == REPLACE:
		var village: Port = _village_near(state, trainer)
		Cost.pay(state.balance, village, state.balance.marmoset_cost)
		trainer.marmosets += 1
		return
	var port: Port = _enemy_port_at(state, player_id, order.target)
	var marmoset := Marmoset.new()
	marmoset.id = state.new_id()
	marmoset.owner_id = player_id
	marmoset.trainer_id = trainer.id
	marmoset.position = trainer.position
	marmoset.port_id = port.id
	_aim(state, marmoset, _place_to_grab(state, trainer.position, port))
	state.marmosets[marmoset.id] = marmoset
	trainer.marmosets -= 1


## Passe après la marche et les combats à terre.
func tick(state: Match, delta: float) -> void:
	for port: Port in state.ports.values():
		port.theft_wait = maxf(port.theft_wait - delta, 0.0)
	if not state.marmosets.is_empty():
		state.land.set_obstacles(LandNavigation.obstacles_of(state))
	for marmoset: Marmoset in state.marmosets.values():
		_move(state, marmoset, delta)
	for unit: Soldiers in state.soldiers.values():
		if not unit.loot.is_empty() and not unit.is_aboard():
			_deliver(state, unit)


## Un tir l'a touché : il lâche tout et rentre.
static func scare(state: Match, marmoset: Marmoset) -> void:
	if marmoset.is_loaded and state.ports.has(marmoset.port_id):
		state.ports[marmoset.port_id].add_goods(marmoset.goods)
	marmoset.goods = Goods.NONE
	marmoset.is_loaded = false
	marmoset.is_scared = true
	_turn_back(marmoset)


static func _turn_back(marmoset: Marmoset) -> void:
	marmoset.is_grabbing = false
	marmoset.is_returning = true
	marmoset.route.clear()


func _steal_rejection(state: Match, trainer: Soldiers, order: Order) -> String:
	if trainer.is_aboard():
		return "Ce dresseur est en mer : débarquez-le d'abord"
	var port: Port = _enemy_port_at(state, trainer.owner_id, order.target)
	if port == null:
		return "Désignez un port ennemi"
	state.land.set_obstacles(LandNavigation.obstacles_of(state))
	var place: Vector2 = _place_to_grab(state, trainer.position, port)
	if place == LandNavigation.NOWHERE or _route(state, trainer.position, place).is_empty():
		return "Vos ouistitis ne nagent pas : ce port est sur une autre terre"
	if trainer.position.distance_to(port.position) > state.balance.theft_range:
		return "Trop loin : approchez votre dresseur à %d unités de ce port" % (
			roundi(state.balance.theft_range)
		)
	var out: Array[Marmoset] = away(state.marmosets, trainer.id)
	if trainer.loot.size() + out.size() >= state.balance.trainer_loot:
		return "Votre dresseur n'a plus de place : ramenez son butin au village"
	if trainer.marmosets == 0:
		return "Aucun ouistiti auprès de ce dresseur"
	for marmoset: Marmoset in state.marmosets.values():
		if marmoset.owner_id == trainer.owner_id and marmoset.port_id == port.id and (
			not marmoset.is_returning
		):
			return "Un de vos ouistitis vole déjà ce port"
	if port.theft_wait > 0.0:
		return "Ce port est sur ses gardes : revenez dans %d secondes" % ceili(port.theft_wait)
	return ""


func _replace_rejection(state: Match, trainer: Soldiers) -> String:
	if missing(state.balance, trainer, state.marmosets) <= 0:
		return "Ce dresseur a tous ses ouistitis"
	var village: Port = null if trainer.is_aboard() else _village_near(state, trainer)
	if village == null:
		return "Ramenez d'abord ce dresseur près d'un de vos villages"
	return Cost.refusal(state.balance, village, state.balance.marmoset_cost)


func _village_near(state: Match, trainer: Soldiers) -> Port:
	return Barracks.port_near(state.balance, trainer, state.ports_of(trainer.owner_id))


func _enemy_port_at(state: Match, player_id: int, place: Vector2) -> Port:
	for port: Port in state.ports.values():
		if port.owner_id != player_id and port.position.distance_to(place) <= PICK_REACH:
			return port
	return null


## Au pied du port, du côté d'où il vient : les canons du quai gardent l'autre.
func _place_to_grab(state: Match, from: Vector2, port: Port) -> Vector2:
	var edge: Vector2 = port.position + port.position.direction_to(from) * state.balance.port_radius
	return state.land.nearest_walkable(edge, SoldiersSystem.AIM_REACH)


func _route(state: Match, from: Vector2, to: Vector2) -> Array[Vector2]:
	var start: Vector2 = state.land.nearest_walkable(from, SoldiersSystem.AIM_REACH)
	return [] if start == LandNavigation.NOWHERE else state.land.find_route(start, to)


func _aim(state: Match, marmoset: Marmoset, place: Vector2) -> void:
	marmoset.destination = place
	marmoset.route = _route(state, marmoset.position, place)


func _move(state: Match, marmoset: Marmoset, delta: float) -> void:
	var trainer: Soldiers = state.soldiers.get(marmoset.trainer_id)
	if trainer == null or trainer.is_aboard():
		_lose(state, marmoset)
		return
	if marmoset.is_returning:
		_come_back(state, marmoset, trainer, delta)
		return
	var port: Port = state.ports.get(marmoset.port_id)
	if port == null or port.owner_id == marmoset.owner_id:
		_turn_back(marmoset)
		return
	if not marmoset.is_grabbing:
		_run(state, marmoset, delta)
		if marmoset.route.is_empty():
			marmoset.is_grabbing = true
			marmoset.grab_time_left = state.balance.theft_time
		return
	marmoset.grab_time_left -= delta
	if marmoset.grab_time_left <= TIME_MARGIN:
		_take(state, marmoset, port)
		_turn_back(marmoset)


func _come_back(state: Match, marmoset: Marmoset, trainer: Soldiers, delta: float) -> void:
	if marmoset.route.is_empty() or (
		marmoset.destination.distance_to(trainer.position) > CHASE_STEP
	):
		_aim(state, marmoset, state.land.nearest_walkable(
			trainer.position, SoldiersSystem.AIM_REACH
		))
		if marmoset.route.is_empty():
			_lose(state, marmoset)
			return
	_run(state, marmoset, delta)
	if marmoset.position.distance_to(trainer.position) > JOIN_REACH and (
		not marmoset.route.is_empty()
	):
		return
	state.marmosets.erase(marmoset.id)
	trainer.marmosets += 1
	if marmoset.is_loaded:
		trainer.loot.append(marmoset.goods)
		state.emit_event(
			MatchEvent.create(FETCHED, {"goods": marmoset.goods}), [marmoset.owner_id]
		)


func _run(state: Match, marmoset: Marmoset, delta: float) -> void:
	var distance: float = state.balance.marmoset_speed * delta
	while distance > 0.0 and not marmoset.route.is_empty():
		var step: float = minf(distance, marmoset.position.distance_to(marmoset.route[0]))
		marmoset.position = marmoset.position.move_toward(marmoset.route[0], step)
		distance -= step
		if marmoset.position == marmoset.route[0]:
			marmoset.route.pop_front()


func _lose(state: Match, marmoset: Marmoset) -> void:
	if marmoset.is_loaded:
		scare(state, marmoset)
	state.marmosets.erase(marmoset.id)
	state.emit_event(MatchEvent.create(LOST), [marmoset.owner_id])


## Le port volé apprend où, jamais d'où venait le voleur.
func _take(state: Match, marmoset: Marmoset, port: Port) -> void:
	var goods: int = _most_stocked(state.balance, port)
	if port.theft_wait > 0.0 or goods == Goods.NONE:
		state.emit_event(MatchEvent.create(EMPTY_HANDED), [marmoset.owner_id])
		return
	port.take_goods(goods)
	port.theft_wait = state.balance.theft_delay
	marmoset.load_up(goods)
	state.emit_event(MatchEvent.create(LandCombatSystem.ALERT, {
		"kind": LandCombatSystem.Kind.THEFT, "position": port.position,
		"port_name": port.port_name, "goods": goods,
	}), [port.owner_id])


## Ce que ce port a en plus grande quantité, sans toucher au bois de sa première scierie.
func _most_stocked(balance: Balance, port: Port) -> int:
	var most: int = Goods.NONE
	for goods: int in port.stockpile:
		if port.stock_of(goods) == 0 or (
			most != Goods.NONE and port.stock_of(goods) <= port.stock_of(most)
		):
			continue
		if not Sawmill.is_breaking_reserve(balance, port, {goods: 1}):
			most = goods
	return most


## Rien n'est perdu, même si le stock dépasse alors sa limite.
func _deliver(state: Match, trainer: Soldiers) -> void:
	var village: Port = _village_near(state, trainer)
	if village == null:
		return
	var count: int = trainer.loot.size()
	for goods: int in trainer.loot:
		village.add_goods(goods)
	trainer.loot.clear()
	state.players[trainer.owner_id].happiness.points += count * state.balance.theft_happiness
	state.add_score(trainer.owner_id, count * state.balance.theft_points)
	state.emit_event(MatchEvent.create(DELIVERED, {
		"port_name": village.port_name, "count": count,
		"points": count * state.balance.theft_points,
	}), [trainer.owner_id])
