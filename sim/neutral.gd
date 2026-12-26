class_name Neutral
extends RefCounted
## Camps des navires sans joueur, qui n'existent que pour une quête maritime. Leur
## `owner_id` est négatif : ils n'ont ni score, ni port, ni vue, ni ordre à recevoir.

const CONVOY: int = -1
const GALLEON: int = -2
const CORSAIRS: int = -3

const FACTIONS: Dictionary[int, int] = {
	CONVOY: Faction.ENGLISH,
	GALLEON: Faction.SPANISH,
	CORSAIRS: Faction.PIRATE,
}
const NAMES: Dictionary[int, String] = {
	CONVOY: "Convoi",
	GALLEON: "Galion de la métropole",
	CORSAIRS: "Corsaire",
}


static func is_neutral(owner_id: int) -> bool:
	return owner_id < 0


static func faction_of(owner_id: int, players: Dictionary[int, Player]) -> int:
	return FACTIONS[owner_id] if is_neutral(owner_id) else players[owner_id].faction
