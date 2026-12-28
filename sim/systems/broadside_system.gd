class_name BroadsideSystem
extends GameSystem
## Bordées des navires. Chaque flanc recharge, puis tire dans son arc selon l'attitude de tir du navire, sur
## la cible que son joueur a désignée ou, à défaut, sur la plus proche de ce côté. Chaque canon a sa chance de
## toucher : l'hôte tire au sort. Sans navire à viser, il tire sur une baleine, moins facile à toucher. SinkingSystem retire ensuite les navires détruits.

## Envoyé à ceux qui voient le tireur : son flanc et le nombre de coups, jamais sa cible.
const FIRED: StringName = &"broadside_fired"
## Envoyé à ceux qui voient la cible : où tombe chaque boulet, et 1 dans `hits` s'il touche. `from` et
## `ship_id`, l'origine du tir, et `chained`, 1 pour un boulet chaîné, n'y sont que pour ceux
## qui voient aussi le tireur.
const LANDED: StringName = &"broadside_landed"

## Absorbe les arrondis du compte à rebours.
const RELOAD_MARGIN: float = 0.001
## Un boulet manqué tombe tout autour de la cible, plus loin que la proue du plus long
## navire. Toujours derrière elle, il dirait d'où il vient.
const MISS_MIN: float = 7.0
const MISS_MAX: float = 11.0


## Un boulet qui a touché : ses dégâts, et ce qu'il trouble l'équipage d'un navire.
class Hit:
	extends RefCounted
	var damage: float
	var shock: float
	var is_chained: bool


func tick(state: Match, delta: float) -> void:
	for ship: Ship in state.ships.values():
		ship.larboard_reload = maxf(ship.larboard_reload - delta, 0.0)
		ship.starboard_reload = maxf(ship.starboard_reload - delta, 0.0)
		ship.rigging_time_left = maxf(ship.rigging_time_left - delta, 0.0)
		ship.quiet_time += delta
		ship.calm_time += delta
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
			var whale: Whale = _ready_whale(state, ship, to_larboard) if target == null else null
			if not ship.is_armed():
				if target != null or whale != null:
					MagazineSystem.warn(state, ship)
			elif target != null:
				_fire(state, ship, target, to_larboard)
			elif whale != null:
				_fire_on_whale(state, ship, whale, to_larboard)


## Vrai si un ordre de tir ferait partir au moins un flanc.
static func can_fire(state: Match, ship: Ship) -> bool:
	return ship.is_armed() and [true, false].any(func(side: bool) -> bool:
		return _ready_target(state, ship, side) != null or _ready_whale(state, ship, side) != null
	)


## Vrai si une cible est à portée d'un flanc, chargé ou non.
static func has_target(state: Match, ship: Ship) -> bool:
	return ship.is_armed() and not ship.is_out_of_combat() and [true, false].any(func(side: bool) -> bool:
		return _target(state, ship, side) != null or _whale_target(state, ship, side) != null
	)


## Ce que ce flanc peut toucher maintenant, ou null.
static func _ready_target(state: Match, ship: Ship, to_larboard: bool) -> Ship:
	return _target(state, ship, to_larboard) if _is_ready(ship, to_larboard) else null


static func _ready_whale(state: Match, ship: Ship, to_larboard: bool) -> Whale:
	return _whale_target(state, ship, to_larboard) if _is_ready(ship, to_larboard) else null


static func _is_ready(ship: Ship, to_larboard: bool) -> bool:
	var reload: float = ship.larboard_reload if to_larboard else ship.starboard_reload
	return not ship.is_out_of_combat() and reload <= RELOAD_MARGIN


## La baleine désignée si ce flanc la porte, sinon la plus proche. Celles que traque un
## baleinier de son joueur sont épargnées, sauf ordre contraire.
static func _whale_target(state: Match, ship: Ship, to_larboard: bool) -> Whale:
	var player: Player = state.players.get(ship.owner_id)
	if player == null or player.is_absent or ship.ship_class == ShipClass.WHALER:
		return null
	var wanted: Whale = state.whales.get(ship.attack_target_id)
	if wanted != null and _bears_on_whale(state, ship, wanted, to_larboard):
		return wanted
	var nearest: Whale = null
	var nearest_distance: float = INF
	for whale: Whale in state.whales.values():
		var distance: float = ship.position.distance_to(whale.position)
		if (
			distance < nearest_distance and _bears_on_whale(state, ship, whale, to_larboard)
			and not _is_hunted_by(state, ship.owner_id, whale)
		):
			nearest = whale
			nearest_distance = distance
	return nearest


static func _is_hunted_by(state: Match, player_id: int, whale: Whale) -> bool:
	return state.ships.values().any(func(ship: Ship) -> bool:
		return ship.owner_id == player_id and ship.hunt_target_id == whale.id
	)


static func _bears_on_whale(
	state: Match, ship: Ship, whale: Whale, to_larboard: bool
) -> bool:
	return (
		ship.position.distance_to(whale.position) <= state.balance.gun_reach_of(ship)
		and state.balance.flank_covers(ship, whale.position, to_larboard)
		and FogOfWar.sees_whale_well(state, ship.owner_id, whale)
	)


## La cible désignée si ce flanc la porte, sinon la plus proche. Aucune si ce flanc porte la
## baleine désignée.
static func _target(state: Match, ship: Ship, to_larboard: bool) -> Ship:
	var whale: Whale = state.whales.get(ship.attack_target_id)
	if whale != null and _bears_on_whale(state, ship, whale, to_larboard):
		return null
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
		and state.balance.flank_covers(ship, other.position, to_larboard)
		and can_be_hit(state, ship.owner_id, other)
		and FogOfWar.sees_ship(state, ship.owner_id, other)
	)


func _fire(state: Match, ship: Ship, target: Ship, to_larboard: bool) -> void:
	var power: float = _discharge(state, ship, to_larboard)
	ConvoySystem.provoke(state, target, ship.owner_id)
	var landed: Dictionary = _landing(target.id, target.position)
	var landing: Array[Hit] = _roll(state, ship, landed, 1.0)
	_announce(state, ship, landed, to_larboard)
	for hit: Hit in landing:
		target.take_shot(hit.damage * power, ship.id)
		if hit.is_chained:
			_tear_rigging(state.balance, ship, target)
		target.shaken = minf(target.shaken + hit.shock, state.balance.max_shaken)
	_land(
		state, ship, landed, FogOfWar.witnesses(state, [target.position], [target.owner_id])
	)


## Seuls ceux qui voient la baleine voient tomber les boulets : ailleurs, ils trahiraient le
## baleinier caché qui la chasse.
func _fire_on_whale(state: Match, ship: Ship, whale: Whale, to_larboard: bool) -> void:
	var power: float = _discharge(state, ship, to_larboard)
	var landed: Dictionary = _landing(whale.id, whale.position)
	var damage: float = 0.0
	var landing: Array[Hit] = _roll(state, ship, landed, state.balance.whale_hit_share)
	_announce(state, ship, landed, to_larboard)
	for hit: Hit in landing:
		damage += hit.damage * power
	var witnesses: Array[int] = []
	for player_id: int in state.players:
		if FogOfWar.sees_whale_well(state, player_id, whale):
			witnesses.append(player_id)
	_land(state, ship, landed, witnesses)
	WhalingSystem.wound(state, whale, damage, ship.owner_id)


## Le flanc tire et recharge. Donne la force de cette bordée, plus grande pour la première d'un
## équipage qui l'a préparée.
func _discharge(state: Match, ship: Ship, to_larboard: bool) -> float:
	var reload: float = state.balance.gun_reload_time_of(ship) * BattleLine.reload_factor(state, ship)
	var wait: int = state.balance.skill_bonus(ship.owner_id, &"first_broadside")
	var is_first: bool = wait > 0 and ship.quiet_time >= wait
	ship.quiet_time = 0.0
	ship.calm_time = 0.0
	if to_larboard:
		ship.larboard_reload = reload
	else:
		ship.starboard_reload = reload
	BoardingSystem.repel_boats(state, ship, to_larboard)
	return state.balance.first_broadside_power if is_first else 1.0


## Le boulet chaîné d'un joueur qui a cette compétence ralentit un moment sa cible.
func _tear_rigging(balance: Balance, shooter: Ship, target: Ship) -> void:
	var loss: int = balance.skill_bonus(shooter.owner_id, &"rigging_shot")
	if loss > 0:
		target.rigging_loss = loss / 100.0
		target.rigging_time_left = balance.rigging_time


func _announce(state: Match, ship: Ship, landed: Dictionary, to_larboard: bool) -> void:
	state.emit_event(MatchEvent.create(FIRED, {
		"ship_id": ship.id, "from": ship.position,
		"flank": ship.larboard() if to_larboard else -ship.larboard(),
		"count": (landed["hits"] as PackedByteArray).size(),
	}), FogOfWar.witnesses(state, [ship.position], [ship.owner_id]))


static func _landing(target_id: int, place: Vector2) -> Dictionary:
	return {
		"target_id": target_id, "position": place,
		"places": PackedVector2Array(), "hits": PackedByteArray(),
	}


## Tire au sort chaque boulet, note dans `landed` où il tombe, et donne ceux qui touchent. `share` multiplie la chance de toucher.
func _roll(state: Match, ship: Ship, landed: Dictionary, share: float) -> Array[Hit]:
	var balance: Balance = state.balance
	var target: Vector2 = landed["position"]
	var distance: float = ship.position.distance_to(target)
	var broadside: Dictionary[int, int] = balance.broadside_of(ship)
	var places: PackedVector2Array = []
	var hits: PackedByteArray = []
	var chained: PackedByteArray = []
	var landing: Array[Hit] = []
	for gun: int in broadside:
		if distance > balance.gun_reach(ship, gun):
			continue
		var chance: float = balance.hit_chance(ship, gun, distance) * share
		for _ball: int in broadside[gun]:
			if not ship.is_armed():
				break
			var damage: float = balance.ball_damage(ship, gun, ship.loaded_ammo(), distance)
			var is_chained: bool = ship.loaded_ammo() == Ammo.CHAIN_SHOT
			chained.append(int(is_chained))
			ship.add_shots(ship.loaded_ammo(), -1)
			ship.powder -= 1
			var is_hit: bool = state.dice.randf() < chance
			hits.append(int(is_hit))
			if is_hit:
				var ball := Hit.new()
				ball.damage = damage
				ball.is_chained = is_chained
				ball.shock = balance.gun_shock.get(gun, 0.0)
				landing.append(ball)
				places.append(target)
			else:
				places.append(target + Vector2.from_angle(
					state.dice.randf() * TAU
				) * state.dice.randf_range(MISS_MIN, MISS_MAX))
	landed["places"] = places
	landed["hits"] = hits
	landed["chained"] = chained
	return landing


## `witnesses` : ceux qui voient la cible.
func _land(state: Match, ship: Ship, landed: Dictionary, witnesses: Array[int]) -> void:
	var both: Array[int] = witnesses.filter(
		func(player_id: int) -> bool: return FogOfWar.sees_ship(state, player_id, ship)
	)
	var blind: Dictionary = landed.duplicate()
	blind.erase("chained")
	state.emit_event(MatchEvent.create(LANDED, blind), witnesses.filter(
		func(player_id: int) -> bool: return player_id not in both
	))
	landed = landed.duplicate()
	landed["from"] = ship.position
	landed["ship_id"] = ship.id
	state.emit_event(MatchEvent.create(LANDED, landed), both)


## Vrai si un tir de ce joueur touche ce navire. Un navire qu'il capture est épargné.
static func can_be_hit(state: Match, shooter_owner_id: int, target: Ship) -> bool:
	if target.owner_id == shooter_owner_id or target.is_out_of_combat() or target.hull <= 0.0:
		return false
	if target.last_stand > 0.0:
		return false
	return not BoardingSystem.is_spared_by(state, shooter_owner_id, target)
