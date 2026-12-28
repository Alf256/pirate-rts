class_name Troop
extends RefCounted
## La troupe de ouistitis d'un joueur indigène, la même pour tous ses villages. Le joueur en
## attribue à ses exploitations (`FarmCart.hands`) ; les autres, libres, vont d'eux-mêmes aux
## chantiers. Un dresseur en emmène. `TroopSystem` la fait grandir.

const NO_FREE: String = "Aucun ouistiti libre : retirez-en d'une exploitation, ou dressez-en"

## Ceux des villages, au travail ou libres. Un dresseur a les siens (`Soldiers.marmosets`).
var count: int = 0


## Vitesse d'un ouvrage avec ce nombre de ouistitis : 1 pour celle des autres camps. Des
## chantiers qui se partagent les ouistitis libres en ont chacun une part.
static func pace(balance: Balance, hands: float) -> float:
	return minf(hands, balance.marmosets_at_most) / balance.marmosets_at_full_pace


## Ceux qu'aucune exploitation n'occupe.
func free(farm_carts: Dictionary[int, FarmCart], player_id: int) -> int:
	var busy: int = 0
	for cart: FarmCart in farm_carts.values():
		if cart.owner_id == player_id:
			busy += cart.hands
	return count - busy


## Pourquoi on ne peut pas en prendre autant, ou vide.
func lack(farm_carts: Dictionary[int, FarmCart], player_id: int, wanted: int) -> String:
	if free(farm_carts, player_id) >= wanted:
		return ""
	return NO_FREE if wanted == 1 else (
		"Il faut %d ouistitis libres : retirez-en d'une exploitation, ou dressez-en" % wanted
	)


## Tous ceux du joueur, avec ceux de ses dresseurs et ceux partis voler.
func total(
	soldiers: Dictionary[int, Soldiers], marmosets: Dictionary[int, Marmoset], player_id: int
) -> int:
	var sum: int = count
	for unit: Soldiers in soldiers.values():
		if unit.owner_id == player_id:
			sum += unit.marmosets
	for marmoset: Marmoset in marmosets.values():
		sum += int(marmoset.owner_id == player_id)
	return sum


## Combien ce joueur peut en avoir, avec les camps de dressage de ces ports.
static func limit(balance: Balance, ports: Array[Port]) -> int:
	var most: int = balance.starting_marmosets
	for port: Port in ports:
		if is_camp_in(port):
			most += balance.marmosets_per_camp_level * port.opened_level(Goods.FURS)
	return most


## Vrai si ce port a bâti son camp de dressage.
static func is_camp_in(port: Port) -> bool:
	return port.trains_marmosets and Goods.FURS in port.opened


func to_dict() -> Dictionary:
	return {"count": count}


static func from_dict(data: Dictionary) -> Troop:
	var troop := Troop.new()
	troop.count = data["count"]
	return troop
