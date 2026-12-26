class_name BoardingSystem
extends GameSystem
## Un pirate envoyé à l'abordage canonne sa cible tant qu'elle est trop solide,
## puis l'accoste et la capture après un temps de contact ininterrompu.

const BOARD: StringName = &"board"
const CAPTURED: StringName = &"ship_captured"

## Part de la portée d'abordage où le pirate cesse de se rapprocher.
const CONTACT_RATIO: float = 0.6


static func board_order(ship_ids: Array[int], target_id: int) -> Order:
	return Order.create(BOARD, ship_ids, Vector2.ZERO, target_id)


static func is_boardable(balance: Balance, target: Ship) -> bool:
	return target.hull < balance.max_hull_of(target) * balance.boarding_hull_ratio


## Un joueur ne tire plus sur un navire qu'il est en train de capturer : un de
## ses autres navires pourrait le couler.
static func is_spared_by(state: Match, player_id: int, target: Ship) -> bool:
	if not is_boardable(state.balance, target):
		return false
	for ship: Ship in state.ships.values():
		if ship.owner_id == player_id and ship.boarding_target_id == target.id:
			return true
	return false


func order_types() -> Array[StringName]:
	return [BOARD]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if Faction.is_merchant(state.players[player_id].faction):
		return "Seuls les pirates peuvent aborder"
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	if not state.ships.has(order.target_id):
		return "Cible introuvable"
	if state.ships[order.target_id].owner_id == player_id:
		return "Ce navire est à vous"
	return RescueSystem.combat_rejection(state, order)


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		# Répéter l'ordre ne fait pas perdre le temps de contact.
		if ship.is_out_of_combat() or ship.boarding_target_id == order.target_id:
			continue
		ship.cancel_orders()
		ship.boarding_target_id = order.target_id


func tick(state: Match, delta: float) -> void:
	for ship: Ship in state.ships.values():
		ship.boarding_progress = 0.0
	for ship: Ship in state.ships.values():
		if ship.boarding_target_id != 0:
			_work_boarding(state, ship, delta)


func _work_boarding(state: Match, ship: Ship, delta: float) -> void:
	var balance: Balance = state.balance
	var target: Ship = state.ships.get(ship.boarding_target_id)
	if target == null or target.owner_id == ship.owner_id or target.is_out_of_combat():
		ship.cancel_orders()
		return
	if not FogOfWar.sees_ship(state, ship.owner_id, target):
		# Il va jusqu'au dernier endroit où il a vu sa cible.
		ship.boarding_target_id = 0
		ship.boarding_elapsed = 0.0
		return
	ship.has_destination = true
	if not is_boardable(balance, target):
		ship.boarding_elapsed = 0.0
		ship.destination = AttackSystem.fighting_destination(balance, ship, target)
		return
	ship.destination = target.position
	var distance: float = ship.position.distance_to(target.position)
	if distance > balance.boarding_range:
		ship.boarding_elapsed = 0.0
		return
	if distance <= balance.boarding_range * CONTACT_RATIO:
		ship.has_destination = false
	ship.boarding_elapsed += delta
	var progress: float = ship.boarding_elapsed / UniqueBuilding.boarding_time(balance, ship)
	target.boarding_progress = clampf(progress, target.boarding_progress, 1.0)
	# La marge absorbe les arrondis du compte.
	if progress > 0.999:
		_capture(state, ship, target)


func _capture(state: Match, ship: Ship, target: Ship) -> void:
	var points: int = (
		state.balance.boarding_points + state.balance.skill_bonus(ship.owner_id, &"points")
	)
	if target.has_cargo:
		points += state.balance.stolen_cargo_points * target.hold.size()
	if target.is_rescue:
		points = 0
	ship.gain_experience(state.balance)
	if not target.is_rescue:
		Barracks.reward_boarding(state, ship.owner_id)
	ship.crew_rest = 0
	target.crew_rest = 0
	target.flensing = null
	target.cargo = Goods.NONE
	target.boarding_progress = 0.0
	target.is_trader = false
	ConvoySystem.lose(state, target, ship.owner_id)
	target.cancel_orders()
	target.stop_charging()
	ship.cancel_orders()
	state.emit_event(MatchEvent.create(CAPTURED, {
		"ship_id": target.id,
		"former_owner_id": target.owner_id,
		"owner_id": ship.owner_id,
		"points": points,
		"is_flagship": target.is_flagship,
		"position": target.position,
	}), FogOfWar.witnesses(state, [target.position], [ship.owner_id, target.owner_id]))
	# Les points d'abord : ils peuvent ouvrir un palier, donc une place.
	state.add_score(ship.owner_id, points)
	if target.is_flagship:
		# Il ne change pas de camp.
		FlagshipSystem.become_raft(state, target)
	elif state.has_fleet_room(ship.owner_id):
		target.owner_id = ship.owner_id
	else:
		# Sabordé : SinkingSystem le retire à la fin de ce pas.
		target.hull = 0.0
