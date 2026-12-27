class_name ShipModule
extends RefCounted
## Équipement choisi pour un navire : un à chacun de ses deux premiers niveaux, gardé après une capture. Seul un arsenal
## royal peut en changer.
## Son prix et son effet sont dans `Balance`.

enum {
	LARGE_HOLD, REINFORCED_SAILS, GRAPNELS, DOUBLED_HULL, LARGE_RUDDER,
}

const NONE: int = -1
const ALL: Array[int] = [
	LARGE_HOLD, REINFORCED_SAILS, GRAPNELS, DOUBLED_HULL, LARGE_RUDDER,
]
const NAMES: Dictionary[int, String] = {
	LARGE_HOLD: "Grande cale",
	REINFORCED_SAILS: "Voiles renforcées",
	GRAPNELS: "Grappins",
	DOUBLED_HULL: "Coque doublée",
	LARGE_RUDDER: "Grand gouvernail",
}


## Modules proposés à ce niveau du navire. Les pirates n'exportent pas : des grappins
## leur servent plus qu'une grande cale.
static func choices(level: int, faction: int) -> Array[int]:
	match level:
		1:
			return [
				LARGE_HOLD if Faction.is_merchant(faction) else GRAPNELS, REINFORCED_SAILS,
			]
		2:
			return [DOUBLED_HULL, LARGE_RUDDER]
	return []


## Modules entre lesquels ce navire peut choisir maintenant. Vide : il n'a pas
## d'emplacement libre. Un module en retard se choisit avant le suivant. Une barque de pêche
## n'en porte aucun.
static func open_choices(ship: Ship, faction: int) -> Array[int]:
	if ship.is_fishing_boat():
		return []
	var slot: int = ship.modules.size() + 1
	return choices(slot, faction) if slot <= ship.level else ([] as Array[int])


## Modules qu'un arsenal royal peut poser à la place d'un autre, déjà sur ce navire.
static func swaps(ship: Ship, faction: int) -> Array[int]:
	var found: Array[int] = []
	for index: int in ship.modules.size():
		for module: int in choices(index + 1, faction):
			if module != ship.modules[index]:
				found.append(module)
	return found


## Place, dans les modules de ce navire, de celui que `module` remplacerait.
static func replaced_index(ship: Ship, module: int, faction: int) -> int:
	for index: int in ship.modules.size():
		if module in choices(index + 1, faction):
			return index
	return NONE
