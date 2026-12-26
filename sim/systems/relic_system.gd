class_name RelicSystem
extends GameSystem
## Reliques : de temps en temps, une relique apparaît sur une île, connue du seul joueur qui a
## la compétence. Une de ses unités la ramasse en passant et la porte à une de ses missions,
## contre de l'or. Si l'unité tombe, la relique reste au sol ; en mer, elle est perdue.

## Envoyés à son propriétaire seul.
const APPEARED: StringName = &"relic_appeared"
const PICKED_UP: StringName = &"relic_picked_up"
const DROPPED: StringName = &"relic_dropped"
const LOST: StringName = &"relic_lost"
const DELIVERED: StringName = &"relic_delivered"

## Endroits essayés à chaque pas : une carte sans place libre n'arrête pas la partie.
const TRIES: int = 12
## Autour du point tiré, là où l'on cherche une place à pied.
const REACH: float = 6.0
## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


## Le temps ne court qu'une fois la compétence acquise, et tant qu'aucune relique n'attend.
func tick(state: Match, delta: float) -> void:
	for player: Player in state.players.values():
		if state.balance.skill_bonus(player.id, &"relics") == 0:
			player.relic_wait = state.balance.relic_first_delay
			continue
		var relic: Relic = state.relics.get(player.id)
		if relic == null:
			player.relic_wait = maxf(player.relic_wait - delta, 0.0)
			if player.relic_wait <= TIME_MARGIN:
				_hide(state, player)
		elif relic.carrier_id == 0:
			_pick_up(state, relic)
		else:
			_carry(state, relic)


## Loin des ports, à pied d'une plage où un navire peut débarquer des soldats.
func _hide(state: Match, player: Player) -> void:
	if state.map.islands.is_empty():
		return
	state.land.set_obstacles(LandNavigation.obstacles_of(state))
	for _try: int in TRIES:
		var area: Rect2 = (state.map.reliefs().pick_random() as Relief).area()
		var place: Vector2 = state.land.nearest_walkable(
			area.position + Vector2(randf(), randf()) * area.size, REACH
		)
		if place == LandNavigation.NOWHERE or not _is_good(state, player, place):
			continue
		var relic := Relic.new()
		relic.owner_id = player.id
		relic.position = place
		state.relics[player.id] = relic
		player.last_relic = place
		_tell(state, APPEARED, relic)
		return


func _is_good(state: Match, player: Player, place: Vector2) -> bool:
	if place.distance_to(player.last_relic) < state.balance.relic_gap:
		return false
	for port: Vector2 in state.map.all_ports():
		if place.distance_to(port) < state.balance.relic_gap:
			return false
	var beach: Vector2 = SoldiersSystem.landing_beach(state, place)
	return beach != LandNavigation.NOWHERE and not state.land.find_route(beach, place).is_empty()


func _pick_up(state: Match, relic: Relic) -> void:
	for unit: Soldiers in state.soldiers.values():
		if unit.owner_id == relic.owner_id and not unit.is_aboard() and (
			unit.position.distance_to(relic.position) <= state.balance.relic_range
		):
			relic.carrier_id = unit.id
			relic.position = unit.position
			_tell(state, PICKED_UP, relic)
			return


func _carry(state: Match, relic: Relic) -> void:
	var unit: Soldiers = state.soldiers.get(relic.carrier_id)
	if unit == null:
		_drop(state, relic)
		return
	relic.position = unit.position
	if unit.is_aboard():
		return
	for port: Port in state.ports_of(relic.owner_id):
		var mission: int = port.buildings.find(Building.MISSION)
		if mission >= 0 and unit.position.distance_to(port.building_places[mission]) <= (
			state.balance.building_radius + state.balance.relic_range
		):
			_deliver(state, relic, port)
			return


func _drop(state: Match, relic: Relic) -> void:
	relic.carrier_id = 0
	if state.map.is_land(relic.position):
		_tell(state, DROPPED, relic)
		return
	_forget(state, relic)
	_tell(state, LOST, relic)


## L'or va au stock du port, même au-delà de sa limite.
func _deliver(state: Match, relic: Relic, port: Port) -> void:
	var gold: int = state.balance.relic_gold + state.balance.skill_bonus(
		relic.owner_id, &"relic_gold"
	)
	var points: int = state.balance.skill_bonus(relic.owner_id, &"relic_points")
	for _load: int in gold:
		port.add_goods(Goods.GOLD)
	state.add_score(relic.owner_id, points)
	_forget(state, relic)
	state.emit_event(MatchEvent.create(DELIVERED, {
		"position": relic.position, "gold": gold, "points": points,
	}), [relic.owner_id])


func _forget(state: Match, relic: Relic) -> void:
	state.relics.erase(relic.owner_id)
	state.players[relic.owner_id].relic_wait = state.balance.relic_delay


func _tell(state: Match, type: StringName, relic: Relic) -> void:
	state.emit_event(MatchEvent.create(type, {"position": relic.position}), [relic.owner_id])
