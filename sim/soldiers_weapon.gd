class_name SoldiersWeapon
extends RefCounted
## Arme que porte une unité de soldats. Chaque camp en a deux, d'usage différent : celle
## du recrutement, puis l'autre. Une unité spéciale a la sienne, qu'elle garde toujours : c'est
## elle qui la définit. Leur prix et leur effet sont dans `Balance`.

enum { MUSKET, GRENADES, ARQUEBUS, SWORD, LONG_RIFLE, SABRE, CANNON, PIKE, POWDER_BARREL }

const NAMES: Dictionary[int, String] = {
	MUSKET: "Mousquet",
	GRENADES: "Grenades",
	ARQUEBUS: "Arquebuse",
	SWORD: "Épée",
	LONG_RIFLE: "Long fusil",
	SABRE: "Sabre",
	CANNON: "Canon",
	PIKE: "Pique",
	POWDER_BARREL: "Barils de poudre",
}


static func of_faction(faction: int) -> Array[int]:
	match faction:
		Faction.SPANISH:
			return [ARQUEBUS, SWORD]
		Faction.PIRATE:
			return [LONG_RIFLE, SABRE]
	return [MUSKET, GRENADES]


## Arme de l'unité spéciale de ce camp : canonniers, piquiers ou artificiers.
static func special_of(faction: int) -> int:
	match faction:
		Faction.SPANISH:
			return PIKE
		Faction.PIRATE:
			return POWDER_BARREL
	return CANNON


static func is_special(weapon: int) -> bool:
	return weapon in [CANNON, PIKE, POWDER_BARREL]


## Épée ou sabre : ce que craint moins un piquier.
static func is_blade(weapon: int) -> bool:
	return weapon in [SWORD, SABRE]


## Leur fusil porte une baïonnette ; les autres tireurs frappent de la crosse.
static func has_bayonet(weapon: int) -> bool:
	return weapon in [MUSKET, GRENADES]


## Vrai pour une arme qui ne sert qu'au contact, inutile contre un navire.
static func is_melee(weapon: int) -> bool:
	return is_blade(weapon) or weapon in [PIKE, POWDER_BARREL]
