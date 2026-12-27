class_name CollisionSystem
extends GameSystem
## Deux navires ne se traversent pas. Quand leurs coques se touchent, elles se
## repoussent et glissent l'une le long de l'autre, sans dégâts.

## Vitesse de côté qui aide deux navires face à face à se croiser.
const SLIP_SPEED: float = 4.0


func tick(state: Match, delta: float) -> void:
	var ships: Array[Ship] = state.ships.values()
	for index: int in ships.size():
		for other_index: int in range(index + 1, ships.size()):
			_part(state, ships[index], ships[other_index], delta)


## Vrai si les coques de ces deux navires se touchent.
static func are_touching(balance: Balance, ship: Ship, other: Ship) -> bool:
	return _gap(balance, ship, other).length() < contact_of(balance, ship, other)


## Écart entre deux quilles quand les coques se touchent.
static func contact_of(balance: Balance, ship: Ship, other: Ship) -> float:
	return (balance.beam_of(ship) + balance.beam_of(other)) / 2.0


func _part(state: Match, ship: Ship, other: Ship, delta: float) -> void:
	var balance: Balance = state.balance
	if ship.launching != null or other.launching != null:
		return
	var reach: float = (balance.length_of(ship) + balance.length_of(other)) / 2.0
	if ship.position.distance_to(other.position) >= reach:
		return
	var gap: Vector2 = _gap(balance, ship, other)
	var overlap: float = contact_of(balance, ship, other) - gap.length()
	if overlap <= 0.0:
		return
	var ship_slip: Vector2 = _side_away_from(ship, other.position)
	var other_slip: Vector2 = _side_away_from(other, ship.position)
	# L'un derrière l'autre, ils partiraient du même côté.
	if ship_slip.dot(other_slip) > 0.5:
		other_slip = -other_slip
	var away: Vector2 = -gap.normalized() if gap.length() > 0.01 else ship_slip
	var slip: float = SLIP_SPEED * delta
	_push(state, ship, away * overlap / 2.0 + ship_slip * slip)
	_push(state, other, -away * overlap / 2.0 + other_slip * slip)


## Un navire ne peut pas être poussé à terre : l'autre s'écarte alors seul.
func _push(state: Match, ship: Ship, shift: Vector2) -> void:
	var place: Vector2 = ship.position + shift
	if state.navigation.is_navigable(place):
		ship.position = place


## Flanc opposé à ce point ; tribord s'il est droit devant ou derrière.
func _side_away_from(ship: Ship, point: Vector2) -> Vector2:
	var larboard: Vector2 = ship.larboard()
	return larboard if larboard.dot(point - ship.position) < -0.01 else -larboard


## Du navire vers l'autre, entre les points les plus proches de leurs quilles.
static func _gap(balance: Balance, ship: Ship, other: Ship) -> Vector2:
	var keel: Vector2 = _half_keel(balance, ship)
	var other_keel: Vector2 = _half_keel(balance, other)
	var closest: PackedVector2Array = Geometry2D.get_closest_points_between_segments(
		ship.position - keel, ship.position + keel,
		other.position - other_keel, other.position + other_keel
	)
	return closest[1] - closest[0]


static func _half_keel(balance: Balance, ship: Ship) -> Vector2:
	return ship.forward() * (balance.length_of(ship) - balance.beam_of(ship)) / 2.0
