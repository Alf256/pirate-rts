class_name GunsmithSystem
extends GameSystem
## Un chantier naval fabrique des canons et des boulets, par lots, et les garde au port. Un
## navire proche de ce port embarque ou débarque des canons, sans attendre et sans payer. Ses
## boulets et sa poudre sont dans `MagazineSystem`.

## La cible est le port, `goods` est la sorte de canon ou de boulet.
const FORGE: StringName = &"forge_guns"
## `goods` est la sorte de canon. Le port est le plus proche qui a un chantier naval.
const MOUNT: StringName = &"mount_guns"
const UNMOUNT: StringName = &"unmount_guns"
## Texte de l'ordre qui déplace tout ce qui tient, pas un seul canon.
const ALL: String = "all"

## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


static func forge_order(port_id: int, gun: int) -> Order:
	var order: Order = Order.create(FORGE, [], Vector2.ZERO, port_id)
	order.goods = gun
	return order


static func mount_order(ship_id: int, gun: int, is_all: bool = false) -> Order:
	return _gun_order(MOUNT, ship_id, gun, is_all)


static func unmount_order(ship_id: int, gun: int, is_all: bool = false) -> Order:
	return _gun_order(UNMOUNT, ship_id, gun, is_all)


## Le port le plus proche de ce navire qui peut l'armer, ou null.
static func yard_near(balance: Balance, ship: Ship, ports: Array[Port]) -> Port:
	return ModuleSystem.port_near(balance, ship, ports.filter(
		func(port: Port) -> bool: return port.has_building(Building.SHIPYARD)
	))


## Raison pour laquelle ce port ne peut pas fabriquer ces canons ou ces boulets, sans regarder le prix, ou vide.
static func forge_refusal(balance: Balance, port: Port, item: int, faction: int) -> String:
	if not port.has_building(Building.SHIPYARD):
		return "Il faut un chantier naval dans ce port"
	if item not in GunType.of_faction(faction) and item not in Ammo.ALL:
		return "Votre camp ne fabrique pas ce canon"
	if port.forge_queue.size() >= balance.forge_queue_limit:
		return "Ce chantier a déjà %d lots à fabriquer" % balance.forge_queue_limit
	return ""


## Prix d'un lot, avant que le camp n'en retire ce qu'il ne peut pas se procurer.
static func batch_cost(balance: Balance, item: int) -> Dictionary[int, int]:
	var cost: Dictionary[int, int] = {}
	cost.assign(
		balance.ammo_cost[item] if item in Ammo.ALL else balance.gun_cost[GunType.range_of(item)]
	)
	return cost


static func batch_size(balance: Balance, item: int) -> int:
	return balance.ammo_batch if item in Ammo.ALL else balance.gun_batch


static func short_name(item: int) -> String:
	return Ammo.SHORT_NAMES[item] if item in Ammo.ALL else GunType.SHORT_NAMES[item]


## Raison pour laquelle ce navire ne peut pas embarquer ce canon, ou vide. `ports` : ceux de
## son joueur.
static func mount_refusal(balance: Balance, ship: Ship, ports: Array[Port], gun: int) -> String:
	var refusal: String = yard_refusal(balance, ship, ports)
	if not refusal.is_empty():
		return refusal
	var limit: int = balance.gun_limit_of(ship)
	if limit == 0:
		return "Un baleinier ne porte pas de canon"
	if ship.gun_count() >= limit:
		return "%d canons au maximum sur ce navire" % limit
	if yard_near(balance, ship, ports).in_armory(gun) == 0:
		return "Ce port n'a pas ce canon en réserve"
	return ""


## Raison pour laquelle ce navire ne peut pas débarquer ce canon, ou vide.
static func unmount_refusal(balance: Balance, ship: Ship, ports: Array[Port], gun: int) -> String:
	if ship.guns.get(gun, 0) == 0:
		return "Ce navire n'a pas ce canon"
	return yard_refusal(balance, ship, ports)


## Raison pour laquelle aucun chantier naval ne peut armer ce navire, ou vide.
static func yard_refusal(balance: Balance, ship: Ship, ports: Array[Port]) -> String:
	if ship.is_raft:
		return "Reconstruisez d'abord ce navire"
	if yard_near(balance, ship, ports) == null:
		return "Le navire doit être près d'un de vos ports qui a un chantier naval"
	return ""


static func _gun_order(type: StringName, ship_id: int, gun: int, is_all: bool) -> Order:
	var order: Order = Order.create(type, [ship_id])
	order.goods = gun
	order.text = ALL if is_all else ""
	return order


func order_types() -> Array[StringName]:
	return [FORGE, MOUNT, UNMOUNT]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.goods not in GunType.ALL and (order.type != FORGE or order.goods not in Ammo.ALL):
		return "Canon inconnu"
	var balance: Balance = state.balance
	var ports: Array[Port] = state.ports_of(player_id)
	if order.type == FORGE:
		var port: Port = state.ports.get(order.target_id)
		if port == null or port.owner_id != player_id:
			return "Ce port n'est pas à vous"
		var faction: int = state.players[player_id].faction
		var refusal: String = forge_refusal(balance, port, order.goods, faction)
		if not refusal.is_empty():
			return refusal
		return Cost.refusal(balance, ports, _price(balance, order.goods, faction))
	if order.ship_ids.size() != 1:
		return "Il faut choisir un seul navire"
	var ship: Ship = state.ships[order.ship_ids[0]]
	if order.type == MOUNT:
		return mount_refusal(balance, ship, ports, order.goods)
	return unmount_refusal(balance, ship, ports, order.goods)


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var balance: Balance = state.balance
	if order.type == FORGE:
		var port: Port = state.ports[order.target_id]
		Cost.pay(balance, state.ports_of(player_id, port.id), _price(
			balance, order.goods, state.players[player_id].faction
		))
		if port.forge_queue.is_empty():
			port.forge_time_left = balance.gun_batch_time
		port.forge_queue.append(order.goods)
		return
	var ship: Ship = state.ships[order.ship_ids[0]]
	var yard: Port = yard_near(balance, ship, state.ports_of(player_id))
	var count: int = ship.guns.get(order.goods, 0)
	if order.type == MOUNT:
		count = mini(yard.in_armory(order.goods), balance.gun_limit_of(ship) - ship.gun_count())
	if order.text != ALL:
		count = 1
	if order.type == UNMOUNT:
		count = -count
	ship.add_guns(order.goods, count)
	yard.store_arms(order.goods, -count)


## Sans chantier naval debout, le travail attend.
func tick(state: Match, delta: float) -> void:
	for port: Port in state.ports.values():
		if port.forge_queue.is_empty() or not port.has_building(Building.SHIPYARD):
			continue
		port.forge_time_left -= delta
		if port.forge_time_left <= TIME_MARGIN:
			var item: int = port.forge_queue.pop_front()
			port.store_arms(item, batch_size(state.balance, item))
			port.forge_time_left = 0.0 if port.forge_queue.is_empty() else state.balance.gun_batch_time


func _price(balance: Balance, gun: int, faction: int) -> Dictionary[int, int]:
	return Cost.for_faction(batch_cost(balance, gun), faction)
