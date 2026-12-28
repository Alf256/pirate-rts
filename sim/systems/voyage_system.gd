class_name VoyageSystem
extends GameSystem
## Le navire chargé d'un camp marchand qui atteint le bord Europe vend sa cargaison,
## quitte la carte, puis revient avec un explorateur au point choisi par le joueur. Sans
## choix, il revient là où il est parti.

const SET_RETURN_POINT: StringName = &"set_return_point"
## Envoyé au propriétaire du navire qui part vendre, avec les points gagnés.
const EXPORTED: StringName = &"cargo_exported"

## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


## Le navire est la cible de l'ordre : en voyage, il n'est plus commandable.
static func return_point_order(ship_id: int, point: Vector2) -> Order:
	return Order.create(SET_RETURN_POINT, [], point, ship_id)


func order_types() -> Array[StringName]:
	return [SET_RETURN_POINT]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var voyage: Voyage = state.voyages.get(order.target_id)
	if voyage == null or voyage.ship.owner_id != player_id:
		return "Ce navire n'est pas en Europe"
	return ""


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	state.voyages[order.target_id].return_point = europe_edge_point(state, order.target.y)


func tick(state: Match, delta: float) -> void:
	for voyage: Voyage in state.voyages.values():
		voyage.time_left -= delta
		if voyage.time_left <= TIME_MARGIN:
			_return(state, voyage)
	for ship: Ship in state.ships.values():
		if _can_leave(state, ship):
			_leave(state, ship)


func _can_leave(state: Match, ship: Ship) -> bool:
	if (
		ship.last_stand > 0.0 or ship.is_trader or Neutral.is_neutral(ship.owner_id)
		or not ship.hold.any(Goods.EXPORTED.has)
	):
		return false
	return (
		Faction.is_merchant(state.players[ship.owner_id].faction)
		and is_at_europe_edge(state, ship)
	)


static func is_at_europe_edge(state: Match, ship: Ship) -> bool:
	return ship.position.x >= state.map.europe_edge_x() - state.balance.europe_edge_width


## L'Europe n'achète pas la nourriture d'un baleinier : elle reste à bord.
func _leave(state: Match, ship: Ship) -> void:
	var points: int = 0
	for goods: int in ship.hold.filter(Goods.EXPORTED.has):
		points += UniqueBuilding.export_points(state, ship.owner_id, goods)
		ship.gain_experience(state.balance)
		QuestSystem.advance(state, ship.owner_id, QuestKind.Goal.EXPORT, goods)
	state.add_score(ship.owner_id, points)
	state.emit_event(MatchEvent.create(
		EXPORTED, {"position": ship.position, "points": points}
	), [ship.owner_id])
	ship.hold.assign(ship.hold.filter(func(goods: int) -> bool: return goods not in Goods.EXPORTED))
	ship.cancel_orders()
	ship.route.clear()
	var voyage := Voyage.new()
	voyage.ship = ship
	voyage.time_left = state.balance.voyage_time
	voyage.return_point = europe_edge_point(state, ship.position.y)
	state.ships.erase(ship.id)
	state.voyages[ship.id] = voyage


func _return(state: Match, voyage: Voyage) -> void:
	var ship: Ship = voyage.ship
	state.voyages.erase(ship.id)
	ship.position = voyage.return_point
	ship.heading = PI
	ship.has_explorer = true
	state.ships[ship.id] = ship


## Point en mer sur le bord Europe, à la hauteur demandée.
static func europe_edge_point(state: Match, y: float) -> Vector2:
	return state.navigation.nearest_navigable(
		Vector2(state.map.europe_edge_x() - state.balance.europe_edge_width / 2.0, y)
	)
