class_name Goods
extends RefCounted
## Ressources des îles. L'ordre départage la production d'un port : à stock égal,
## ce qui s'exporte passe avant.

enum { GOLD, FURS, RUM, WOOD }

## Aucune ressource : cale vide, ou ordre qui n'en demande pas.
const NONE: int = -1
const ALL: Array[int] = [GOLD, FURS, RUM, WOOD]


## Le bois sert seulement à construire.
static func is_exportable(goods: int) -> bool:
	return goods in ALL and goods != WOOD
