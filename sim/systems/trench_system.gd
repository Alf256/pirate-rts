class_name TrenchSystem
extends GameSystem
## Des soldats creusent une tranchée sur place, coup de pelle après coup de pelle. Dit aussi
## combien le sol cache chaque unité, dans une tranchée comme dans un trou de boulet.

const DIG: StringName = &"dig_trench"

const MARGIN: float = 0.001
## Le couvert se mesure au milieu de l'unité, puis de chaque côté à cette distance.
const SPREAD: float = 0.5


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
		unit.cover = _cover_at(state, unit.position)


static func _cover_at(state: Match, place: Vector2) -> float:
	if state.ground.size() == 0:
		return 0.0
	var depth: float = -state.ground.rise_at(place)
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		depth -= state.ground.rise_at(place + side * SPREAD)
	return clampf(depth / 5.0 / state.balance.full_cover_depth, 0.0, 1.0)
