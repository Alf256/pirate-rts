class_name SoldiersWeapon
extends RefCounted
## Arme que porte une unité de soldats. Chaque camp en a deux, d'usage différent : celle
## du recrutement, puis l'autre. Leur prix et leur effet sont dans `Balance`.

enum { MUSKET, GRENADES, ARQUEBUS, SWORD, LONG_RIFLE, SABRE }

const NAMES: Dictionary[int, String] = {
	MUSKET: "Mousquet",
	GRENADES: "Grenades",
	ARQUEBUS: "Arquebuse",
	SWORD: "Épée",
	LONG_RIFLE: "Long fusil",
	SABRE: "Sabre",
}


static func of_faction(faction: int) -> Array[int]:
	match faction:
		Faction.SPANISH:
			return [ARQUEBUS, SWORD]
		Faction.PIRATE:
			return [LONG_RIFLE, SABRE]
	return [MUSKET, GRENADES]


## Vrai pour une arme de mêlée, inutile contre un navire.
static func is_blade(weapon: int) -> bool:
	return weapon in [SWORD, SABRE]
