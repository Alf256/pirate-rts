class_name LandCombatSystem
extends GameSystem
## Les soldats à terre et à l'arrêt attaquent seuls l'ennemi à portée de leur arme. Le joueur
## choisit une cible, une position ou la retraite : en marche, ils ne tirent pas.
## Une charrette touchée court s'abriter. Une unité se reconstitue près
## d'un port, contre de la nourriture.
## SinkingSystem retire ensuite les navires détruits.

const ATTACK: StringName = &"attack_with_soldiers"
const REFILL: StringName = &"refill_soldiers"
const FIRED: StringName = &"soldiers_fired"
## Une unité entière est tombée.
const LOST: StringName = &"land_unit_lost"
## Envoyé au seul joueur attaqué.
const ALERT: StringName = &"under_attack"

## `THEFT` ne sert qu'à prévenir un port volé : voir `MarmosetSystem`.
enum Kind { SOLDIERS, SHIP, BUILDING, PORT, CART, MARMOSET, THEFT }

## Autour du point visé, là où l'on cherche l'ennemi désigné : il a pu bouger.
const PICK_REACH: float = 8.0
## Une cible qui a bougé d'autant change le chemin de ses poursuivants.
const CHASE_STEP: float = 4.0
## Absorbe les arrondis des comptes.
const MARGIN: float = 0.001


## Un ennemi que l'on peut viser. Un bâtiment porte l'identifiant de son port.
class Foe:
	extends RefCounted
	var kind: Kind
	var id: int
	var owner_id: int
	var position: Vector2

	static func create(p_kind: Kind, p_id: int, p_owner_id: int, p_position: Vector2) -> Foe:
		var foe := Foe.new()
		foe.kind = p_kind
		foe.id = p_id
		foe.owner_id = p_owner_id
		foe.position = p_position
		return foe


## `place` : là où se trouve l'ennemi visé.
static func attack_order(soldiers_id: int, place: Vector2) -> Order:
	return Order.create(ATTACK, [], place, soldiers_id)


static func refill_order(soldiers_id: int) -> Order:
	return Order.create(REFILL, [], Vector2.ZERO, soldiers_id)


func order_types() -> Array[StringName]:
	return [ATTACK, REFILL]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	state.land.set_obstacles(LandNavigation.obstacles_of(state))
	var soldiers: Soldiers = state.soldiers.get(order.target_id)
	if soldiers == null or soldiers.owner_id != player_id:
		return "Ces soldats ne sont pas à vous"
	if soldiers.is_aboard():
		return "Ces soldats sont en mer : débarquez-les d'abord"
	if order.type == REFILL:
		return _refill_rejection(state, soldiers)
	if not SoldiersWeapon.can_fight(soldiers.weapon):
		return "Un dresseur ne se bat pas : envoyez ses ouistitis voler un port"
	var foe: Foe = _foe_near(state, player_id, order.target)
	if foe == null:
		return "Aucun ennemi ici"
	if _can_hit(state, soldiers, foe):
		return ""
	var place: Vector2 = _place_to_hit(state, soldiers, foe)
	if place == LandNavigation.NOWHERE:
		return (
			"Une arme de contact n'atteint pas un navire" if SoldiersWeapon.is_melee(soldiers.weapon)
			else "Ce navire est trop loin du rivage"
		)
	if SoldiersSystem.route_to(state, soldiers, place).is_empty():
		return "Aucun chemin à pied jusqu'à cet ennemi"
	return ""


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var soldiers: Soldiers = state.soldiers[order.target_id]
	soldiers.stop()
	if order.type == ATTACK:
		var foe: Foe = _foe_near(state, player_id, order.target)
		soldiers.target_id = foe.id
		soldiers.target_position = foe.position
		return
	soldiers.is_refilling = true
	if _barracks_near(state, soldiers) == null:
		SoldiersSystem.send(
			state, soldiers, SoldiersSystem.exit_of(state, _barracks_for(state, soldiers))
		)


func tick(state: Match, delta: float) -> void:
	if state.soldiers.is_empty():
		return
	state.land.set_obstacles(LandNavigation.obstacles_of(state))
	# Tous tirent en même temps : deux unités peuvent tomber sous la même salve.
	var shooters: Array[Soldiers] = []
	var foes: Array[Foe] = []
	var powers: Array[float] = []
	for soldiers: Soldiers in state.soldiers.values():
		soldiers.reload = maxf(soldiers.reload - delta, 0.0)
		if soldiers.is_aboard():
			continue
		_refill(state, soldiers, delta)
		var attacker: Foe = _attacker_on(state, soldiers)
		var was_shooting: bool = not soldiers.is_hand_to_hand
		soldiers.is_hand_to_hand = attacker != null
		if attacker != null and was_shooting:
			soldiers.reload = minf(soldiers.reload, state.balance.guard_time)
		if attacker != null:
			soldiers.dig_time = 0.0
			if soldiers.target_id != 0:
				soldiers.halt()
		var foe: Foe = attacker if attacker != null else _follow_target(state, soldiers)
		if soldiers.has_destination or soldiers.is_digging() or soldiers.reload > MARGIN or (
			not SoldiersWeapon.can_fight(soldiers.weapon)
		):
			continue
		if foe == null:
			foe = _nearest_foe(state, soldiers)
		if foe != null:
			shooters.append(soldiers)
			foes.append(foe)
			powers.append(state.balance.soldiers_strength(soldiers))
	var counts: Dictionary[int, int] = {}
	for index: int in shooters.size():
		_fire(state, shooters[index], foes[index], powers[index], counts)
	_remove_lost(state, counts)


## L'ennemi à l'arme blanche qui force ces tireurs à se battre au contact, ou null. Un ordre de
## marche leur laisse battre en retraite.
static func _attacker_on(state: Match, soldiers: Soldiers) -> Foe:
	if SoldiersWeapon.is_melee(soldiers.weapon) or not SoldiersWeapon.can_fight(soldiers.weapon) or (
		soldiers.has_destination and soldiers.target_id == 0
	):
		return null
	var nearest: Soldiers = null
	var reach: float = state.balance.soldiers_range * state.balance.hand_to_hand[&"range"]
	for unit: Soldiers in state.soldiers.values():
		if unit.owner_id == soldiers.owner_id or unit.is_aboard() or not (
			SoldiersWeapon.is_blade(unit.weapon)
			or unit.weapon in [SoldiersWeapon.PIKE, SoldiersWeapon.WAR_CLUB]
		):
			continue
		var distance: float = unit.position.distance_to(soldiers.position)
		if distance <= reach and LineOfFire.is_clear(state, soldiers.position, unit.position):
			nearest = unit
			reach = distance
	if nearest == null or not FogOfWar.sees(state, soldiers.owner_id, nearest.position):
		return null
	return Foe.create(Kind.SOLDIERS, nearest.id, nearest.owner_id, nearest.position)


## Ennemis que ce joueur voit et peut viser : soldats à terre, ouistitis, charrettes sur les
## routes et navires.
static func foes_of(state: Match, player_id: int) -> Array[Foe]:
	var found: Array[Foe] = []
	for unit: Soldiers in state.soldiers.values():
		if unit.owner_id != player_id and not unit.is_aboard():
			found.append(Foe.create(Kind.SOLDIERS, unit.id, unit.owner_id, unit.position))
	for cart: Cart in state.carts():
		if cart.owner_id != player_id and cart.is_outside() and not cart.is_fleeing():
			found.append(Foe.create(Kind.CART, cart.id, cart.owner_id, cart.position))
	for marmoset: Marmoset in state.marmosets.values():
		if marmoset.owner_id != player_id and not marmoset.is_scared:
			found.append(
				Foe.create(Kind.MARMOSET, marmoset.id, marmoset.owner_id, marmoset.position)
			)
	for ship: Ship in state.ships.values():
		if (
			ship.owner_id != player_id and not ship.is_out_of_combat() and ship.hull > 0.0
			and ship.last_stand <= 0.0
			and not BoardingSystem.is_spared_by(state, player_id, ship)
		):
			found.append(Foe.create(Kind.SHIP, ship.id, ship.owner_id, ship.position))
	return found.filter(
		func(foe: Foe) -> bool: return FogOfWar.sees(state, player_id, foe.position)
	)


## Un bâtiment se touche dès son mur, sinon une lame ne l'atteindrait pas.
static func _reach(state: Match, soldiers: Soldiers, foe: Foe) -> float:
	var reach: float = state.balance.soldiers_range_of(soldiers)
	if foe.kind == Kind.BUILDING and SoldiersWeapon.is_melee(soldiers.weapon):
		reach += state.ports[foe.id].radius_at(state.balance, foe.position)
	return reach


static func _can_hit(state: Match, soldiers: Soldiers, foe: Foe) -> bool:
	return (
		soldiers.position.distance_to(foe.position) <= _reach(state, soldiers, foe)
		and LineOfFire.is_clear(state, soldiers.position, foe.position)
	)


func _foe_near(state: Match, player_id: int, place: Vector2) -> Foe:
	var nearest: Foe = _building_at(state, player_id, place)
	if nearest != null:
		return nearest
	for foe: Foe in foes_of(state, player_id):
		var distance: float = foe.position.distance_to(place)
		if distance <= PICK_REACH and (
			nearest == null or distance < nearest.position.distance_to(place)
		):
			nearest = foe
	return nearest


## Bâtiment ennemi posé à cette place, ou null. Tous les connaissent. Des soldats n'y
## tirent que sur ordre : un port pris debout vaut mieux que des ruines.
func _building_at(state: Match, player_id: int, place: Vector2) -> Foe:
	for port: Port in state.ports.values():
		var index: int = -1 if port.owner_id == player_id else port.building_at(place)
		if index >= 0:
			return Foe.create(
				Kind.BUILDING, port.id, port.owner_id, port.building_places[index]
			)
	return null


## Le plus proche à portée. Des soldats passent avant le reste : eux répondent.
func _nearest_foe(state: Match, soldiers: Soldiers) -> Foe:
	var in_range: Array[Foe] = foes_of(state, soldiers.owner_id).filter(
		func(foe: Foe) -> bool:
			return soldiers.position.distance_to(foe.position) <= _reach(state, soldiers, foe) and not (
				foe.kind == Kind.SHIP
				and ConvoySystem.is_spared(state, soldiers.owner_id, null, state.ships[foe.id])
			)
	)
	in_range.sort_custom(func(a: Foe, b: Foe) -> bool:
		if (a.kind == Kind.SOLDIERS) != (b.kind == Kind.SOLDIERS):
			return a.kind == Kind.SOLDIERS
		return (
			a.position.distance_squared_to(soldiers.position)
			< b.position.distance_squared_to(soldiers.position)
		)
	)
	for foe: Foe in in_range:
		if _can_hit(state, soldiers, foe):
			return foe
	return null


## S'approche de la cible choisie et s'arrête dès que le tir passe. Renvoie cette
## cible si on peut tirer, sinon null.
func _follow_target(state: Match, soldiers: Soldiers) -> Foe:
	if soldiers.target_id == 0:
		return null
	var foe: Foe = null
	if state.ports.has(soldiers.target_id):
		foe = _building_at(state, soldiers.owner_id, soldiers.target_position)
	else:
		for other: Foe in foes_of(state, soldiers.owner_id):
			if other.id == soldiers.target_id:
				foe = other
	if foe == null:
		soldiers.stop()
		return null
	soldiers.target_position = foe.position
	if _can_hit(state, soldiers, foe):
		soldiers.halt()
		return foe
	var place: Vector2 = _place_to_hit(state, soldiers, foe)
	if place == LandNavigation.NOWHERE:
		soldiers.stop()
	elif soldiers.has_destination:
		if soldiers.destination.distance_to(place) > CHASE_STEP:
			SoldiersSystem.send(state, soldiers, place)
	elif soldiers.position.distance_to(place) < 1.0:
		# Arrivés au plus près sans pouvoir tirer.
		soldiers.stop()
	else:
		SoldiersSystem.send(state, soldiers, place)
		if not soldiers.has_destination:
			soldiers.stop()
	return null


## Un navire se vise depuis le rivage, mais pas avec une lame.
func _place_to_hit(state: Match, soldiers: Soldiers, foe: Foe) -> Vector2:
	var reach: float = SoldiersSystem.AIM_REACH
	if foe.kind == Kind.SHIP:
		if SoldiersWeapon.is_melee(soldiers.weapon):
			return LandNavigation.NOWHERE
		reach = state.balance.soldiers_range_of(soldiers)
	return state.land.nearest_walkable(foe.position, reach)


## `counts` retient l'effectif d'avant la salve de ceux qui sont touchés.
func _fire(
	state: Match, soldiers: Soldiers, foe: Foe, power: float, counts: Dictionary[int, int]
) -> void:
	var is_hand_to_hand: bool = soldiers.is_hand_to_hand
	soldiers.reload = state.balance.soldiers_reload_time_of(soldiers)
	state.emit_event(MatchEvent.create(FIRED, {
		"soldiers_id": soldiers.id,
		"from": soldiers.position,
		"to": foe.position,
		"at_ship": foe.kind == Kind.SHIP,
		"weapon": soldiers.weapon,
		"is_hand_to_hand": is_hand_to_hand,
	}), FogOfWar.witnesses(state, [soldiers.position, foe.position], [soldiers.owner_id]))
	_alert(state, foe)
	var hits: float = power * state.balance.soldiers_hit_share * (
		state.balance.weapon_factor(soldiers, &"hit")
	)
	if soldiers.weapon == SoldiersWeapon.CANNON and not is_hand_to_hand and (
		foe.kind in [Kind.SOLDIERS, Kind.CART]
	):
		GroundSystem.strike(state, soldiers.position, foe.position, state.balance.cannon_scatter)
	match foe.kind:
		Kind.SOLDIERS:
			var unit: Soldiers = state.soldiers[foe.id]
			counts.get_or_add(unit.id, unit.count)
			if is_hand_to_hand:
				hits = power * state.balance.soldiers_hit_share * _hand_to_hand_hit(state.balance, soldiers)
			else:
				hits *= _advantage(state.balance, soldiers, unit) * _through_cover(state.balance, soldiers, unit)
			soldiers.gain_experience(state.balance, _wound(state, unit, hits))
		Kind.MARMOSET:
			MarmosetSystem.scare(state, state.marmosets[foe.id])
		Kind.CART:
			state.cart(foe.id).flee(state.balance.cart_shelter_time)
		Kind.SHIP:
			var ship: Ship = state.ships[foe.id]
			var was_afloat: bool = ship.hull > 0.0
			ConvoySystem.provoke(state, ship, soldiers.owner_id)
			ship.take_shot(power * state.balance.soldiers_ship_damage * (
				state.balance.weapon_factor(soldiers, &"ship")
			), 0)
			if was_afloat and ship.hull <= 0.0:
				soldiers.gain_experience(state.balance, state.balance.soldiers_wreck_experience)
		Kind.BUILDING:
			var port: Port = state.ports[foe.id]
			if soldiers.weapon == SoldiersWeapon.POWDER_BARREL:
				PowderBarrelSystem.place(state, soldiers, port.id, foe.position)
				soldiers.reload = state.balance.barrel_reload_time
				return
			var was_standing: bool = port.building_at(foe.position) >= 0
			BuildingRepairSystem.damage(
				state, port, foe.position, power * state.balance.soldiers_building_damage * (
					state.balance.weapon_factor(soldiers, &"building")
				)
			)
			if was_standing and port.building_at(foe.position) < 0:
				soldiers.gain_experience(state.balance, state.balance.soldiers_wreck_experience)


## Un trou arrête une partie des balles et des boulets ; ni les grenades, ni une lame.
static func _through_cover(balance: Balance, soldiers: Soldiers, foe: Soldiers) -> float:
	if soldiers.weapon == SoldiersWeapon.GRENADES or SoldiersWeapon.is_melee(soldiers.weapon):
		return 1.0
	return lerpf(1.0, balance.cover_hit, foe.cover)


static func _hand_to_hand_hit(balance: Balance, soldiers: Soldiers) -> float:
	if soldiers.weapon == SoldiersWeapon.CANNON:
		return balance.hand_to_hand_gunners
	return balance.hand_to_hand[&"hit"]


## Ce que change l'arme d'en face, ou sa distance.
static func _advantage(balance: Balance, soldiers: Soldiers, foe: Soldiers) -> float:
	var factor: float = 1.0
	if SoldiersWeapon.is_blade(foe.weapon):
		factor *= balance.weapon_factor(soldiers, &"blade")
	if soldiers.position.distance_to(foe.position) <= balance.cannon_close_range:
		factor *= balance.weapon_factor(soldiers, &"close")
	return factor


## Un boulet qui tombe près d'un ouistiti le fait fuir.
static func scare_by_cannon(state: Match, marmoset: Marmoset) -> void:
	_alert(
		state, Foe.create(Kind.MARMOSET, marmoset.id, marmoset.owner_id, marmoset.position)
	)
	MarmosetSystem.scare(state, marmoset)


## Un boulet touche des soldats à terre, et creuse le sol.
static func hit_by_cannon(state: Match, from: Vector2, unit: Soldiers, hits: float) -> void:
	GroundSystem.strike(state, from, unit.position, state.balance.cannon_scatter)
	hit_from_afar(state, unit, hits)


## Un boulet ou la balle d'une guérite touche des soldats à terre. Un creux en arrête une partie.
static func hit_from_afar(state: Match, unit: Soldiers, hits: float) -> void:
	hits *= lerpf(1.0, state.balance.cover_hit, unit.cover)
	var count: int = unit.count
	_alert(state, Foe.create(Kind.SOLDIERS, unit.id, unit.owner_id, unit.position))
	_wound(state, unit, hits)
	if unit.count == 0:
		_announce_loss(state, unit, count)
		state.soldiers.erase(unit.id)


## Renvoie combien sont tombés.
static func _wound(state: Match, unit: Soldiers, hits: float) -> int:
	var before: int = unit.count
	unit.wounds += hits * state.balance.weapon_factor(unit, &"wounds") * _shelter(state, unit)
	var fallen: int = floori(unit.wounds + MARGIN)
	unit.wounds -= fallen
	unit.count = maxi(unit.count - fallen, 0)
	return before - unit.count


## Part des coups qui passent : moins pour des soldats près d'un de leurs Forts, avec les
## casemates.
static func _shelter(state: Match, unit: Soldiers) -> float:
	for port: Port in state.ports_of(unit.owner_id):
		var fort: int = port.buildings.find(Building.FORT)
		if fort >= 0 and (
			unit.position.distance_to(port.building_places[fort]) <= state.balance.casemates_range
		):
			return state.balance.skill_factor(unit.owner_id, &"fort_wounds")
	return 1.0


func _remove_lost(state: Match, counts: Dictionary[int, int]) -> void:
	# Annoncés avant d'être retirés : ils comptent encore comme témoins.
	var lost: Array[Soldiers] = state.soldiers.values().filter(
		func(unit: Soldiers) -> bool: return unit.count <= 0
	)
	for unit: Soldiers in lost:
		_announce_loss(state, unit, counts[unit.id])
	for unit: Soldiers in lost:
		state.soldiers.erase(unit.id)


## `count` : ils étaient encore autant avant ce coup.
static func _announce_loss(state: Match, unit: Soldiers, count: int) -> void:
	state.emit_event(MatchEvent.create(LOST, {
		"owner_id": unit.owner_id,
		"faction": unit.faction,
		"position": unit.position,
		"count": count,
		"weapon": unit.weapon,
	}), FogOfWar.witnesses(state, [unit.position], [unit.owner_id]))


## Une fois par attaque : la suivante s'annonce plus tard, ou ailleurs. L'attaqué
## apprend où il est touché, pas d'où l'on tire.
static func _alert(state: Match, foe: Foe) -> void:
	if Neutral.is_neutral(foe.owner_id):
		return
	var player: Player = state.players[foe.owner_id]
	if (
		state.time - player.alert_time < state.balance.alert_delay
		and player.alert_position.distance_to(foe.position) < state.balance.alert_distance
	):
		return
	player.alert_time = state.time
	player.alert_position = foe.position
	state.emit_event(MatchEvent.create(ALERT, {
		"kind": foe.kind, "position": foe.position,
	}), [foe.owner_id])


func _refill_rejection(state: Match, soldiers: Soldiers) -> String:
	if soldiers.count >= state.balance.unit_size_of(soldiers):
		return "Unité au complet"
	var port: Port = _barracks_for(state, soldiers)
	if port == null:
		return "Aucun de vos lieux de recrutement n'est accessible à pied"
	if soldiers.refill_time_left <= 0.0 and soldiers.paid_refills == 0:
		return Cost.refusal(state.balance, port, state.balance.soldiers_refill_cost)
	return ""


## Un soldat arrive à la fois, payé d'avance. Le combat interrompt l'arrivée.
func _refill(state: Match, soldiers: Soldiers, delta: float) -> void:
	if not soldiers.is_refilling or soldiers.has_destination or soldiers.reload > MARGIN:
		return
	var port: Port = _barracks_near(state, soldiers)
	if port == null or soldiers.count >= state.balance.unit_size_of(soldiers):
		soldiers.is_refilling = false
		return
	if soldiers.refill_time_left <= 0.0:
		if soldiers.paid_refills == 0:
			_pay_refills(state, soldiers, port)
		if soldiers.paid_refills == 0:
			soldiers.is_refilling = false
			return
		soldiers.paid_refills -= 1
		soldiers.refill_time_left = Barracks.refill_time(state.balance, port)
	soldiers.refill_time_left -= delta
	if soldiers.refill_time_left <= MARGIN:
		soldiers.refill_time_left = 0.0
		soldiers.count += 1
		soldiers.is_refilling = soldiers.count < state.balance.unit_size_of(soldiers)


## Un seul soldat, ou plusieurs quand l'or de l'hôtel des monnaies paie pour eux.
func _pay_refills(state: Match, soldiers: Soldiers, port: Port) -> void:
	var balance: Balance = state.balance
	var times: int = Cost.times_at_once(
		balance, port, balance.soldiers_refill_cost, balance.unit_size_of(soldiers) - soldiers.count
	)
	Cost.pay(balance, port, Cost.repeated(balance.soldiers_refill_cost, times))
	soldiers.paid_refills = times


## Port dont la caserne est à portée, ou null.
func _barracks_near(state: Match, soldiers: Soldiers) -> Port:
	return Barracks.port_near(state.balance, soldiers, state.ports_of(soldiers.owner_id))


## Port dont la caserne complète cette unité et reçoit son prix : à portée, sinon la plus
## proche où l'on va à pied, ou null.
func _barracks_for(state: Match, soldiers: Soldiers) -> Port:
	var near: Port = _barracks_near(state, soldiers)
	if near != null:
		return near
	var ports: Array[Port] = state.ports_of(soldiers.owner_id).filter(
		func(port: Port) -> bool: return Barracks.is_in(state.balance, port)
	)
	ports.sort_custom(func(a: Port, b: Port) -> bool:
		return (
			Barracks.place_of(state.balance, a).distance_squared_to(soldiers.position)
			< Barracks.place_of(state.balance, b).distance_squared_to(soldiers.position)
		)
	)
	for port: Port in ports:
		var place: Vector2 = SoldiersSystem.exit_of(state, port)
		if place != LandNavigation.NOWHERE and (
			not SoldiersSystem.route_to(state, soldiers, place).is_empty()
		):
			return port
	return null
