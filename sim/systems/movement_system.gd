class_name MovementSystem
extends GameSystem
## Un navire avance toujours dans l'axe de sa coque et tourne à vitesse limitée.

const MOVE: StringName = &"move"

## Part de la vitesse gardée dans un virage serré. Le cercle de virage reste
## ainsi plus petit que le rayon d'arrivée : un navire ne tourne pas sans fin
## autour de sa destination.
const MIN_TURNING_SPEED: float = 0.1


static func move_order(ship_ids: Array[int], target: Vector2) -> Order:
	return Order.create(MOVE, ship_ids, target)


func order_types() -> Array[StringName]:
	return [MOVE]


func rejection_for(_state: Match, _player_id: int, order: Order) -> String:
	return "Aucun navire sélectionné" if order.ship_ids.is_empty() else ""


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		ship.attack_target_id = 0
		ship.has_destination = true
		ship.destination = order.target


func tick(state: Match, delta: float) -> void:
	for ship: Ship in state.ships.values():
		if ship.has_destination:
			_sail(state.balance, ship, delta)


func _sail(balance: Balance, ship: Ship, delta: float) -> void:
	var to_target: Vector2 = ship.destination - ship.position
	if to_target.length() <= balance.ship_arrival_radius:
		ship.has_destination = false
		return
	ship.heading = rotate_toward(ship.heading, to_target.angle(), balance.ship_turn_rate * delta)
	var alignment: float = ship.forward().dot(to_target.normalized())
	var speed: float = balance.ship_speed * maxf(alignment, MIN_TURNING_SPEED)
	ship.position += ship.forward() * minf(speed * delta, to_target.length())
