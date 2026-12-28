class_name TrenchSystem
extends GameSystem
## Des soldats creusent une tranchée sur place, coup de pelle après coup de pelle. Dit aussi
## combien le sol cache chaque unité, dans une tranchée comme dans un trou de boulet.

const DIG: StringName = &"dig_trench"

const MARGIN: float = 0.001
## Le couvert se mesure au milieu de l'unité et de part et d'autre, dans le sens le plus creux :
## des soldats s'alignent le long d'une tranchée.
const SPREAD: float = 0.8
## Part de chaque demi-tranchée que reprend la jonction.
const OVERLAP: float = 0.6
const AXES: Array[Vector2] = [
	Vector2.RIGHT, Vector2.DOWN, Vector2(0.707, 0.707), Vector2(0.707, -0.707),
]


## `target` : le point auquel ils font face, ou zéro pour l'ennemi en vue le plus proche.
static func dig_order(soldiers_id: int, target: Vector2 = Vector2.ZERO) -> Order:
	return Order.create(DIG, [], target, soldiers_id)


func order_types() -> Array[StringName]:
	return [DIG]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var unit: Soldiers = state.soldiers.get(order.target_id)
	if unit == null or unit.owner_id != player_id:
		return "Ces soldats ne sont pas à vous"
	if unit.is_aboard():
		return "Ces soldats sont en mer : débarquez-les d'abord"
	if not SoldiersWeapon.can_fight(unit.weapon):
		return "Un dresseur de ouistitis ne creuse pas"
	if unit.is_hand_to_hand:
		return "Ils se battent au corps à corps"
	if not GroundSystem.can_dig(state, unit.position):
		return "On ne creuse ni sur la plage, ni près d'un bâtiment ou d'une route"
	return ""


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var unit: Soldiers = state.soldiers[order.target_id]
	unit.stop()
	unit.dig_time = state.balance.trench_time
	var target: Vector2 = order.target
	if target == Vector2.ZERO:
		var nearest: float = INF
		for foe: LandCombatSystem.Foe in LandCombatSystem.foes_of(state, player_id):
			if foe.position.distance_to(unit.position) < nearest:
				nearest = foe.position.distance_to(unit.position)
				target = foe.position
	var way: Vector2 = unit.position.direction_to(target)
	unit.dig_way = Vector2.RIGHT if target == Vector2.ZERO or way == Vector2.ZERO else way


func tick(state: Match, delta: float) -> void:
	for unit: Soldiers in state.soldiers.values():
		if unit.is_aboard():
			unit.dig_time = 0.0
			unit.cover = 0.0
			continue
		if unit.is_digging():
			var before: float = unit.dig_time
			unit.dig_time = maxf(before - delta, 0.0)
			if ceili(before - MARGIN) > ceili(unit.dig_time - MARGIN):
				GroundSystem.dig(state, unit.position, unit.dig_way, state.balance.trench_stroke)
				_join(state, unit)
		unit.cover = _cover_at(state, unit.position)


## Creuse entre cette tranchée et celles que creusent ses voisins. Une seule des deux unités s'en
## charge.
static func _join(state: Match, unit: Soldiers) -> void:
	for other: Soldiers in state.soldiers.values():
		if other.owner_id != unit.owner_id or other.id <= unit.id or not other.is_digging():
			continue
		var from: Vector2 = Vector2.INF
		var to: Vector2 = Vector2.INF
		for end: Vector2 in _ends(state, unit):
			for other_end: Vector2 in _ends(state, other):
				if from == Vector2.INF or end.distance_to(other_end) < from.distance_to(to):
					from = end
					to = other_end
		var way: Vector2 = (unit.dig_way + other.dig_way).normalized()
		if from.distance_to(to) <= state.balance.trench_link and (
			GroundSystem.can_dig(state, (from + to) / 2.0)
		):
			# Elle mord dans les deux, pour qu'aucune butte ne reste entre elles.
			from = from.lerp(unit.position, OVERLAP)
			to = to.lerp(other.position, OVERLAP)
			GroundSystem.dig_line(state, from, to, way, state.balance.trench_stroke)


static func _ends(state: Match, unit: Soldiers) -> Array[Vector2]:
	var side: Vector2 = unit.dig_way.orthogonal() * state.balance.trench_length / 2.0
	return [unit.position - side, unit.position + side]


static func _cover_at(state: Match, place: Vector2) -> float:
	if state.ground.size() == 0:
		return 0.0
	var beside: float = INF
	for axis: Vector2 in AXES:
		beside = minf(beside, state.ground.rise_at(place + axis * SPREAD) + state.ground.rise_at(place - axis * SPREAD))
	return clampf(-(state.ground.rise_at(place) + beside) / 3.0 / state.balance.full_cover_depth, 0.0, 1.0)
