class_name FlagshipSystem
extends GameSystem
## Le navire amiral ne quitte jamais la partie : détruit ou abordé, il devient un radeau
## que personne ne peut attaquer. Près d'un port de son propriétaire, le radeau
## redevient un navire : vite contre des ressources, très lentement sans rien payer.

const REBUILD: StringName = &"rebuild_flagship"
## Envoyés au propriétaire seul.
const LOST: StringName = &"flagship_lost"
const REBUILT: StringName = &"flagship_rebuilt"

## Absorbe les arrondis du compte.
const MARGIN: float = 0.0001


static func rebuild_order(ship_id: int) -> Order:
	return Order.create(REBUILD, [ship_id])


## À la place d'un naufrage ou d'une prise. La cargaison et les soldats à bord sont
## perdus, les modules restent dans l'épave ; le nom, l'expérience et l'explorateur restent.
static func become_raft(state: Match, ship: Ship) -> void:
	for unit: Soldiers in state.soldiers_aboard(ship.id):
		state.soldiers.erase(unit.id)
	WreckSystem.leave(state, ship)
	ship.is_raft = true
	ship.rebuild_progress = 0.0
	ship.is_rebuild_paid = false
	ship.hold.clear()
	ship.modules.clear()
	ship.hull = state.balance.max_hull_of(ship)
	ship.sunk_by_id = 0
	ship.crew_rest = 0
	ship.repair_credit = 0.0
	ship.boarding_progress = 0.0
	ship.ability_left = 0.0
	ship.cancel_orders()
	ship.stop_charging()
	state.emit_event(MatchEvent.create(LOST, {
		"has_wreck": state.wrecks.has(ship.owner_id),
	}), [ship.owner_id])


func order_types() -> Array[StringName]:
	return [REBUILD]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.ship_ids.size() != 1:
		return "Il faut choisir un seul navire"
	var ship: Ship = state.ships[order.ship_ids[0]]
	if not ship.is_raft:
		return "Seul un radeau se reconstruit"
	if ship.is_rebuild_paid:
		return "La reconstruction est déjà payée"
	var ports: Array[Port] = state.ports_of(player_id)
	if ModuleSystem.port_near(state.balance, ship, ports) == null:
		return "Le radeau doit être près d'un de vos ports"
	var lacking: Dictionary[int, int] = Cost.missing(ports, state.balance.flagship_rebuild_cost)
	return "" if lacking.is_empty() else "Il manque %s" % Cost.text(lacking)


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var ship: Ship = state.ships[order.ship_ids[0]]
	var port: Port = ModuleSystem.port_near(state.balance, ship, state.ports_of(player_id))
	Cost.take(state.ports_of(player_id, port.id), state.balance.flagship_rebuild_cost)
	ship.is_rebuild_paid = true


## Loin d'un port, le travail attend sans rien perdre.
func tick(state: Match, delta: float) -> void:
	var balance: Balance = state.balance
	for ship: Ship in state.ships.values():
		if not ship.is_raft:
			continue
		if ModuleSystem.port_near(balance, ship, state.ports_of(ship.owner_id)) == null:
			continue
		ship.rebuild_progress += delta / (
			balance.flagship_rebuild_time if ship.is_rebuild_paid
			else balance.flagship_free_rebuild_time
		)
		if ship.rebuild_progress >= 1.0 - MARGIN:
			_rebuild(state, ship)


func _rebuild(state: Match, ship: Ship) -> void:
	ship.is_raft = false
	ship.is_rebuild_paid = false
	ship.rebuild_progress = 0.0
	ship.hull = state.balance.max_hull_of(ship)
	state.emit_event(MatchEvent.create(REBUILT), [ship.owner_id])
