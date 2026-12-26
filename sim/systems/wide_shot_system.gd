class_name WideShotSystem
extends GameSystem
## Tir large : un flanc entier tire d'un coup et touche aussitôt tous les ennemis
## proches, sur 180°, ou 90° au milieu du flanc pour un baleinier. Le joueur le déclenche ; un navire que personne ne pilote
## s'en sert seul pour se défendre. SinkingSystem retire ensuite les navires détruits.

const WIDE_SHOT: StringName = &"wide_shot"
const FIRED: StringName = &"wide_shot_fired"
const HIT: StringName = &"wide_shot_hit"

## Absorbe les arrondis du compte à rebours.
const RELOAD_MARGIN: float = 0.001


## Chaque navire tire du côté où se trouve ce point.
static func wide_shot_order(ship_ids: Array[int], target: Vector2) -> Order:
	return Order.create(WIDE_SHOT, ship_ids, target)


func order_types() -> Array[StringName]:
	return [WIDE_SHOT]


func rejection_for(state: Match, _player_id: int, order: Order) -> String:
	var refusal: String = RescueSystem.firing_rejection(state, order)
	if not refusal.is_empty():
		return refusal
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		if not ship.is_out_of_combat() and _is_ready(ship, ship.is_larboard_of(order.target)):
			return ""
	return "Tir large en recharge de ce côté"


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		var to_larboard: bool = ship.is_larboard_of(order.target)
		if not ship.is_out_of_combat() and _is_ready(ship, to_larboard):
			_fire(state, ship, to_larboard)


func tick(state: Match, delta: float) -> void:
	for ship: Ship in state.ships.values():
		ship.larboard_reload = maxf(ship.larboard_reload - delta, 0.0)
		ship.starboard_reload = maxf(ship.starboard_reload - delta, 0.0)
		if ship.is_out_of_combat() or not _defends_itself(state, ship):
			continue
		for to_larboard: bool in [true, false]:
			if _is_ready(ship, to_larboard) and not _foes(state, ship, to_larboard).is_empty():
				_fire(state, ship, to_larboard, true)


## Envoyé au combat, ou sans ordre récent. Juste après un ordre, le joueur est aux
## commandes : le navire lui laisse choisir le moment du tir.
func _defends_itself(state: Match, ship: Ship) -> bool:
	if ship.attack_target_id != 0 or ship.boarding_target_id != 0:
		return true
	return state.time - ship.last_order_time >= state.balance.self_defence_delay


func _is_ready(ship: Ship, to_larboard: bool) -> bool:
	return (ship.larboard_reload if to_larboard else ship.starboard_reload) <= RELOAD_MARGIN


## Un tir que le joueur n'a pas demandé (`is_alone`) épargne les navires sans joueur en paix.
func _fire(state: Match, ship: Ship, to_larboard: bool, is_alone: bool = false) -> void:
	if to_larboard:
		ship.larboard_reload = state.balance.wide_shot_reload_time_of(ship)
	else:
		ship.starboard_reload = state.balance.wide_shot_reload_time_of(ship)
	state.emit_event(MatchEvent.create(FIRED, {
		"ship_id": ship.id,
		"from": ship.position,
		"flank": ship.larboard() if to_larboard else -ship.larboard(),
		"range": state.balance.wide_shot_range,
		"arc": state.balance.wide_shot_arc_of(ship),
	}), FogOfWar.witnesses(state, [ship.position], [ship.owner_id]))
	# Seul un tir que le joueur a choisi vise les baleinières.
	if not is_alone:
		BoardingSystem.repel_boats(state, ship, to_larboard)
	var damage: float = state.balance.wide_shot_damage * state.balance.factor_of(ship, &"shot_damage")
	for target: Ship in (_foes if is_alone else _targets).call(state, ship, to_larboard):
		target.take_shot(state.balance, damage, ship.id)
		ConvoySystem.provoke(state, target, ship.owner_id)
		state.emit_event(MatchEvent.create(HIT, {
			"ship_id": ship.id,
			"target_id": target.id,
			"position": target.position,
		}), FogOfWar.witnesses(state, [target.position], [target.owner_id]))


func _targets(state: Match, ship: Ship, to_larboard: bool) -> Array[Ship]:
	var found: Array[Ship] = []
	for other: Ship in state.ships.values():
		if ship.position.distance_to(other.position) > state.balance.wide_shot_range:
			continue
		if ship.is_larboard_of(other.position) != to_larboard:
			continue
		if not is_in_arc(state.balance, ship, other.position):
			continue
		if can_be_hit(state, ship.owner_id, other):
			found.append(other)
	return found


func _foes(state: Match, ship: Ship, to_larboard: bool) -> Array[Ship]:
	return _targets(state, ship, to_larboard).filter(func(other: Ship) -> bool:
		return not ConvoySystem.is_spared(state, ship.owner_id, ship, other)
	)


## Vrai si ce point est dans l'arc de l'un des deux flancs de ce navire.
static func is_in_arc(balance: Balance, ship: Ship, point: Vector2) -> bool:
	var arc: float = balance.wide_shot_arc_of(ship)
	if arc >= PI or point == ship.position:
		return true
	var flank: Vector2 = ship.larboard() if ship.is_larboard_of(point) else -ship.larboard()
	return absf(flank.angle_to(point - ship.position)) <= arc / 2.0


## Vrai si un tir de ce joueur touche ce navire. Un navire qu'il capture est épargné.
static func can_be_hit(state: Match, shooter_owner_id: int, target: Ship) -> bool:
	if target.owner_id == shooter_owner_id or target.is_out_of_combat():
		return false
	return not BoardingSystem.is_spared_by(state, shooter_owner_id, target)
