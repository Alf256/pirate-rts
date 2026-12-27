class_name MagazineSystem
extends GameSystem
## Soute à armement d'un navire, à part de sa cale : ses boulets et sa poudre, comptés en
## tirs. Elle se remplit près d'un port qui a un chantier naval. Les boulets viennent de ce
## port ; la poudre se paie, en poudre noire ou, faute de poudre, en bois et en pierre.

## `goods` est la sorte de boulet.
const LOAD: StringName = &"load_shot"
const UNLOAD: StringName = &"unload_shot"
const CHOOSE: StringName = &"choose_ammo"
const LOAD_POWDER: StringName = &"load_powder"
## Envoyé au propriétaire : ce navire a un ennemi à portée, mais plus de quoi tirer.
const DRY: StringName = &"magazine_dry"


static func load_order(ship_id: int, ammo: int, is_all: bool = false) -> Order:
	return _order(LOAD, [ship_id], ammo, is_all)


static func unload_order(ship_id: int, ammo: int, is_all: bool = false) -> Order:
	return _order(UNLOAD, [ship_id], ammo, is_all)


static func choose_order(ship_ids: Array[int], ammo: int) -> Order:
	return _order(CHOOSE, ship_ids, ammo, false)


static func powder_order(ship_id: int, is_all: bool = false) -> Order:
	return _order(LOAD_POWDER, [ship_id], Ammo.NONE, is_all)


## Prix d'une charge de poudre. `ports` : tous ceux du joueur.
static func powder_price(balance: Balance, ports: Array[Port]) -> Dictionary[int, int]:
	if Cost.available(ports, Goods.GUNPOWDER) > 0:
		return {Goods.GUNPOWDER: 1}
	return balance.bought_powder_cost


## Raison pour laquelle ce navire ne peut pas embarquer ces boulets, ou vide.
static func load_refusal(balance: Balance, ship: Ship, ports: Array[Port], ammo: int) -> String:
	var refusal: String = _magazine_refusal(balance, ship, ports)
	if not refusal.is_empty():
		return refusal
	if ship.shot_count() >= balance.magazine_of(ship):
		return "La soute est pleine : %d boulets au maximum" % balance.magazine_of(ship)
	if GunsmithSystem.yard_near(balance, ship, ports).in_armory(ammo) == 0:
		return "Ce port n'a pas ces boulets en réserve"
	return ""


static func unload_refusal(balance: Balance, ship: Ship, ports: Array[Port], ammo: int) -> String:
	if ship.shots.get(ammo, 0) == 0:
		return "Ce navire n'a pas ces boulets"
	return _magazine_refusal(balance, ship, ports)


static func powder_refusal(balance: Balance, ship: Ship, ports: Array[Port]) -> String:
	var refusal: String = _magazine_refusal(balance, ship, ports)
	if not refusal.is_empty():
		return refusal
	if ship.powder >= balance.magazine_of(ship):
		return "La soute est pleine : de la poudre pour %d tirs" % balance.magazine_of(ship)
	return Cost.refusal(balance, ports, powder_price(balance, ports))


static func _magazine_refusal(balance: Balance, ship: Ship, ports: Array[Port]) -> String:
	if balance.magazine_of(ship) == 0:
		return "Un baleinier n'a pas de soute à armement"
	return GunsmithSystem.yard_refusal(balance, ship, ports)


static func _order(type: StringName, ship_ids: Array[int], ammo: int, is_all: bool) -> Order:
	var order: Order = Order.create(type, ship_ids)
	order.goods = ammo
	order.text = GunsmithSystem.ALL if is_all else ""
	return order


func order_types() -> Array[StringName]:
	return [LOAD, UNLOAD, CHOOSE, LOAD_POWDER]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.type != LOAD_POWDER and order.goods not in Ammo.ALL:
		return "Boulet inconnu"
	if order.type == CHOOSE:
		if order.ship_ids.is_empty():
			return "Aucun navire sélectionné"
		return "" if order.ship_ids.any(func(id: int) -> bool:
			return state.ships[id].shots.get(order.goods, 0) > 0
		) else "Aucun boulet de cette sorte à bord"
	if order.ship_ids.size() != 1:
		return "Il faut choisir un seul navire"
	var ship: Ship = state.ships[order.ship_ids[0]]
	var ports: Array[Port] = state.ports_of(player_id)
	match order.type:
		LOAD:
			return load_refusal(state.balance, ship, ports, order.goods)
		UNLOAD:
			return unload_refusal(state.balance, ship, ports, order.goods)
	return powder_refusal(state.balance, ship, ports)


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var balance: Balance = state.balance
	if order.type == CHOOSE:
		for ship_id: int in order.ship_ids:
			if state.ships[ship_id].shots.get(order.goods, 0) > 0:
				state.ships[ship_id].ammo = order.goods
		return
	var ship: Ship = state.ships[order.ship_ids[0]]
	var yard: Port = GunsmithSystem.yard_near(balance, ship, state.ports_of(player_id))
	var is_all: bool = order.text == GunsmithSystem.ALL
	if order.type == LOAD_POWDER:
		_load_powder(state, player_id, ship, yard, is_all)
		return
	var count: int = ship.shots.get(order.goods, 0)
	if order.type == LOAD:
		count = mini(yard.in_armory(order.goods), balance.magazine_of(ship) - ship.shot_count())
	if not is_all:
		count = mini(count, balance.shots_moved)
	if order.type == UNLOAD:
		count = -count
	ship.add_shots(order.goods, count)
	yard.store_arms(order.goods, -count)


## Tout : tant qu'une charge entière tient et se paie avec la même chose.
func _load_powder(state: Match, player_id: int, ship: Ship, yard: Port, is_all: bool) -> void:
	var balance: Balance = state.balance
	var ports: Array[Port] = state.ports_of(player_id, yard.id)
	var price: Dictionary[int, int] = powder_price(balance, ports)
	var room: int = balance.magazine_of(ship)
	while true:
		Cost.pay(balance, ports, price)
		ship.powder = mini(ship.powder + balance.shots_per_powder, room)
		if (
			not is_all or ship.powder + balance.shots_per_powder > room
			or powder_price(balance, ports) != price
			or not Cost.refusal(balance, ports, price).is_empty()
		):
			return


## Prévient une seule fois, jusqu'à ce que le navire ait de nouveau de quoi tirer.
static func warn(state: Match, ship: Ship) -> void:
	if ship.is_dry_told:
		return
	ship.is_dry_told = true
	if not Neutral.is_neutral(ship.owner_id):
		state.emit_event(MatchEvent.create(DRY, {
			"ship_id": ship.id, "ship_name": ship.ship_name, "has_powder": ship.powder > 0,
		}), [ship.owner_id])
