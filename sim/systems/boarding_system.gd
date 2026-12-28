class_name BoardingSystem
extends GameSystem
## Un pirate envoyé à l'abordage canonne sa cible tant qu'elle est trop solide,
## puis l'accoste. Au bout d'un temps de contact ininterrompu, l'hôte tire au sort : la cible est
## prise, ou l'équipage est repoussé. Un baleinier de tout camp envoie plutôt ses baleinières, et
## reste à distance.

const BOARD: StringName = &"board"
const CAPTURED: StringName = &"ship_captured"
## Des baleinières ont manqué leur abordage : l'une d'elles a chaviré.
const REPELLED: StringName = &"boats_repelled"
## La chance n'a pas suffi : la cible n'est pas prise. `chance` n'y est que pour celui qui aborde.
const FAILED: StringName = &"boarding_failed"

## Part de la portée d'abordage où le pirate cesse de se rapprocher.
const CONTACT_RATIO: float = 0.6


static func board_order(ship_ids: Array[int], target_id: int) -> Order:
	return Order.create(BOARD, ship_ids, Vector2.ZERO, target_id)


static func is_boardable(balance: Balance, target: Ship) -> bool:
	return target.last_stand <= 0.0 and (
		target.hull < balance.max_hull_of(target) * balance.boarding_hull_ratio
	)


## Un joueur ne tire plus sur un navire qu'il est en train de capturer : un de
## ses autres navires pourrait le couler.
static func is_spared_by(state: Match, player_id: int, target: Ship) -> bool:
	if not is_boardable(state.balance, target):
		return false
	for ship: Ship in state.ships.values():
		if ship.owner_id == player_id and ship.boarding_target_id == target.id:
			return true
	return false


## Vrai si ce navire peut aborder : tout navire pirate ou muni d'une lettre de marque, ou un
## baleinier qui a une baleinière prête. Le client s'en sert aussi.
static func can_board(balance: Balance, ship: Ship, faction: int) -> bool:
	return not ship.is_fishing_boat() and (
		not Faction.is_merchant(faction) or has_letter_of_marque(balance, ship.owner_id)
		or sends_boats(balance, ship)
	)


static func has_letter_of_marque(balance: Balance, player_id: int) -> bool:
	return balance.skill_bonus(player_id, &"letter_of_marque") > 0


static func sends_boats(balance: Balance, ship: Ship) -> bool:
	return ship.ready_boats(balance) > 0 and ship.flensing == null


## Une bordée part de ce côté : elle a une petite chance de chavirer une baleinière qui vient
## de là.
static func repel_boats(state: Match, shooter: Ship, to_larboard: bool) -> void:
	for ship: Ship in state.ships.values():
		if ship.boats_target_id != shooter.id:
			continue
		var place: Vector2 = ship.position.lerp(shooter.position, ship.boats_share)
		if (
			place.distance_to(shooter.position) <= state.balance.gun_reach_of(shooter)
			and state.balance.flank_covers(shooter, ship.position, to_larboard)
			and state.dice.randf() < state.balance.boat_hit_chance
		):
			_lose_boat(state, ship, shooter)


## L'abordage échoue, et une baleinière chavire.
static func _lose_boat(state: Match, ship: Ship, target: Ship) -> void:
	var place: Vector2 = ship.position.lerp(target.position, minf(ship.boats_share, 0.8))
	ship.boats_adrift.append(state.balance.whaleboat_recovery_time)
	ship.cancel_orders()
	ship.has_destination = false
	state.emit_event(MatchEvent.create(REPELLED, {
		"ship_id": ship.id, "owner_id": ship.owner_id, "target_owner_id": target.owner_id,
		"position": place,
	}), FogOfWar.witnesses(state, [place, ship.position], [ship.owner_id]))


func order_types() -> Array[StringName]:
	return [BOARD]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	var faction: int = state.players[player_id].faction
	if not order.ship_ids.any(func(id: int) -> bool:
		return can_board(state.balance, state.ships[id], faction)
	):
		return _why_not(state, order)
	if not state.ships.has(order.target_id):
		return "Cible introuvable"
	if state.ships[order.target_id].owner_id == player_id:
		return "Ce navire est à vous"
	if state.ships[order.target_id].is_fishing_boat():
		return "Une barque de pêche ne s'aborde pas : coulez-la"
	return RescueSystem.combat_rejection(state, order)


func _why_not(state: Match, order: Order) -> String:
	if order.ship_ids.all(func(id: int) -> bool: return state.ships[id].is_fishing_boat()):
		return "Une barque de pêche ne peut pas aborder"
	for ship_id: int in order.ship_ids:
		if state.ships[ship_id].ship_class == ShipClass.WHALER:
			return (
				"Finissez de dépecer votre baleine, ou larguez-la"
				if state.ships[ship_id].flensing != null
				else "Il faut une baleinière en état pour aborder"
			)
	return "Seuls les pirates, les corsaires et les baleiniers peuvent aborder"


## Les navires du groupe qui ne peuvent pas aborder gardent leur ordre en cours.
func apply_order(state: Match, player_id: int, order: Order) -> void:
	var faction: int = state.players[player_id].faction
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		# Répéter l'ordre ne fait pas perdre le temps de contact.
		if ship.is_out_of_combat() or ship.boarding_target_id == order.target_id:
			continue
		if not can_board(state.balance, ship, faction):
			continue
		ship.cancel_orders()
		ship.boarding_target_id = order.target_id


func tick(state: Match, delta: float) -> void:
	for ship: Ship in state.ships.values():
		ship.boarding_progress = 0.0
		ship.boarding_wait = maxf(ship.boarding_wait - delta, 0.0)
	for ship: Ship in state.ships.values():
		if ship.boarding_target_id != 0:
			_work_boarding(state, ship, delta)


func _work_boarding(state: Match, ship: Ship, delta: float) -> void:
	var balance: Balance = state.balance
	var target: Ship = state.ships.get(ship.boarding_target_id)
	if target == null or target.owner_id == ship.owner_id or target.is_out_of_combat():
		ship.cancel_orders()
		return
	if not can_board(balance, ship, state.faction_of(ship.owner_id)):
		ship.cancel_orders()
		return
	if not FogOfWar.sees_ship(state, ship.owner_id, target):
		# Il va jusqu'au dernier endroit où il a vu sa cible.
		ship.boarding_target_id = 0
		ship.boarding_elapsed = 0.0
		ship.recall_boats()
		return
	ship.has_destination = true
	# Repoussé, il se tient à distance de tir jusqu'au prochain essai.
	if not is_boardable(balance, target) or ship.boarding_wait > 0.0:
		ship.boarding_elapsed = 0.0
		ship.recall_boats()
		ship.destination = AttackSystem.fighting_destination(balance, ship, target)
		return
	ship.destination = target.position
	var distance: float = ship.position.distance_to(target.position)
	if sends_boats(balance, ship):
		_work_boats(state, ship, target, distance, delta)
		return
	if distance > balance.boarding_range:
		ship.boarding_elapsed = 0.0
		return
	if distance <= balance.boarding_range * CONTACT_RATIO:
		ship.has_destination = false
	ship.boarding_elapsed += delta * (1.0 - ship.shaken)
	var progress: float = ship.boarding_elapsed / balance.boarding_time_of(ship)
	target.boarding_progress = clampf(progress, target.boarding_progress, 1.0)
	# La marge absorbe les arrondis du compte.
	if progress > 0.999:
		_try_capture(state, ship, target)


## Elles rament jusqu'à la cible, puis la tiennent le temps d'un abordage.
func _work_boats(
	state: Match, ship: Ship, target: Ship, distance: float, delta: float
) -> void:
	var balance: Balance = state.balance
	ship.has_destination = distance > balance.boat_boarding_halt
	if ship.boats_out == 0:
		if distance > balance.boat_boarding_range:
			return
		ship.boats_out = ship.ready_boats(balance)
		ship.boats_target_id = target.id
		ship.boarding_elapsed = 0.0
	if distance > balance.boat_boarding_reach:
		_lose_boat(state, ship, target)
		return
	ship.boarding_elapsed += delta * (1.0 - ship.shaken)
	ship.boats_share = minf(ship.boarding_elapsed / balance.whaleboat_time, 1.0)
	var contact: float = ship.boarding_elapsed - balance.whaleboat_time
	if contact <= 0.0:
		return
	var progress: float = contact / balance.boarding_time_of(ship)
	target.boarding_progress = clampf(progress, target.boarding_progress, 1.0)
	if progress > 0.999:
		_try_capture(state, ship, target)


## La capture dépend de l'expérience des deux équipages. Repoussé, un équipage garde son ordre et
## recommence après une attente.
func _try_capture(state: Match, ship: Ship, target: Ship) -> void:
	var chance: float = state.balance.boarding_chance(ship, state.faction_of(ship.owner_id), target)
	if state.dice.randf() < chance:
		_capture(state, ship, target)
		return
	ship.boarding_wait = state.balance.boarding_retry_time
	ship.boarding_elapsed = 0.0
	ship.recall_boats()
	target.boarding_progress = 0.0
	var event: Dictionary = {
		"owner_id": ship.owner_id, "target_owner_id": target.owner_id, "position": target.position,
	}
	state.emit_event(MatchEvent.create(FAILED, event), FogOfWar.witnesses(
		state, [target.position, ship.position], [target.owner_id]
	).filter(func(player_id: int) -> bool: return player_id != ship.owner_id))
	if state.players.has(ship.owner_id):
		event = event.duplicate()
		event["chance"] = chance
		state.emit_event(MatchEvent.create(FAILED, event), [ship.owner_id])


func _capture(state: Match, ship: Ship, target: Ship) -> void:
	var points: int = (
		state.balance.boarding_points + state.balance.skill_bonus(ship.owner_id, &"points")
		+ state.balance.skill_bonus(ship.owner_id, &"boarding_points")
	)
	if target.has_cargo:
		points += target.used_holds(state.balance) * (
			state.balance.stolen_cargo_points
			+ state.balance.skill_bonus(ship.owner_id, &"stolen_cargo_points")
		)
		points += target.hold.count(Goods.INDIGO) * state.balance.stolen_indigo_points
	if target.is_rescue:
		points = 0
	ship.gain_experience(state.balance)
	if not target.is_rescue:
		Barracks.reward_boarding(state, ship.owner_id)
	ship.crew_rest = 0
	target.crew_rest = 0
	target.flensing = null
	SmugglerSystem.stash(state, ship.owner_id, target.hold)
	target.cargo = Goods.NONE
	target.boarding_progress = 0.0
	TreasureFleetSystem.lose(state, target)
	target.is_trader = false
	target.is_company = false
	target.is_smuggler = false
	target.is_treasure = false
	target.escorted_id = 0
	ConvoySystem.lose(state, target, ship.owner_id)
	target.cancel_orders()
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
		# Son nouveau propriétaire n'apprend rien de l'ancien : ni réglage, ni attente.
		target.fire_stance = FireStance.FREE
		target.boarding_wait = 0.0
	else:
		# Sabordé : SinkingSystem le retire à la fin de ce pas.
		target.hull = 0.0
