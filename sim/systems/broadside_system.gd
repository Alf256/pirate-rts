class_name BroadsideSystem
extends GameSystem
## Bordées des navires. Chaque flanc recharge, puis tire selon l'attitude de tir du navire, sur
## la cible que son joueur a désignée ou, à défaut, sur la plus proche de ce côté. Chaque canon a sa chance de
## toucher : l'hôte tire au sort. SinkingSystem retire ensuite les navires détruits.

## Envoyé à ceux qui voient le tireur : son flanc, jamais sa cible.
const FIRED: StringName = &"broadside_fired"
## Envoyé à ceux qui voient la cible : où tombe chaque boulet, et 1 dans `hits` s'il touche. `from`, l'origine du tir, n'y
## est que pour ceux qui voient aussi le tireur.
const LANDED: StringName = &"broadside_landed"

## Absorbe les arrondis du compte à rebours.
const RELOAD_MARGIN: float = 0.001
## Un boulet manqué tombe tout autour de la cible, plus loin que la proue du plus long
## navire. Toujours derrière elle, il dirait d'où il vient.
const MISS_MIN: float = 7.0
const MISS_MAX: float = 11.0


func tick(state: Match, delta: float) -> void:
	for ship: Ship in state.ships.values():
		ship.larboard_reload = maxf(ship.larboard_reload - delta, 0.0)
		ship.starboard_reload = maxf(ship.starboard_reload - delta, 0.0)
		ship.shaken = maxf(ship.shaken - delta * state.balance.crew_recovery, 0.0)
		var stance: int = FireStance.of(state, ship)
		var may_fire: bool = stance == FireStance.FREE or (
			stance == FireStance.ON_COMMAND and ship.is_fire_ordered
		)
		# Un ordre sans cible ne part pas plus tard.
		ship.is_fire_ordered = false
		if ship.is_armed():
			ship.is_dry_told = false
		# Sans rien pour tirer, il ne cherche une cible que pour prévenir une fois.
		if not may_fire or ship.guns.is_empty() or ship.is_dry_told:
			continue
		for to_larboard: bool in [true, false]:
			var target: Ship = _ready_target(state, ship, to_larboard)
			if target != null and not ship.is_armed():
				MagazineSystem.warn(state, ship)
			elif target != null:
				_fire(state, ship, target, to_larboard)


## Vrai si un ordre de tir ferait partir au moins un flanc.
static func can_fire(state: Match, ship: Ship) -> bool:
	return ship.is_armed() and (
		_ready_target(state, ship, true) != null or _ready_target(state, ship, false) != null
	)


## Vrai si une cible est à portée d'un flanc, chargé ou non.
static func has_target(state: Match, ship: Ship) -> bool:
	return ship.is_armed() and not ship.is_out_of_combat() and (
		_target(state, ship, true) != null or _target(state, ship, false) != null
	)


## Ce que ce flanc peut toucher maintenant, ou null.
static func _ready_target(state: Match, ship: Ship, to_larboard: bool) -> Ship:
	var reload: float = ship.larboard_reload if to_larboard else ship.starboard_reload
	if ship.is_out_of_combat() or reload > RELOAD_MARGIN:
		return null
	return _target(state, ship, to_larboard)


## La cible désignée si ce flanc la porte, sinon la plus proche.
static func _target(state: Match, ship: Ship, to_larboard: bool) -> Ship:
	var wanted: Ship = state.ships.get(maxi(ship.attack_target_id, ship.boarding_target_id))
	if wanted != null and _bears_on(state, ship, wanted, to_larboard):
		return wanted
	var nearest: Ship = null
	var nearest_distance: float = INF
	for other: Ship in state.ships.values():
		var distance: float = ship.position.distance_to(other.position)
		if (
			distance < nearest_distance and _bears_on(state, ship, other, to_larboard)
			and not _is_spared(state, ship, other)
		):
			nearest = other
			nearest_distance = distance
	return nearest


## Un navire sans personne pour le commander attend d'être attaqué par un navire neutre. Les
## autres n'épargnent que le galion que leur joueur doit protéger.
static func _is_spared(state: Match, ship: Ship, other: Ship) -> bool:
	if ship.is_trader or Neutral.is_neutral(ship.owner_id):
		return ConvoySystem.is_spared(state, ship.owner_id, ship, other)
	return ConvoySystem.is_protege(state, ship.owner_id, other)


static func _bears_on(state: Match, ship: Ship, other: Ship, to_larboard: bool) -> bool:
	return (
		other.owner_id != ship.owner_id
		and ship.position.distance_to(other.position) <= state.balance.gun_reach_of(ship)
		and ship.is_larboard_of(other.position) == to_larboard
		and can_be_hit(state, ship.owner_id, other)
		and FogOfWar.sees_ship(state, ship.owner_id, other)
	)


func _fire(state: Match, ship: Ship, target: Ship, to_larboard: bool) -> void:
	var balance: Balance = state.balance
	if to_larboard:
		ship.larboard_reload = balance.gun_reload_time_of(ship)
	else:
		ship.starboard_reload = balance.gun_reload_time_of(ship)
	BoardingSystem.repel_boats(state, ship, to_larboard)
	ConvoySystem.provoke(state, target, ship.owner_id)
	var distance: float = ship.position.distance_to(target.position)
	var broadside: Dictionary[int, int] = balance.broadside_of(ship)
	var places: PackedVector2Array = []
	var hits: PackedByteArray = []
	for gun: int in broadside:
		if distance > balance.gun_reach(ship, gun):
			continue
		var chance: float = balance.hit_chance(ship, gun, distance)
		for _ball: int in broadside[gun]:
			if not ship.is_armed():
				break
			var damage: float = balance.ball_damage(ship, gun, ship.loaded_ammo(), distance)
			ship.add_shots(ship.loaded_ammo(), -1)
			ship.powder -= 1
			var is_hit: bool = state.dice.randf() < chance
			hits.append(int(is_hit))
			if is_hit:
				target.take_shot(balance, damage, ship.id)
				target.shaken = minf(
					target.shaken + balance.gun_shock.get(gun, 0.0), balance.max_shaken
				)
				places.append(target.position)
			else:
				places.append(target.position + Vector2.from_angle(
					state.dice.randf() * TAU
				) * state.dice.randf_range(MISS_MIN, MISS_MAX))
	state.emit_event(MatchEvent.create(FIRED, {
		"ship_id": ship.id, "from": ship.position,
		"flank": ship.larboard() if to_larboard else -ship.larboard(),
	}), FogOfWar.witnesses(state, [ship.position], [ship.owner_id]))
	_land(state, ship, target, places, hits)


func _land(
	state: Match, ship: Ship, target: Ship, places: PackedVector2Array, hits: PackedByteArray
) -> void:
	var landed: Dictionary = {
		"target_id": target.id, "position": target.position, "places": places, "hits": hits,
	}
	var witnesses: Array[int] = FogOfWar.witnesses(state, [target.position], [target.owner_id])
	var both: Array[int] = witnesses.filter(
		func(player_id: int) -> bool: return FogOfWar.sees_ship(state, player_id, ship)
	)
	state.emit_event(MatchEvent.create(LANDED, landed), witnesses.filter(
		func(player_id: int) -> bool: return player_id not in both
	))
	landed = landed.duplicate()
	landed["from"] = ship.position
	state.emit_event(MatchEvent.create(LANDED, landed), both)


## Vrai si un tir de ce joueur touche ce navire. Un navire qu'il capture est épargné.
static func can_be_hit(state: Match, shooter_owner_id: int, target: Ship) -> bool:
	if target.owner_id == shooter_owner_id or target.is_out_of_combat() or target.hull <= 0.0:
		return false
	return not BoardingSystem.is_spared_by(state, shooter_owner_id, target)
