class_name AttackSystem
extends GameSystem
## Un navire qui attaque poursuit sa cible, puis tourne autour d'elle, ou navigue
## bord à bord si elle avance, pour garder un flanc de son côté. Il ne fait que
## choisir une destination : le déplacement et le tir restent à leurs systèmes.

const ATTACK: StringName = &"attack"

## Distance du point visé pendant le tour de la cible. Il reste devant le
## navire, pour que celui-ci n'arrive jamais et ne s'arrête pas.
const LEAD: float = 20.0
## Écart maximal avec le cercle. Au-delà, la cible sortirait de l'angle de tir.
const MAX_CORRECTION: float = 0.6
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
	return RescueSystem.combat_rejection(state, order)


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		if ship.is_protected:
			continue
		ship.cancel_orders()
		ship.attack_target_id = order.target_id


func tick(state: Match, _delta: float) -> void:
	for ship: Ship in state.ships.values():
		if ship.attack_target_id == 0:
			continue
		var target: Ship = state.ships.get(ship.attack_target_id)
		if target == null or target.owner_id == ship.owner_id:
			ship.attack_target_id = 0
			ship.has_destination = false
			continue
		if not FogOfWar.sees_ship(state, ship.owner_id, target):
			# Il va jusqu'au dernier endroit où il a vu sa cible.
			ship.attack_target_id = 0
			continue
		ship.has_destination = true
		ship.destination = fighting_destination(state.balance, ship, target)


## Où aller pour avoir la cible sur un flanc.
static func fighting_destination(balance: Balance, ship: Ship, target: Ship) -> Vector2:
	var to_target: Vector2 = target.position - ship.position
	var distance: float = to_target.length()
	if distance > balance.broadside_range:
		return target.position
	if target.has_destination:
		var side: Vector2 = target.larboard()
		if side.dot(to_target) > 0.0:
			side = -side
		return target.position + side * balance.attack_distance + target.forward() * ABEAM_LEAD
	# Navires superposés : n'importe quelle direction les sépare.
	var direction: Vector2 = to_target / distance if distance > 0.01 else ship.forward()
	var tangent: Vector2 = direction.orthogonal()
	if tangent.dot(ship.forward()) < 0.0:
		tangent = -tangent
	var correction: float = clampf(
		distance / balance.attack_distance - 1.0, -MAX_CORRECTION, MAX_CORRECTION
	)
	return ship.position + (tangent + direction * correction).normalized() * LEAD
