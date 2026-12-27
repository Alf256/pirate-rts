class_name Ammo
extends RefCounted
## Boulets des canons d'un navire : pleins, ou chaînés, meilleurs de près et moins bons de loin.

## À la suite de `GunType` : un chantier naval fabrique et garde les deux ensemble.
enum { ROUND_SHOT = 10, CHAIN_SHOT }

const NONE: int = -1
const ALL: Array[int] = [ROUND_SHOT, CHAIN_SHOT]
const NAMES: Dictionary[int, String] = {
	ROUND_SHOT: "Boulets pleins",
	CHAIN_SHOT: "Boulets chaînés",
}
const SHORT_NAMES: Dictionary[int, String] = {
	ROUND_SHOT: "Pleins",
	CHAIN_SHOT: "Chaînés",
}
