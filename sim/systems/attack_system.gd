class_name AttackSystem
extends GameSystem
## Un navire qui attaque poursuit sa cible, puis se tient bord à bord avec elle, d'un
## seul côté : en tourner autour l'exposerait à ses deux flancs. Il ne fait que
## choisir une destination : le déplacement et le tir restent à leurs systèmes.

const ATTACK: StringName = &"attack"

## Avance visée sur une cible en route, pour ne pas se laisser distancer.
const ABEAM_LEAD: float = 8.0


static func attack_order(ship_ids: Array[int], target_id: int) -> Order:
	return Order.create(ATTACK, ship_ids, Vector2.ZERO, target_id)


func order_types() -> Array[StringName]:
	return [ATTACK]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	if not state.ships.has(order.target_id):
		return "Cible introuvable"
	if state.ships[order.target_id].owner_id == player_id:
		return "Ce navire est à vous"
	var ships: Array[Ship] = []
	for ship_id: int in order.ship_ids:
		ships.append(state.ships[ship_id])
	var refusal: String = unarmed_refusal(ships)
	if not refusal.is_empty():
		return refusal
	return RescueSystem.combat_rejection(state, order)


## Raison pour laquelle aucun de ces navires n'a de quoi tirer, ou vide.
static func unarmed_refusal(ships: Array[Ship]) -> String:
	if ships.any(func(ship: Ship) -> bool: return ship.is_armed()):
		return ""
	if ships.size() > 1:
		return "Aucun de ces navires n'a de quoi tirer"
	if ships[0].gun_count() == 0:
		return "Sans canon, impossible d'attaquer"
	return "Plus de boulets à bord" if ships[0].shot_count() == 0 else "Plus de poudre à bord"


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		if ship.is_out_of_combat() or not ship.is_armed():
			continue
		ship.cancel_orders()
		ship.attack_target_id = order.target_id


func tick(state: Match, _delta: float) -> void:
	for ship: Ship in state.ships.values():
		if ship.attack_target_id == 0:
			continue
		var target: Ship = state.ships.get(ship.attack_target_id)
		if target == null or target.owner_id == ship.owner_id or target.is_out_of_combat():
			ship.attack_target_id = 0
			ship.has_destination = false
			continue
		if not FogOfWar.sees_ship(state, ship.owner_id, target):
			# Il va jusqu'au dernier endroit où il a vu sa cible.
			ship.attack_target_id = 0
			continue
		ship.has_destination = true
		ship.destination = fighting_destination(state.balance, ship, target)


## Où aller pour tenir la cible à bonne distance de ses canons, sans changer de côté.
static func fighting_destination(balance: Balance, ship: Ship, target: Ship) -> Vector2:
	if ship.position.distance_to(target.position) > balance.gun_reach_of(ship):
		return target.position
	var side: Vector2 = target.larboard()
	if not target.is_larboard_of(ship.position):
		side = -side
	var place: Vector2 = target.position + side * balance.attack_distance_of(ship)
	return place + target.forward() * ABEAM_LEAD if target.has_destination else place
