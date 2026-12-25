class_name LongShotSystem
extends GameSystem
## Tir long : le joueur charge, vise, puis tire. Plus la charge est longue, plus il
## porte loin. L'hôte mesure la charge lui-même : le client ne dit que « je
## charge » et « je tire vers ce point ». Un navire ne s'en sert jamais seul.

const CHARGE: StringName = &"charge_long_shot"
const FIRE: StringName = &"fire_long_shot"
const CANCEL: StringName = &"cancel_long_shot"
const FIRED: StringName = &"long_shot_fired"
## Les boulets ont touché un navire, ou sont tombés à l'eau.
const LANDED: StringName = &"long_shot_landed"

const RELOAD_MARGIN: float = 0.001


static func charge_order(ship_ids: Array[int]) -> Order:
	return Order.create(CHARGE, ship_ids)


## Le point donne la direction ; la charge seule donne la distance.
static func fire_order(ship_ids: Array[int], target: Vector2) -> Order:
	return Order.create(FIRE, ship_ids, target)


static func cancel_order(ship_ids: Array[int]) -> Order:
	return Order.create(CANCEL, ship_ids)


static func can_charge(ship: Ship) -> bool:
	return not ship.is_out_of_combat() and not ship.is_charging() and ship.long_reload <= RELOAD_MARGIN


static func range_for(balance: Balance, ship: Ship, charge: float) -> float:
	return lerpf(
		balance.long_shot_min_range,
		balance.long_shot_max_range_of(ship),
		clampf(charge / balance.long_shot_charge_time, 0.0, 1.0)
	)


func order_types() -> Array[StringName]:
	return [CHARGE, FIRE, CANCEL]


func rejection_for(state: Match, _player_id: int, order: Order) -> String:
	# Relâcher la touche ne se refuse jamais : sans charge, il ne se passe rien.
	if order.type != CHARGE:
		return ""
	var refusal: String = RescueSystem.firing_rejection(state, order)
	if not refusal.is_empty():
		return refusal
	for ship_id: int in order.ship_ids:
		if can_charge(state.ships[ship_id]) or state.ships[ship_id].is_charging():
			return ""
	return "Tir long en recharge"


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		match order.type:
			CHARGE:
				if can_charge(ship):
					ship.long_charge = 0.0
			FIRE:
				if ship.is_charging():
					_fire(state, ship, order.target)
			CANCEL:
				ship.stop_charging()


func tick(state: Match, delta: float) -> void:
	for ship: Ship in state.ships.values():
		ship.long_reload = maxf(ship.long_reload - delta, 0.0)
		if ship.is_charging():
			ship.long_charge = minf(
				ship.long_charge + delta, state.balance.long_shot_charge_time
			)
	for shot: LongShot in state.shots.values():
		_fly(state, shot, delta)


func _fire(state: Match, ship: Ship, target: Vector2) -> void:
	var shot := LongShot.new()
	shot.id = state.new_id()
	shot.ship_id = ship.id
	shot.owner_id = ship.owner_id
	shot.damage = state.balance.long_shot_damage * state.balance.factor_of(ship, &"shot_damage")
	shot.position = ship.position
	shot.direction = ship.position.direction_to(target)
	if shot.direction == Vector2.ZERO:
		shot.direction = ship.forward()
	shot.remaining = range_for(state.balance, ship, ship.long_charge)
	shot.speed = state.balance.long_shot_speed * state.balance.factor_of(ship, &"long_shot_speed")
	state.shots[shot.id] = shot
	ship.stop_charging()
	ship.long_reload = state.balance.long_shot_reload_time_of(ship)
	state.emit_event(MatchEvent.create(FIRED, {
		"ship_id": ship.id, "from": shot.position, "direction": shot.direction,
	}), FogOfWar.witnesses(state, [shot.position], [ship.owner_id]))


func _fly(state: Match, shot: LongShot, delta: float) -> void:
	var travel: float = minf(shot.speed * delta, shot.remaining)
	var target: Ship = _first_on_path(state, shot, travel)
	if target != null:
		target.take_shot(state.balance, shot.damage, shot.ship_id)
		_land(state, shot, target.position, target)
		return
	shot.position += shot.direction * travel
	shot.remaining -= travel
	if shot.remaining <= 0.0:
		_land(state, shot, shot.position, null)


func _first_on_path(state: Match, shot: LongShot, travel: float) -> Ship:
	var first: Ship = null
	var first_distance: float = INF
	for ship: Ship in state.ships.values():
		if ship.hull <= 0.0:
			continue
		var along: float = clampf((ship.position - shot.position).dot(shot.direction), 0.0, travel)
		var closest: Vector2 = shot.position + shot.direction * along
		if closest.distance_to(ship.position) > state.balance.long_shot_radius:
			continue
		if along < first_distance and WideShotSystem.can_be_hit(state, shot.owner_id, ship):
			first = ship
			first_distance = along
	return first


## Le tireur n'apprend un impact que s'il le voit : sinon un tir au hasard
## révélerait un navire caché.
func _land(state: Match, shot: LongShot, place: Vector2, target: Ship) -> void:
	state.shots.erase(shot.id)
	var involved: Array[int] = []
	if target != null:
		involved.append(target.owner_id)
	var audience: Array[int] = FogOfWar.witnesses(state, [place], involved)
	# Sans destinataire, `emit_event` préviendrait tout le monde.
	if not audience.is_empty():
		state.emit_event(MatchEvent.create(LANDED, {
			"position": place, "hit": target != null, "target_id": target.id if target != null else 0,
		}), audience)
