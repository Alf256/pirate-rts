class_name BuildingRepairSystem
extends GameSystem
## Un bâtiment abîmé par des soldats perd de la solidité, puis disparaît avec son
## effet : sa place redevient libre. Son port le répare contre des ressources, payées au
## départ et portées par ses charrettes.

## La cible est le port, le point est la place du bâtiment.
const REPAIR: StringName = &"repair_building"
## Un bâtiment vient de s'écrouler.
const DESTROYED: StringName = &"building_destroyed"

## Absorbe les arrondis des comptes.
const MARGIN: float = 0.001


static func repair_order(port_id: int, place: Vector2) -> Order:
	return Order.create(REPAIR, [], place, port_id)


## Abîme le bâtiment posé à cette place, s'il est encore debout.
static func damage(state: Match, port: Port, place: Vector2, amount: float) -> void:
	var index: int = port.building_at(place)
	if index < 0:
		return
	port.building_damage[index] += amount
	var solidity: float = state.balance.building_solidity(port.owner_id, port.building_levels[index])
	if port.building_damage[index] < solidity - MARGIN:
		return
	state.emit_event(MatchEvent.create(DESTROYED, {
		"building": port.buildings[index], "owner_id": port.owner_id, "position": place,
	}), FogOfWar.witnesses(state, [place], [port.owner_id]))
	port.remove_building(index)
	WorksiteSystem.abandon(state, port, place)


func order_types() -> Array[StringName]:
	return [REPAIR]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var port: Port = state.ports.get(order.target_id)
	if port == null or port.owner_id != player_id:
		return "Ce port n'est pas à vous"
	var index: int = port.building_at(order.target)
	if index < 0:
		return "Il n'y a pas de bâtiment de ce port ici"
	if port.building_damage[index] <= MARGIN:
		return "Bâtiment intact"
	if WorksiteSystem.is_under_way(state.worksites_of(port), order.target):
		return "Des travaux y sont déjà en cours"
	return Cost.refusal(
		state.balance, state.ports_of(player_id),
		state.balance.building_repair_price(port.building_damage[index])
	)


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	var lost: float = port.building_damage[port.building_at(order.target)]
	WorksiteSystem.start(state, port, Worksite.create(
		Worksite.Kind.REPAIR, order.target, lost / state.balance.building_repair_per_second
	), state.balance.building_repair_price(lost))


## La solidité revient à mesure que les ouvriers avancent.
func tick(state: Match, _delta: float) -> void:
	for site: Worksite in state.worksites.values():
		if site.kind != Worksite.Kind.REPAIR:
			continue
		var damage_left: PackedFloat32Array = state.ports[site.port_id].building_damage
		var index: int = state.ports[site.port_id].building_at(site.place)
		var left: float = damage_left[index] - (
			(site.work_done - site.repaired) * state.balance.building_repair_per_second
		)
		site.repaired = site.work_done
		state.ports[site.port_id].building_damage[index] = left if left > MARGIN else 0.0
	WorksiteSystem.finish(state, Worksite.Kind.REPAIR)
